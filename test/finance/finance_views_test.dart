import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/finance/views/finance_site_view.dart';
import 'package:restaurant_fronted_mobile/modules/finance/views/finance_view.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';
import 'finance_test_support.dart';

const _june = '?periodo=mes&fecha=2026-06-15';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  setUp(() async {
    await resetStorage();
    respond = (request) => switch (request.url.pathSegments.last) {
          'restaurants' => [
              {'id': '1', 'name': 'Centro', 'currencyCode': 'PEN', 'status': 'ACTIVE'},
              {'id': '2', 'name': 'Playa', 'currencyCode': 'PEN', 'status': 'ACTIVE'},
              {'id': '3', 'name': 'Norte', 'currencyCode': 'PEN', 'status': 'ACTIVE'},
            ],
          'dailyFinancials' => [
              dailyJson('2026-06-10'),
              dailyJson('2026-05-10', revenue: 80),
              dailyJson('2026-06-10', site: '2', revenue: 20),
            ],
          _ => null,
        };
  });

  Future<void> open(WidgetTester tester, String location) => withFakeBackend(() async {
        tester.view.physicalSize = const Size(1200, 10000);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);

        final router = GoRouter(
          initialLocation: location,
          routes: [
            GoRoute(path: '/owner/finanzas', builder: (_, _) => const Scaffold(body: FinanceView())),
            GoRoute(
              path: '/owner/finanzas/:id',
              builder: (_, state) => Scaffold(body: FinanceSiteView(restaurantId: state.pathParameters['id']!)),
            ),
          ],
        );
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => SessionStore(),
            child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
      });

  testWidgets('la cadena muestra los locales, avisa cuáles no vendieron y permite filtrar', (tester) async {
    await open(tester, '/owner/finanzas$_june');

    expect(find.text('Sin ventas en este período: Norte.'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('20'), findsWidgets);

    await tester.tap(find.widgetWithText(FilterChip, 'Norte'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sin ventas en este período'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'Playa'));
    await tester.pumpAndSettle();
    expect(find.text('Total'), findsNothing);

    // El último local no se puede quitar.
    await tester.tap(find.widgetWithText(FilterChip, 'Centro'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Centro')).selected, isTrue);
  });

  testWidgets('el detalle del local muestra la cascada, los métodos y los gastos', (tester) async {
    await open(tester, '/owner/finanzas/1$_june');

    expect(find.text('De ingresos a ganancia'), findsOneWidget);
    expect(find.text('− Insumos'), findsOneWidget);
    expect(find.text('Ingresos por método de pago'), findsOneWidget);
    expect(find.text('Gastos por categoría'), findsOneWidget);
    expect(find.text('Detalle por día'), findsOneWidget);
    expect(find.textContaining('+25'), findsWidgets);
  });

  testWidgets('un local sin ventas muestra el aviso en lugar de las secciones', (tester) async {
    await open(tester, '/owner/finanzas/3$_june');

    expect(find.textContaining('No hay ventas registradas en este período'), findsOneWidget);
    expect(find.text('De ingresos a ganancia'), findsNothing);
  });
}
