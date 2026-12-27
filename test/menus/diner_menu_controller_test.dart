import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/menus/diner_menu_controller.dart';
import 'package:restaurant_fronted_mobile/modules/menus/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';
import 'package:restaurant_fronted_mobile/stores/cart_store.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;

typedef _Menu = ({List<MenuCategory> categories, List<MenuProduct> products});

RestaurantSite _site(String id, {String status = 'active'}) =>
    RestaurantSite.fromJson({'id': id, 'slug': id, 'name': id, 'currency': 'PEN', 'status': status});

MenuProduct _product(String id, String category, {bool isAvailable = true}) => MenuProduct.fromJson(
    {'id': id, 'restaurantId': 'a', 'categoryId': category, 'name': id, 'description': '', 'price': 10, 'isAvailable': isAvailable});

MenuCategory _category(String id) => MenuCategory(id: id, restaurantId: 'a', menuId: 'm', name: id, description: '', position: 0);

_Menu _menu() => (
      categories: [_category('fondos'), _category('postres'), _category('vacía')],
      products: [_product('Ají de gallina', 'fondos'), _product('Lomo', 'fondos', isAvailable: false), _product('Flan', 'postres')],
    );

void main() {
  late DinerStore diner;
  late CartStore cart;

  setUp(() async {
    await resetStorage();
    diner = DinerStore();
    cart = CartStore();
  });

  DinerMenuController controller({Future<RestaurantSite?> Function(String slug)? site, Future<_Menu> Function(String id)? menu}) =>
      DinerMenuController(
        diner: diner,
        cart: cart,
        fetchSite: site ?? (slug) async => _site(slug),
        fetchMenu: menu ?? (_) async => _menu(),
      );

  void sitAt(String restaurantId) {
    diner.setTable(
        restaurantId: restaurantId, restaurantSlug: restaurantId, restaurantName: restaurantId, currency: 'PEN', tableNumber: '5', entry: 'qr');
    diner.confirmTable();
  }

  test('abrir una carta sin mesa la convierte en la sede actual', () async {
    final menu = controller();
    await menu.load('a');

    expect(diner.restaurantId, 'a');
    expect(menu.canOrder, isTrue);
    expect(menu.isOrderingHere, isFalse);
    expect(menu.categories.map((category) => category.id), ['fondos', 'postres'], reason: 'sin categorías vacías');
  });

  test('con mesa en otra sede la carta es solo de consulta', () async {
    sitAt('b');
    final menu = controller();
    await menu.load('a');
    menu.increase(menu.products.first);

    expect(diner.restaurantId, 'b');
    expect(menu.hasTableElsewhere, isTrue);
    expect(cart.itemCount, 0);
  });

  test('busca sin tildes y omite las categorías sin resultados', () async {
    final menu = controller();
    await menu.load('a');
    menu.search('aji');

    expect(menu.groups.single.items.single.name, 'Ají de gallina');
  });

  test('agrega productos disponibles y descuenta', () async {
    final menu = controller();
    await menu.load('a');
    final [available, soldOut, _] = menu.products;

    menu
      ..increase(available)
      ..increase(available)
      ..increase(soldOut)
      ..decrease(available);

    expect(cart.quantityOf(available.id), 1);
    expect(cart.quantityOf(soldOut.id), 0);
  });

  test('explica por qué no hay carta', () async {
    Future<String?> notice({Future<RestaurantSite?> Function(String)? site, Future<_Menu> Function(String)? menu}) async {
      final target = controller(site: site, menu: menu);
      await target.load('a');
      expect(target.isLoading, isFalse);
      return target.notice;
    }

    expect(await notice(site: (_) async => null), 'restaurant-not-found');
    expect(await notice(site: (slug) async => _site(slug, status: 'inactive')), 'restaurant-closed');
    expect(await notice(menu: (_) async => (categories: <MenuCategory>[], products: <MenuProduct>[])), 'empty-menu');
    expect(await notice(menu: (_) async => throw Exception('sin conexión')), 'connection');
  });

  group('una respuesta atrasada no cambia la sede ni vacía el carrito', () {
    test('al pasar a otra carta', () async {
      final slow = Completer<RestaurantSite?>();
      final menu = controller(site: (slug) => slug == 'a' ? slow.future : Future.value(_site(slug)));

      final first = menu.load('a');
      await menu.load('b');
      menu.increase(menu.products.first);
      slow.complete(_site('a'));
      await first;

      expect(diner.restaurantId, 'b');
      expect(menu.site?.id, 'b');
      expect(cart.itemCount, 1);
    });

    test('al salir de la pantalla', () async {
      final slow = Completer<RestaurantSite?>();
      final menu = controller(site: (_) => slow.future);
      final loading = menu.load('a');
      menu.dispose();
      slow.complete(_site('a'));
      await loading;

      expect(diner.restaurantId, isNull);
    });
  });
}
