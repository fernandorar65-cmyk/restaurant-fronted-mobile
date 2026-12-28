import '../../core/errors/app_errors.dart';
import '../../core/utils/json.dart';
import '../../stores/cart_store.dart';
import '../../stores/checkout_store.dart';
import '../../stores/diner_store.dart';
import '../payments/checkout.dart';
import '../payments/payment_controller.dart';
import '../payments/types.dart';
import 'account_api.dart' as account_api;
import 'cart_controller.dart';
import 'customer_api.dart';
import 'pending_order.dart';

/// Crea en el restaurante el pedido pagado en el checkout y lo deja en Mi pedido.
Future<PlacedOrder> placeCheckoutOrder({
  required DinerStore diner,
  required CartStore cart,
  required CheckoutStore checkout,
  required PaymentMethod method,
}) async {
  final restaurantId = diner.restaurantId;
  final mode = checkout.mode;

  if (restaurantId == null || mode == null) {
    throw BusinessRuleError('Elige una sede y cómo quieres recibir tu pedido.');
  }

  final destination = _destination(restaurantId, mode, diner, checkout);
  final order = _pendingOrder(cart, destination.toString());

  final CustomerAttentionDetail detail;
  try {
    detail = await startDinerAttention(diner, {
      ...destination,
      'requestId': order.requestId,
      'items': order.lines.map((line) => line.toJson()).toList(),
    });
  } catch (error) {
    if (wasOrderRejected(error)) cart.discardPendingOrder();
    rethrow;
  }

  final attention = detail.attention;
  diner.setAttention(attention.id, atTable: mode == FulfillmentMode.dineIn);

  return PlacedOrder(
    attentionId: attention.id,
    number: attention.attentionNumber ?? attention.id,
    isPaymentRegistered: await _registerPayment(attention.id, order.requestId, cart.subtotal, method, checkout.contact.name),
  );
}

/// Reintenta el mismo envío solo si no cambió nada: el API ignora los cambios de un `requestId` repetido.
PendingOrder _pendingOrder(CartStore cart, String destination) {
  final lines = buildOrderLines(cart.items, cart.orderNotes);

  if (lines.any((line) => line.customerNote.length > maxCustomerNoteLength)) {
    throw BusinessRuleError('Las notas del pedido son muy largas. Acórtalas para poder enviarlo.');
  }

  final pending = cart.pendingOrder;
  if (pending != null && pending.qrToken == destination && _sameLines(pending.lines, lines)) return pending;

  final order = PendingOrder(requestId: createRequestId(), qrToken: destination, lines: lines);
  cart.savePendingOrder(order);
  return order;
}

bool _sameLines(List<OrderLine> a, List<OrderLine> b) =>
    a.map((line) => line.toJson().toString()).join('|') == b.map((line) => line.toJson().toString()).join('|');

JsonMap _destination(String restaurantId, FulfillmentMode mode, DinerStore diner, CheckoutStore checkout) {
  if (mode == FulfillmentMode.dineIn) {
    final qrToken = diner.tableNumber == diner.tableCode ? diner.qrToken : null;

    return {
      'fulfillmentMode': mode.apiValue,
      // El API real solo acepta el token del QR; el código escrito a mano lo resuelve el mock.
      if (qrToken != null) 'qrToken': qrToken else ...{'restaurantId': restaurantId, 'tableCode': diner.tableCode},
    };
  }

  final CheckoutStore(:contact, :pickup, :delivery) = checkout;
  final reference = delivery.reference.trim();

  return {
    'fulfillmentMode': mode.apiValue,
    'restaurantId': restaurantId,
    'fulfillment': {
      'customerName': contact.name.trim(),
      'customerPhone': contact.phone.trim(),
      if (mode == FulfillmentMode.pickup) ...{
        'scheduledAt': _todayAt(pickup.arrivalTime),
        'eatAtRestaurant': pickup.eatIn,
      } else ...{
        'deliveryAddress': delivery.address.trim(),
        if (reference.isNotEmpty) 'deliveryReference': reference,
        if (delivery.lat != null) 'latitude': delivery.lat,
        if (delivery.lng != null) 'longitude': delivery.lng,
      },
    },
  };
}

/// Fecha y hora ISO de hoy a las [time] ("HH:MM").
String _todayAt(String time) {
  final [hour, minute] = time.split(':').map(int.parse).toList();
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour, minute).toUtc().toIso8601String();
}

/// Anota el pago en la cuenta. Si falla, el pedido ya existe: no se pierde ni se vuelve a enviar.
Future<bool> _registerPayment(String attentionId, String requestId, double amount, PaymentMethod method, String payerName) async {
  try {
    await account_api.createPayment(CreatePaymentPayload(
      attentionId: attentionId,
      allocations: const [],
      amount: amount,
      method: method,
      status: PaymentStatus.paid,
      payerName: payerName.trim().isEmpty ? null : payerName.trim(),
      requestId: requestId,
    ));
    return true;
  } catch (_) {
    return false;
  }
}
