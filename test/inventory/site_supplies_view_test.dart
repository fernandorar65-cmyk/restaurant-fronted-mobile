import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/modules/inventory/views/site_supplies_view.dart';
import 'package:restaurant_fronted_mobile/router/routes.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';

const _site = {'id': 'sede', 'slug': 'centro', 'name': 'Sede Centro', 'status': 'ACTIVE', 'currencyCode': 'PEN', 'timezone': 'America/Lima'};

const _user = AuthUser(
  id: 'u',
  name: 'Ana',
  email: 'ana@example.com',
  roleId: null,
  roleName: null,
  permissions: ['inventory.manage'],
  restaurantIds: [],
  employeeId: null,
  organizationId: 'org',
);

void main() {
  setUpAll(() async {
    tz_data.initializeTimeZones();
    await initializeDateFormatting('es');
  });

  setUp(resetStorage);

  testWidgets('busca insumos y abre los movimientos desde la pestaña', (tester) async {
    tester.view.physicalSize = const Size(1600, 5000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    respond = (request) => switch (request.url.pathSegments.last) {
          'restaurants' => {'items': [_site], 'meta': {'totalPages': 1}},
          'sede' => _site,
          'inventoryItems' => [
              {'id': '1', 'restaurantId': 'sede', 'name': 'Arroz', 'stock': 10, 'minStock': 2, 'unit': 'kg'},
              {'id': '2', 'restaurantId': 'sede', 'name': 'Limón', 'stock': 0, 'minStock': 2, 'unit': 'kg'},
            ],
          'inventoryMovements' => [
              {
                'id': 'm',
                'restaurantId': 'sede',
                'itemId': '1',
                'itemName': 'Arroz',
                'unit': 'kg',
                'type': 'waste',
                'delta': -1,
                'stockAfter': 10,
                'reason': 'Vencido',
                'createdAt': '2026-06-10T17:00:00Z',
              },
            ],
          _ => <Object?>[],
        };

    final router = GoRouter(
      initialLocation: Routes.siteSupplies('centro'),
      routes: [
        GoRoute(
          path: Routes.siteSupplies('centro'),
          builder: (_, state) => Scaffold(body: SiteSuppliesView(siteSlug: 'centro', view: state.uri.queryParameters['vista'])),
        ),
      ],
    );

    await withFakeBackend(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SessionStore()..user = _user),
            ChangeNotifierProvider(create: (_) => ToastStore()),
          ],
          child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
    });

    expect(find.text('Arroz'), findsOneWidget);
    expect(find.text('Limón'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'limon');
    await tester.pumpAndSettle();
    expect(find.text('Arroz'), findsNothing);
    expect(find.text('Limón'), findsOneWidget);

    await tester.tap(find.text('Movimientos'));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.queryParameters, {'vista': 'movimientos'});
    expect(find.textContaining('Vencido'), findsOneWidget);
    expect(find.text('Limón'), findsNothing);
  });
}
