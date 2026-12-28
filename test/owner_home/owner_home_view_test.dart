import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/owner_home/views/owner_home_view.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';

Map<String, Object?> _site(String id, String name) =>
    {'id': id, 'slug': id, 'name': name, 'status': 'ACTIVE', 'currencyCode': 'PEN', 'timezone': 'America/Lima'};

const _user = AuthUser(
  id: 'u',
  name: 'Ana',
  email: 'ana@example.com',
  roleId: null,
  roleName: null,
  permissions: ['org.manage'],
  restaurantIds: [],
  employeeId: null,
  organizationId: 'org',
);

void main() {
  setUp(resetStorage);

  testWidgets('lista las sedes, las filtra por texto y permite limpiar la búsqueda', (tester) async {
    tester.view.physicalSize = const Size(1600, 5000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    respond = (request) => switch (request.url.pathSegments.last) {
          'restaurants' => {'items': [_site('1', 'Centro'), _site('2', 'Playa')], 'meta': {'totalPages': 1}},
          _ => <Object?>[],
        };

    await withFakeBackend(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SessionStore()..user = _user),
            ChangeNotifierProvider(create: (_) => ToastStore()),
          ],
          child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: OwnerHomeView())),
        ),
      );
      await tester.pumpAndSettle();
    });

    expect(find.text('Mis sedes'), findsOneWidget);
    expect(find.text('Nueva sede'), findsOneWidget);
    // Sin permiso de reportes, insumos ni mesas no se muestran esos datos.
    expect(find.text('Hoy'), findsNothing);
    expect(find.text('Aforo'), findsNothing);
    expect(find.text('Centro'), findsOneWidget);
    expect(find.text('Entrar'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField), 'playa');
    await tester.pumpAndSettle();
    expect(find.text('Centro'), findsNothing);
    expect(find.text('Playa'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nada');
    await tester.pumpAndSettle();
    expect(find.text('Ninguna sede coincide con la búsqueda.'), findsOneWidget);

    await tester.tap(find.byTooltip('Borrar búsqueda'));
    await tester.pumpAndSettle();
    expect(find.text('Centro'), findsOneWidget);
    expect(find.byTooltip('Borrar búsqueda'), findsNothing);
  });
}
