import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/config/demo_access.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/mock/mock_api_client.dart';
import 'package:restaurant_fronted_mobile/modules/orders/api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/checkout_order.dart';
import 'package:restaurant_fronted_mobile/modules/orders/customer_api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/payments/api.dart';
import 'package:restaurant_fronted_mobile/modules/payments/checkout.dart';
import 'package:restaurant_fronted_mobile/modules/payments/checkout_controller.dart';
import 'package:restaurant_fronted_mobile/modules/payments/payment_controller.dart';
import 'package:restaurant_fronted_mobile/modules/payments/types.dart';
import 'package:restaurant_fronted_mobile/stores/cart_store.dart';
import 'package:restaurant_fronted_mobile/stores/checkout_store.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;

void main() {
  late DinerStore diner;
  late CartStore cart;
  late CheckoutStore checkout;

  setUpAll(() => apiClientFactory = () => MockApiClient(latency: Duration.zero));

  void browse(String restaurantId) =>
      diner.browse(restaurantId: restaurantId, restaurantSlug: restaurantId, restaurantName: restaurantId, currency: 'PEN');

  setUp(() async {
    await resetStorage();
    diner = DinerStore();
    browse(demoTable.restaurantId);
    cart = CartStore()
      ..ensureRestaurant(demoTable.restaurantId)
      ..addItem(productId: 'sede-1-ceviche-clasico', name: 'Ceviche clásico', price: 42, quantity: 2);
    checkout = CheckoutStore()..ensureRestaurant(demoTable.restaurantId);
    checkout.contact = CheckoutContact(name: 'Camila', phone: '999888777');
    checkout.pickup = PickupDetails(arrivalTime: '20:30');
    checkout.delivery = DeliveryDetails(address: 'Av. Larco 123');
  });

  PaymentController payment({OrderPlacer placeOrder = placeCheckoutOrder}) {
    final controller = CheckoutController(diner: diner, cart: cart, checkout: checkout);
    final payment = PaymentController(checkout: controller, placeOrder: placeOrder, gatewayDelay: Duration.zero);
    addTearDown(() {
      payment.dispose();
      controller.dispose();
    });
    return payment;
  }

  for (final (mode, label) in [(FulfillmentMode.pickup, 'Recojo'), (FulfillmentMode.delivery, 'Delivery')]) {
    test('al pagar un pedido de $label se crea, queda en Mi pedido y le llega pagado al restaurante', () async {
      checkout.setMode(mode);

      expect(await payment().pay(PaymentMethod.yape, 'Yape'), isTrue);

      final id = diner.attentionId!;
      expect(checkout.lastReceipt?.attentionId, id);
      expect(checkout.lastReceipt?.isPaymentRegistered, isTrue);
      expect(cart.items, isEmpty);

      final detail = await fetchCustomerAttention(diner, id);
      expect(detail?.attention.fulfillmentMode, mode);
      expect(detail?.products.single.status, OrderedProductStatus.sent);

      final received = (await fetchAttentionsWithProductsBySite(demoTable.restaurantId)).firstWhere((item) => item.id == id);
      expect(received.placeLabel, startsWith(label));
      expect(received.guestName, 'Camila');
      expect(received.products.single.quantity, 2);
      expect((await fetchPaymentsByAttention(id)).single.amount, 84);
    });
  }

  test('en mesa con el código escrito a mano, el pedido va a esa mesa', () async {
    diner.setTableCode(demoTable.restaurantId, 'T-9');
    checkout.setMode(FulfillmentMode.dineIn);

    expect(await payment().pay(PaymentMethod.card, 'Visa'), isTrue);
    expect((await fetchCustomerAttention(diner, diner.attentionId!))?.attention.placeLabel, 'Mesa 09');
  });

  test('si la mesa no existe, avisa y conserva el carrito', () async {
    diner.setTableCode(demoTable.restaurantId, '99');
    checkout.setMode(FulfillmentMode.dineIn);
    final controller = payment();

    expect(await controller.pay(PaymentMethod.card, 'Visa'), isFalse);
    expect(controller.error, contains('99'));
    expect(controller.isProcessing, isFalse);
    expect(cart.itemCount, 2);
    expect(cart.pendingOrder, isNull);
    expect(diner.attentionId, isNull);
  });

  test('reintentar el mismo pedido no lo duplica ni lo cobra dos veces', () async {
    checkout.setMode(FulfillmentMode.pickup);
    Future<PlacedOrder> place() => placeCheckoutOrder(diner: diner, cart: cart, checkout: checkout, method: PaymentMethod.card);

    final first = await place();
    final second = await place();

    expect(second.attentionId, first.attentionId);
    expect(await fetchOrderedProductsByAttention(first.attentionId), hasLength(1));
    expect(await fetchPaymentsByAttention(first.attentionId), hasLength(1));

    checkout.setMode(FulfillmentMode.delivery);
    expect((await place()).attentionId, isNot(first.attentionId));
  });

  test('mirar otra sede no pierde el pedido en curso', () async {
    checkout.setMode(FulfillmentMode.pickup);
    await payment().pay(PaymentMethod.card, 'Visa');
    final id = diner.attentionId;

    browse('sede-2');

    expect(diner.attentionId, id);
    expect(DinerStore().attentionId, id);
  });
}
