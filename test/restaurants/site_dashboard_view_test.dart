import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/views/site_dashboard_view.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/site_activity_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';
import 'site_tables_test_support.dart';

const _site = {
  'id': 'sede',
  'slug': 'centro',
  'name': 'Sede Centro',
  'status': 'ACTIVE',
  'currencyCode': 'PEN',
  'timezone': 'America/Lima',
};

const _user = AuthUser(
  id: 'u',
  name: 'Ana',
  email: 'ana@example.com',
  roleId: null,
  roleName: null,
  permissions: ['orders.manage'],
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

  testWidgets('muestra el plano y bloquea eliminar una mesa con atención abierta', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    respond = (request) => switch (request.url.pathSegments.last) {
          'restaurants' => {'items': [_site], 'meta': {'totalPages': 1}},
          'sede' => _site,
          'siteOperations' => [
              operationJson([tableJson('1'), tableJson('2', floorId: 'p2')]),
            ],
          'attentions' => [
              {'id': 'a', 'restaurantId': 'sede', 'tableNumber': '2', 'status': 'open', 'openedAt': '2026-01-01T17:00:00Z'},
            ],
          _ => <Object?>[],
        };

    await withFakeBackend(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SessionStore()..user = _user),
            ChangeNotifierProvider(create: (_) => ToastStore()),
            ChangeNotifierProvider(create: (context) => SiteActivityStore(context.read(), context.read())),
          ],
          child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: SiteDashboardView(siteSlug: 'centro'))),
        ),
      );
      await tester.pumpAndSettle();
    });

    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('TERRAZA'), findsOneWidget);
    expect(find.text('MESA SELECCIONADA · M-2'), findsOneWidget);
    expect(find.text('Ver detalle'), findsOneWidget);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('La mesa 2 tiene una atención abierta'), findsOneWidget);
    expect(find.text('Eliminar mesa'), findsNothing);
  });
}
