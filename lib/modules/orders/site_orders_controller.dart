import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../core/utils/time.dart';
import 'api.dart' as orders_api;
import 'board_card.dart';
import 'rounds.dart';
import 'types.dart';

/// Operaciones del API que usa la gestión de pedidos; se reemplazan en las pruebas.
class SiteOrdersApi {
  const SiteOrdersApi({
    this.fetchAttentions = orders_api.fetchAttentionsWithProductsBySite,
    this.updateProducts = orders_api.updateOrderedProductsStatus,
    this.updateProduct = orders_api.updateOrderedProductStatus,
  });

  final Future<List<AttentionWithProducts>> Function(String siteId) fetchAttentions;
  final Future<orders_api.BulkUpdateResult> Function(List<OrderedProduct> products, OrderedProductStatus to, String? staffName)
      updateProducts;
  final Future<OrderedProduct> Function(OrderedProduct product, OrderedProductStatus to, String? staffName, [String? reason])
      updateProduct;
}

/// Productos de una ronda que todavía esperan confirmación.
class IncomingRound {
  const IncomingRound({
    required this.key,
    required this.attention,
    required this.roundNumber,
    required this.requestedAt,
    required this.createdBy,
    required this.products,
  });

  final String key;
  final AttentionWithProducts attention;
  final int roundNumber;
  final String requestedAt;

  /// Empleado que la cargó; null si la pidió el comensal por QR.
  final String? createdBy;
  final List<OrderedProduct> products;

  DelayLevel delayAt(int now) => delayLevel(minutesSince(requestedAt, now), incomingDelayMinutes);
}

/// Avisa el resultado de mover varios productos, antes de recargar la lista.
typedef BulkUpdateListener = void Function(orders_api.BulkUpdateResult result);

/// Pedidos de una sede: atenciones, rondas por confirmar y cambios de estado de los productos.
class SiteOrdersController extends ChangeNotifier {
  SiteOrdersController({required this._staffName, this._api = const SiteOrdersApi()});

  final String Function() _staffName;
  final SiteOrdersApi _api;

  final ValueNotifier<List<AttentionWithProducts>> _attentions = ValueNotifier(const []);
  String? _siteId;
  int _lastRequest = 0;
  bool _showClosed = false;
  String? _rejectingId;
  String? _busyKey;
  String? _actionError;
  String? _reloadError;
  bool _disposed = false;

  String? get siteId => _siteId;

  /// Lista viva de atenciones: las hojas abiertas la observan para refrescarse.
  ValueListenable<List<AttentionWithProducts>> get attentionsSource => _attentions;

  List<AttentionWithProducts> get attentions => _attentions.value;

  List<AttentionWithProducts> get visibleAttentions =>
      _showClosed ? attentions : attentions.where(orders_api.isAttentionActive).toList();

  bool get showClosed => _showClosed;

  set showClosed(bool value) {
    _showClosed = value;
    notifyListeners();
  }

  /// Producto cuyo motivo de rechazo se está escribiendo.
  String? get rejectingId => _rejectingId;

  /// Comanda, ronda o producto que se está actualizando.
  String? get busyKey => _busyKey;

  String? get error => _actionError ?? _reloadError;

  AttentionWithProducts? attentionById(String id) => attentions.where((item) => item.id == id).firstOrNull;

  /// Rondas con productos por confirmar, de la más antigua a la más reciente.
  List<IncomingRound> get incomingRounds {
    final rounds = <IncomingRound>[
      for (final attention in attentions.where(orders_api.isAttentionActive))
        for (final (index, round) in groupByRound(attention.products).indexed)
          IncomingRound(
            key: round.batchId,
            attention: attention,
            roundNumber: index + 1,
            requestedAt: round.requestedAt,
            createdBy: round.createdBy,
            products: round.products.where((product) => product.status == OrderedProductStatus.sent).toList(),
          ),
    ].where((round) => round.products.isNotEmpty).toList();

    return rounds..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));
  }

  Future<void> load(String siteId) {
    _siteId = siteId;
    _actionError = null;
    return _fetch();
  }

  /// Actualiza la lista. Con [latest] se usan esas atenciones en lugar de pedirlas.
  Future<void> reload({List<AttentionWithProducts>? latest}) async {
    // Un fallo de una petición ya reemplazada por otra no se muestra.
    final request = _lastRequest + 1;

    try {
      await _fetch(latest: latest);
    } catch (error) {
      if (request != _lastRequest) return;
      _reloadError = errorMessage(error, 'No se pudieron actualizar los pedidos.');
      notifyListeners();
    }
  }

  Future<void> _fetch({List<AttentionWithProducts>? latest}) async {
    final siteId = _siteId;
    if (siteId == null) return;

    final request = ++_lastRequest;
    final list = latest ?? await _api.fetchAttentions(siteId);
    if (_disposed || request != _lastRequest) return;

    _attentions.value = list;
    _reloadError = null;
    notifyListeners();
  }

  /// Mueve una comanda del tablero al siguiente estado.
  Future<void> advance(AdvancePayload payload, {required BulkUpdateListener onUpdated}) => _run(
        payload.key,
        () async => onUpdated(await _api.updateProducts(payload.products, payload.to, _staffName())),
        errorText: 'No se pudieron actualizar los pedidos.',
      );

  Future<void> confirmRound(IncomingRound round, {required BulkUpdateListener onUpdated}) => _run(
        round.key,
        () async => onUpdated(await _api.updateProducts(round.products, OrderedProductStatus.preparing, _staffName())),
        errorText: 'No se pudo confirmar la ronda.',
      );

  Future<void> confirmProduct(OrderedProduct product) => _run(
        product.id,
        () => _api.updateProduct(product, OrderedProductStatus.preparing, _staffName()),
        errorText: 'No se pudo confirmar el producto.',
      );

  void startReject(String productId) {
    _rejectingId = productId;
    notifyListeners();
  }

  void cancelReject() {
    _rejectingId = null;
    notifyListeners();
  }

  /// Rechaza el producto; sin motivo no hace nada.
  Future<void> reject(OrderedProduct product, String reason) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) return;

    await _run(
      product.id,
      () async {
        await _api.updateProduct(product, OrderedProductStatus.rejected, _staffName(), trimmed);
        _rejectingId = null;
      },
      errorText: 'No se pudo rechazar el producto.',
    );
  }

  Future<void> _run(String key, Future<void> Function() action, {required String errorText}) async {
    _busyKey = key;
    _actionError = null;
    notifyListeners();

    try {
      await action();
    } catch (error) {
      _actionError = errorMessage(error, errorText);
    } finally {
      _busyKey = null;
      notifyListeners();
    }

    await reload();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _attentions.dispose();
    super.dispose();
  }
}
