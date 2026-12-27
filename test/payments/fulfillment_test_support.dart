import 'package:restaurant_fronted_mobile/stores/cart_store.dart';
import 'package:restaurant_fronted_mobile/stores/checkout_store.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

import '../support/fake_backend.dart';

/// Carta y sede servidas por el backend simulado: delivery a 5 con pedido mínimo de 30.
class FulfillmentFixture {
  FulfillmentFixture() {
    diner.browse(restaurantId: 'sede', restaurantSlug: 'sede', restaurantName: 'Sede', currency: 'PEN');
    cart.ensureRestaurant('sede');
    checkout.ensureRestaurant('sede');
    cart.addItem(productId: 'lomo', name: 'Lomo', price: 10, quantity: 2);

    respond = (request) {
      if (!isOnline) return null;
      if (request.url.path.endsWith('/menu')) {
        return {
          'menu': {'id': 'm'},
          'sections': <Object?>[],
          'products': [
            {'id': 'lomo', 'name': 'Lomo', 'price': 10, 'preparationMinutes': 25},
          ],
        };
      }
      return {
        'id': 'sede',
        'slug': 'sede',
        'name': 'Sede',
        'currencyCode': 'PEN',
        'services': [
          for (final mode in modes) {'fulfillmentMode': mode, 'deliveryFee': 5, 'minimumOrderAmount': 30},
        ],
      };
    };
  }

  final DinerStore diner = DinerStore();
  final CartStore cart = CartStore();
  final CheckoutStore checkout = CheckoutStore();
  List<String> modes = ['DINE_IN', 'PICKUP', 'DELIVERY'];
  bool isOnline = true;
}
