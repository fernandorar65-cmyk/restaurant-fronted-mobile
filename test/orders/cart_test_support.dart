import 'package:restaurant_fronted_mobile/core/storage/local_storage.dart';
import 'package:restaurant_fronted_mobile/modules/menus/types.dart';
import 'package:restaurant_fronted_mobile/modules/orders/cart_controller.dart';
import 'package:restaurant_fronted_mobile/modules/orders/customer_api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/pending_order.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/payments/checkout.dart';
import 'package:restaurant_fronted_mobile/stores/cart_store.dart';
import 'package:restaurant_fronted_mobile/stores/checkout_store.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> resetStorage() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await LocalStorage.init();
}

MenuProduct menuProduct(String id, {double price = 10, bool isAvailable = true}) =>
    MenuProduct.fromJson({'id': id, 'restaurantId': 'sede', 'name': id, 'price': price, 'isAvailable': isAvailable});

/// Carrito en la mesa 5 con un API falso que registra los envíos.
class CartFixture {
  CartFixture({List<MenuProduct>? menu}) : menu = menu ?? [menuProduct('ceviche'), menuProduct('lomo')];

  List<MenuProduct> menu;
  final List<PendingOrder> submitted = [];

  /// Resultado del próximo envío; lanza para simular un fallo.
  Future<void> Function() onSubmit = () async {};

  final DinerStore diner = DinerStore();
  final CartStore cart = CartStore();
  final CheckoutStore checkout = CheckoutStore();
  int _requests = 0;

  void seatAtTable() {
    diner.setTable(
      restaurantId: 'sede',
      restaurantSlug: 'sede',
      restaurantName: 'Sede',
      currency: 'PEN',
      tableNumber: '5',
      entry: 'qr',
    );
    diner.setQrToken('qr-5');
    diner.confirmTable();
    cart.ensureRestaurant('sede');
    checkout.ensureRestaurant('sede');
    checkout.setMode(FulfillmentMode.dineIn);
  }

  void add(String productId, {int quantity = 1}) =>
      cart.addItem(productId: productId, name: productId, price: 10, quantity: quantity);

  CartController controller() => CartController(
        diner: diner,
        cart: cart,
        checkout: checkout,
        loadSite: (_) async => null,
        loadMenu: (_) async => (categories: <MenuCategory>[], products: menu),
        createRequestId: () => 'request-${++_requests}',
        submit: (_, order) async {
          submitted.add(order);
          await onSubmit();
          return const CustomerAttentionDetail(
            attention: Attention(
              id: 'atencion',
              restaurantId: 'sede',
              tableNumber: '5',
              status: AttentionStatus.open,
              openedAt: '2026-01-01T12:00:00Z',
            ),
            products: [],
          );
        },
      );
}
