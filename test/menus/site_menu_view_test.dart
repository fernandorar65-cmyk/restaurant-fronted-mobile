import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/modules/menus/views/site_menu_view.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';

const _site = {'id': 'sede', 'slug': 'centro', 'name': 'Sede Centro', 'status': 'ACTIVE', 'currencyCode': 'PEN', 'timezone': 'America/Lima'};

const _user = AuthUser(
  id: 'u',
  name: 'Ana',
  email: 'ana@example.com',
  roleId: null,
  roleName: null,
  permissions: ['menu.manage'],
  restaurantIds: [],
  employeeId: null,
  organizationId: 'org',
);

Map<String, Object?> _category(String id, String name, int position) =>
    {'id': id, 'restaurantId': 'sede', 'menuId': 'm', 'name': name, 'description': '', 'position': position};

Map<String, Object?> _product(String id, String category, String name) => {
      'id': id,
      'restaurantId': 'sede',
      'categoryId': category,
      'name': name,
      'description': '',
      'price': 20,
      'imageUrl': '',
      'isAvailable': true,
      'tags': <String>[],
      'allergens': <String>[],
    };

void main() {
  setUp(resetStorage);

  testWidgets('avisa que no hay menú activo y filtra los productos por categoría', (tester) async {
    tester.view.physicalSize = const Size(1600, 5000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    respond = (request) => switch (request.url.pathSegments.last) {
          'restaurants' => {'items': [_site], 'meta': {'totalPages': 1}},
          'sede' => _site,
          'menus' => [
              {'id': 'm', 'restaurantId': 'sede', 'name': 'Carta', 'status': 'draft'},
            ],
          'menuCategories' => [_category('e', 'Entradas', 1), _category('f', 'Fondos', 2)],
          'menuProducts' => [_product('1', 'e', 'Causa'), _product('2', 'f', 'Lomo saltado')],
          _ => <Object?>[],
        };

    await withFakeBackend(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SessionStore()..user = _user),
            ChangeNotifierProvider(create: (_) => ToastStore()),
          ],
          child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: SiteMenuView(siteSlug: 'centro'))),
        ),
      );
      await tester.pumpAndSettle();
    });

    expect(find.textContaining('no tiene ningún menú activo'), findsOneWidget);
    expect(find.text('Causa'), findsOneWidget);
    expect(find.text('Lomo saltado'), findsOneWidget);

    await tester.tap(find.textContaining('Fondos').first);
    await tester.pumpAndSettle();
    expect(find.text('Causa'), findsNothing);
    expect(find.text('Lomo saltado'), findsOneWidget);
    expect(find.text('Todas (2)'), findsOneWidget);
  });
}
