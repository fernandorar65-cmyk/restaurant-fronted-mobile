import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/utils/time.dart';
import '../../stores/diner_store.dart';
import '../menus/api.dart' as menus_api;
import '../menus/types.dart';
import '../payments/checkout.dart';
import 'api.dart' show isAttentionActive;
import 'customer_api.dart' as customer_api;
import 'order_status_labels.dart';
import 'types.dart';

typedef AttentionDetailLoader = Future<customer_api.CustomerAttentionDetail?> Function(DinerStore diner, String attentionId);
typedef PublicMenuLoader = Future<({List<MenuCategory> categories, List<MenuProduct> products})> Function(String restaurantId);

/// Cambio de un producto del que se avisa al comensal.
enum OrderUpdate { confirmed, ready, rejected }

/// Resumen en una frase de lo más relevante para el comensal ahora mismo.
typedef OrderSummary = ({String title, String text});

/// Seguimiento del pedido del comensal: estado, avance y tiempo estimado.
class OrderStatusController extends ChangeNotifier {
  OrderStatusController({
    required this.diner,
    required this.onUpdate,
    this._loadDetail = customer_api.fetchCustomerAttention,
    this._loadMenu = menus_api.fetchPublicMenu,
    this._now = DateTime.now,
  });

  final DinerStore diner;
  final void Function(OrderedProduct product, OrderUpdate update) onUpdate;
  final AttentionDetailLoader _loadDetail;
  final PublicMenuLoader _loadMenu;
  final DateTime Function() _now;

  String? _attentionId;
  Attention? _attention;
  List<OrderedProduct> _products = const [];
  Map<String, OrderedProductStatus>? _previousStatuses;
  Map<String, int> _prepMinutes = const {};
  String? _estimatedReadyAt;
  bool _disposed = false;

  bool isLoading = true;
  bool hasConnectionError = false;

  Attention? get attention => _attention;

  List<OrderedProduct> get products => _products;

  FulfillmentMode get mode => _attention?.fulfillmentMode ?? FulfillmentMode.dineIn;

  bool get isActive => _attention != null && isAttentionActive(_attention!);

  /// La atención terminó: ya no hay cambios que consultar.
  bool get isFinished => _attention != null && !isActive;

  /// El pedido es de la mesa donde está sentado el comensal.
  bool get isMyTable =>
      _attention != null &&
      mode == FulfillmentMode.dineIn &&
      diner.isReadyToOrder &&
      diner.restaurantId == _attention!.restaurantId &&
      diner.tableNumber == _attention!.tableNumber;

  List<OrderedProduct> get _billable => _products.where((product) => isBillableProduct(product.status)).toList();

  OrderSummary get summary {
    final statuses = _billable.map((product) => product.status).toSet();

    if (statuses.contains(OrderedProductStatus.ready)) return (title: 'Tu pedido está listo', text: 'En preparación');
    if (statuses.contains(OrderedProductStatus.preparing)) return (title: 'Tu pedido está en cocina', text: 'En preparación');
    if (statuses.contains(OrderedProductStatus.sent)) return (title: 'Tu pedido fue recibido', text: 'Recibido');
    if (statuses.isNotEmpty) return _deliveredSummary;
    return (title: 'Aún no hay productos', text: 'Elige algo de la carta para empezar.');
  }

  OrderSummary get _deliveredSummary => switch (mode) {
        FulfillmentMode.dineIn => (title: 'Tu pedido ya está en la mesa', text: 'En tu mesa'),
        FulfillmentMode.pickup || FulfillmentMode.delivery => (title: 'Tu pedido fue entregado', text: 'Entregado'),
      };

  /// Paso alcanzado: 0 recibida, 1 preparando, 2 entregada.
  int get progressStep {
    final statuses = _billable.map((product) => product.status);
    if (statuses.isEmpty || statuses.every((status) => status == OrderedProductStatus.sent)) return 0;
    return statuses.every((status) => status == OrderedProductStatus.delivered) ? 2 : 1;
  }

  /// Minutos que faltan según el servidor o, si no los informa, según la carta. null = sin estimado.
  int? get etaMinutes {
    final estimated = _estimatedReadyAt;
    if (estimated != null && estimated.isNotEmpty) {
      final remaining = parseIso(estimated).difference(_now()).inMinutes;
      return remaining > 0 ? remaining : null;
    }

    final now = _now().millisecondsSinceEpoch;
    var longest = 0;
    for (final product in _products.where((item) => isPendingProduct(item.status))) {
      final prepMinutes = _prepMinutes[product.productId];
      if (prepMinutes != null) longest = math.max(longest, prepMinutes - minutesSince(product.requestedAt, now));
    }
    return longest > 0 ? longest : null;
  }

  /// Empieza a seguir [attentionId]. No avisa de inmediato: se puede llamar al construir la vista.
  Future<void> open(String attentionId) {
    _attentionId = attentionId;
    _attention = null;
    _products = const [];
    _previousStatuses = null;
    _prepMinutes = const {};
    _estimatedReadyAt = null;
    isLoading = true;
    hasConnectionError = false;
    return load();
  }

  Future<void> load() async {
    final id = _attentionId;
    if (id == null) return;

    try {
      final detail = await _loadDetail(diner, id);
      if (!_isCurrent(id)) return;

      final attention = detail?.attention;
      if (attention != null && _attention?.restaurantId != attention.restaurantId) {
        await _loadPrepMinutes(attention.restaurantId);
        if (!_isCurrent(id)) return;
      }

      if (attention == null) _forgetAttention(id);
      _attention = attention;
      _products = detail?.products ?? const [];
      _estimatedReadyAt = detail?.estimatedReadyAt;
      hasConnectionError = false;
      _announceChanges();
      _adoptAttention();
    } catch (_) {
      if (_isCurrent(id)) hasConnectionError = _attention == null;
    } finally {
      if (_isCurrent(id)) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Actualiza los minutos restantes.
  void tick() => notifyListeners();

  /// Al terminar, el comensal deja la mesa si el pedido era de la suya.
  void finishVisit() {
    if (isMyTable) {
      diner.leaveTable();
    } else {
      _forgetAttention(_attentionId);
    }
  }

  /// Mi pedido deja de apuntar a un pedido terminado o que ya no existe.
  void _forgetAttention(String? id) {
    if (id != null && diner.attentionId == id) diner.setAttention(null);
  }

  bool _isCurrent(String id) => !_disposed && id == _attentionId;

  Future<void> _loadPrepMinutes(String restaurantId) async {
    try {
      final menu = await _loadMenu(restaurantId);
      _prepMinutes = {
        for (final product in menu.products)
          if ((product.prepMinutes ?? 0) > 0) product.id: product.prepMinutes!,
      };
    } catch (_) {
      // Sin tiempos de carta: la tarjeta de estado sigue sin el estimado.
    }
  }

  /// Quien abre el enlace de un pedido en curso de su mesa sigue pidiendo en esa atención.
  void _adoptAttention() {
    if (isActive && isMyTable && diner.attentionId == null) diner.setAttention(_attention!.id);
  }

  void _announceChanges() {
    final previous = _previousStatuses;
    _previousStatuses = {for (final product in _products) product.id: product.status};
    if (previous == null) return;

    for (final product in _products) {
      final before = previous[product.id];
      if (before == product.status) continue;

      final update = switch (product.status) {
        OrderedProductStatus.ready => OrderUpdate.ready,
        OrderedProductStatus.rejected => OrderUpdate.rejected,
        OrderedProductStatus.preparing when before == OrderedProductStatus.sent => OrderUpdate.confirmed,
        _ => null,
      };
      if (update != null) onUpdate(product, update);
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
