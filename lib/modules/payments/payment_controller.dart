import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../core/utils/time.dart';
import '../../stores/cart_store.dart';
import '../../stores/checkout_store.dart';
import '../../stores/diner_store.dart';
import 'api.dart';
import 'checkout.dart';
import 'checkout_controller.dart';
import 'types.dart';

/// Tiempo que se suma a la preparación para llegar a la dirección.
const int _deliveryTripMin = 20;

/// Pedido creado en el restaurante tras el pago.
class PlacedOrder {
  const PlacedOrder({required this.attentionId, required this.number, required this.isPaymentRegistered});

  final String attentionId;

  /// Número con el que el restaurante identifica el pedido.
  final String number;

  /// false = el pedido llegó, pero el pago no quedó anotado en su cuenta.
  final bool isPaymentRegistered;
}

/// Crea el pedido del checkout. Lo implementa el módulo de pedidos y lo conecta el router,
/// para que pagos no dependa de pedidos.
typedef OrderPlacer = Future<PlacedOrder> Function({
  required DinerStore diner,
  required CartStore cart,
  required CheckoutStore checkout,
  required PaymentMethod method,
});

/// Paso 3 del checkout: cobro (simulado, no hay pasarela), creación del pedido y comprobante.
class PaymentController extends ChangeNotifier {
  PaymentController({
    required this.checkout,
    required this._placeOrder,
    this._gatewayDelay = const Duration(milliseconds: 1400),
  });

  final CheckoutController checkout;
  final OrderPlacer _placeOrder;
  final Duration _gatewayDelay;
  bool _disposed = false;

  bool isProcessing = false;
  String? error;

  /// Devuelve true si el pedido quedó creado. Si falla, el carrito se conserva para reintentar.
  Future<bool> pay(PaymentMethod method, String paymentDetail) async {
    final mode = checkout.checkout.mode;
    if (mode == null || isProcessing || checkout.cart.items.isEmpty) return false;

    isProcessing = true;
    error = null;
    notifyListeners();

    try {
      await Future<void>.delayed(_gatewayDelay);
      final order = await _placeOrder(diner: checkout.diner, cart: checkout.cart, checkout: checkout.checkout, method: method);

      checkout.checkout.setReceipt(_receipt(order, mode, method, paymentDetail));
      checkout.cart.clear();
      checkout.checkout.setMethod(null);
      return true;
    } catch (cause) {
      error = errorMessage(cause, 'No se pudo crear tu pedido. Tu carrito sigue guardado: vuelve a intentarlo.');
      return false;
    } finally {
      isProcessing = false;
      notifyListeners();
    }
  }

  CheckoutReceipt _receipt(PlacedOrder order, FulfillmentMode mode, PaymentMethod method, String paymentDetail) => CheckoutReceipt(
        attentionId: order.attentionId,
        code: order.number,
        isPaymentRegistered: order.isPaymentRegistered,
        restaurantName: checkout.site?.name ?? checkout.diner.restaurantName ?? '',
        mode: mode,
        fulfillmentDetail: _fulfillmentDetail(mode),
        methodLabel: paymentMethodLabel[method]!,
        paymentDetail: paymentDetail,
        items: [
          for (final item in checkout.cart.items) CheckoutReceiptItem(name: item.name, quantity: item.quantity, price: item.price),
        ],
        deliveryFee: checkout.deliveryFee,
        total: checkout.total,
        currency: checkout.diner.currency,
        readyAt: _readyAt(mode),
        createdAt: nowIso(),
      );

  String _fulfillmentDetail(FulfillmentMode mode) {
    final CheckoutStore(:pickup, :delivery) = checkout.checkout;

    return switch (mode) {
      FulfillmentMode.dineIn => 'Mesa ${checkout.diner.tableCode}',
      FulfillmentMode.pickup => 'Llegada ${pickup.arrivalTime} · ${pickup.eatIn ? 'Come en el local' : 'Para llevar'}',
      FulfillmentMode.delivery => delivery.address,
    };
  }

  String _readyAt(FulfillmentMode mode) {
    if (mode == FulfillmentMode.pickup) return checkout.checkout.pickup.arrivalTime;

    final trip = mode == FulfillmentMode.delivery ? _deliveryTripMin : 0;
    final date = DateTime.now().add(Duration(minutes: checkout.prepMinutes + trip));
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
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
