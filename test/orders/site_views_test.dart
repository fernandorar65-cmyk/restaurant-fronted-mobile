import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:restaurant_fronted_mobile/modules/orders/views/site_accounts_view.dart';
import 'package:restaurant_fronted_mobile/modules/orders/views/site_orders_view.dart';
import 'package:restaurant_fronted_mobile/modules/orders/widgets/service_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import '../support/fake_backend.dart';
import 'cart_test_support.dart' show resetStorage;
import 'site_test_support.dart';

void main() {
  setUpAll(() async {
    tz_data.initializeTimeZones();
    await initializeDateFormatting('es');
  });

  setUp(() async {
    await resetStorage();
    respond = (request) => switch (request.url.pathSegments.last) {
          'restaurants' => {'items': [siteJson], 'meta': {'totalPages': 1}},
          'sede' => siteJson,
          'attentions' => [
              {'id': 'a', 'restaurantId': 'sede', 'tableNumber': '5', 'status': 'account-requested', 'openedAt': '2026-01-01T17:00:00Z'},
              {
                'id': 'b',
                'restaurantId': 'sede',
                'tableNumber': '9',
                'status': 'closed',
                'openedAt': '2026-01-01T17:00:00Z',
                'closedAt': '2026-01-01T19:30:00Z',
              },
            ],
          'orderedProducts' => [siteProduct('ceviche', price: 30).toJson()],
          _ => <Object?>[],
        };
  });

  testWidgets('la lista de pedidos muestra la ronda por confirmar y pide motivo para rechazar', (tester) async {
    await withFakeBackend(() => pumpSiteView(tester, const SiteOrdersView(siteSlug: 'centro'), query: '?vista=lista'));

    expect(find.text('Por confirmar'), findsOneWidget);
    expect(find.text('Confirmar ronda (1)'), findsOneWidget);
    expect(find.text('Mostrar cerradas'), findsOneWidget);

    await tester.tap(find.text('Rechazar'));
    await tester.pumpAndSettle();
    expect(find.byType(ReasonBox), findsOneWidget);
    expect(find.text('Motivo del rechazo (ej: agotado)'), findsOneWidget);

    await tester.tap(find.text('Tablero'));
    await tester.pumpAndSettle();
    expect(find.text('Mostrar cerradas'), findsNothing);
    expect(find.textContaining('Mesa 5'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('las cuentas muestran primero las que se cobran y permiten filtrar y buscar', (tester) async {
    await withFakeBackend(() => pumpSiteView(tester, const SiteAccountsView(siteSlug: 'centro')));

    expect(find.text('PENDIENTE POR COBRAR'), findsOneWidget);
    expect(find.text('Mesa 5'), findsOneWidget);
    expect(find.text('Cobrar →'), findsOneWidget);
    expect(find.text('Mesa 9'), findsNothing);

    await tester.tap(find.text('Cerradas y canceladas'));
    await tester.pumpAndSettle();
    expect(find.text('Mesa 9'), findsOneWidget);
    expect(find.textContaining('Cerró 1 ene'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mesa 5');
    await tester.pumpAndSettle();
    expect(find.text('No hay cuentas que coincidan.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
