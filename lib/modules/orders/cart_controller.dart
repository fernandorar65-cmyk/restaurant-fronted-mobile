import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../core/http/http_client.dart';
import '../../stores/cart_store.dart';
import '../../stores/checkout_store.dart';
import '../../stores/diner_store.dart';
import '../menus/api.dart';
import '../menus/types.dart';
import '../payments/checkout.dart';
import '../restaurants/api.dart';
import '../restaurants/types.dart';
import 'api.dart';
import 'customer_api.dart';
import 'pending_order.dart';

typedef SiteLoader = Future<RestaurantSite?> Function(String restaurantId);
typedef PublicMenuLoader = Future<({List<MenuCategory> categories, List<MenuProduct> products})> Function(String restaurantId);
typedef OrderSubmitter = Future<CustomerAttentionDetail> Function(DinerStore diner, PendingOrder order);

/// Límite de `customerNote` en el API.
const int _maxNoteLength = 500;

/// Respuestas 4xx que no aclaran si un envío anterior llegó.
const Set<int> _inconclusiveStatuses = {401, 408, 425, 429};

/// Estado y acciones del carrito: revisión contra la carta, envío a cocina y paso al pago.
///
/// Reenvía los cambios de los stores, así la vista solo escucha al controller.
class CartController extends ChangeNotifier {
  CartController({
    required this.diner,
    required this.cart,
    required this.checkout,
    this._loadSite = fetchPublicRestaurantById,
    this._loadMenu = fetchPublicMenu,
    this._submit = submitDinerOrder,
    this._createRequestId = createRequestId,
  }) {
    diner.addListener(notifyListeners);
    cart.addListener(notifyListeners);
    checkout.addListener(notifyListeners);
  }

  final DinerStore diner;
  final CartStore cart;
  final CheckoutStore checkout;
  final SiteLoader _loadSite;
  final PublicMenuLoader _loadMenu;
  final OrderSubmitter _submit;
  final String Function() _createRequestId;

  bool isSubmitting = false;
  bool isCheckingOut = false;
  String? submitError;
  ({String attentionId, int count})? sent;

  RestaurantSite? _site;
  Map<String, MenuProduct> _products = {};
  List<CartIssue> _issues = [];
  bool _disposed = false;

  List<FulfillmentMode> get availableModes => availableFulfillmentModes(_site?.fulfillment);

  /// Diferencias con la carta de los productos que siguen en el carrito.
  List<CartIssue> get issues => _issues.where((issue) => cart.quantityOf(issue.productId) > 0).toList();

  List<CartIssue> get _priceIssues => issues.where((issue) => issue.kind == 'price-changed').toList();

  List<CartIssue> get _unavailableIssues => issues.where((issue) => issue.kind != 'price-changed').toList();

  /// Envío sin confirmar de la mesa actual.
  PendingOrder? get _pendingOrder {
    final pending = cart.pendingOrder;
    return pending != null && pending.qrToken == diner.qrToken ? pending : null;
  }

  /// El pedido no se puede editar: hay un envío en curso o sin confirmar.
  bool get isLocked => isSubmitting || _pendingOrder != null;

  bool get hasUnconfirmedOrder => !isSubmitting && _pendingOrder != null;

  /// Con la mesa confirmada va directo a cocina; si no, pasa por el pago.
  bool get sendsToKitchen => _pendingOrder != null || (checkout.mode == FulfillmentMode.dineIn && diner.isReadyToOrder);

  MenuProduct? productOf(String productId) => _products[productId];

  Future<void> loadCatalog() async {
    final restaurantId = diner.restaurantId;
    if (restaurantId == null) return;

    checkout.ensureRestaurant(restaurantId);

    try {
      final (site, menu) = await (_loadSite(restaurantId), _loadMenu(restaurantId)).wait;
      if (_disposed) return;

      _site = site;
      _products = {for (final product in menu.products) product.id: product};
      _fillMissingImages();
      _ensureMode();
      notifyListeners();
    } catch (_) {
      // El carrito sigue usable aunque no lleguen foto o modalidades.
    }
  }

  void removeUnavailable() {
    for (final issue in _unavailableIssues) {
      cart.removeItem(issue.productId);
    }
  }

  void acceptNewPrices() {
    final accepted = _priceIssues;
    _issues = _unavailableIssues;
    for (final issue in accepted) {
      if (issue.currentPrice != null) cart.setPrice(issue.productId, issue.currentPrice!);
    }
    notifyListeners();
  }

  /// Envía el pedido a cocina o reintenta, sin cambios, el que quedó sin confirmar.
  Future<void> submitOrder() async {
    if (isSubmitting || !diner.isReadyToOrder || (_pendingOrder == null && cart.items.isEmpty)) return;

    isSubmitting = true;
    submitError = null;
    notifyListeners();

    try {
      final order = _pendingOrder ?? await _prepareOrder();
      if (order == null) return;

      final detail = await _submit(diner, order);
      cart.completePendingOrder(order.requestId);
      if (diner.qrToken == order.qrToken) diner.setAttention(detail.attention.id);
      sent = (attentionId: detail.attention.id, count: order.itemCount);
    } catch (error) {
      if (_wasRejected(error)) cart.discardPendingOrder();
      submitError = errorMessage(error, 'No se pudo enviar el pedido. Revisa tu conexión y vuelve a intentarlo.');
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  /// Vuelve a permitir la edición. Si el envío anterior llegó, el próximo será un pedido adicional.
  void editUnconfirmedOrder() {
    if (isSubmitting) return;
    submitError = null;
    cart.discardPendingOrder();
  }

  /// Revisa el carrito antes de pasar al pago. Devuelve true si puede continuar.
  Future<bool> reviewForCheckout() async {
    final restaurantId = diner.restaurantId;
    if (restaurantId == null || cart.items.isEmpty || isCheckingOut) return false;

    isCheckingOut = true;
    submitError = null;
    notifyListeners();

    try {
      return await _matchesMenu(restaurantId);
    } catch (error) {
      submitError = errorMessage(error, 'No pudimos revisar tu orden. Revisa tu conexión y vuelve a intentarlo.');
      return false;
    } finally {
      isCheckingOut = false;
      notifyListeners();
    }
  }

  /// Guarda el envío antes de hacerlo: si la app se cierra a mitad, se reintenta el mismo.
  Future<PendingOrder?> _prepareOrder() async {
    final restaurantId = diner.restaurantId;
    final qrToken = diner.qrToken;

    if (restaurantId == null || qrToken == null || qrToken.isEmpty) {
      throw BusinessRuleError('Escanea el QR de tu mesa para enviar el pedido.');
    }

    if (!await _matchesMenu(restaurantId) || diner.qrToken != qrToken || cart.items.isEmpty) return null;

    final lines = buildOrderLines(cart.items, cart.orderNotes);
    if (lines.any((line) => line.customerNote.length > _maxNoteLength)) {
      throw BusinessRuleError('Las notas del pedido son muy largas. Acórtalas para poder enviarlo.');
    }

    final order = PendingOrder(requestId: _createRequestId(), qrToken: qrToken, lines: lines);
    cart.savePendingOrder(order);
    return order;
  }

  Future<bool> _matchesMenu(String restaurantId) async {
    final menu = await _loadMenu(restaurantId);
    _issues = findCartIssues(
      menu.products,
      [for (final item in cart.items) OrderItemCheck(productId: item.productId, name: item.name, unitPrice: item.price)],
    );
    return _issues.isEmpty;
  }

  /// El servidor respondió que no acepta el pedido. Sin conexión o con un error suyo no se sabe.
  bool _wasRejected(Object error) =>
      error is HttpError && error.status >= 400 && error.status < 500 && !_inconclusiveStatuses.contains(error.status);

  void _fillMissingImages() {
    for (final item in cart.items) {
      cart.setImageUrl(item.productId, _products[item.productId]?.imageUrl ?? '');
    }
  }

  void _ensureMode() {
    final modes = availableModes;
    if (modes.isEmpty || modes.contains(checkout.mode)) return;
    checkout.setMode(diner.isReadyToOrder && modes.contains(FulfillmentMode.dineIn) ? FulfillmentMode.dineIn : modes.first);
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    diner.removeListener(notifyListeners);
    cart.removeListener(notifyListeners);
    checkout.removeListener(notifyListeners);
    super.dispose();
  }
}

/// Productos del envío. El API no tiene notas generales: van con la del primer producto.
List<OrderLine> buildOrderLines(List<CartItem> items, String orderNotes) => [
      for (final (index, item) in items.indexed)
        OrderLine(
          productId: item.productId,
          quantity: item.quantity,
          customerNote: [
            item.notes.trim(),
            if (index == 0) orderNotes.trim(),
          ].where((note) => note.isNotEmpty).join(' · '),
        ),
    ];
