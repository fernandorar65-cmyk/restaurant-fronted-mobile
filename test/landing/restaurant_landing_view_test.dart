import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/landing/views/restaurant_landing_view.dart';
import 'package:restaurant_fronted_mobile/stores/theme_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;

void main() {
  setUp(resetStorage);

  Future<void> open(WidgetTester tester, {bool disableAnimations = false}) async {
    tester.view.physicalSize = const Size(2000, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeStore(),
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) =>
            MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations), child: child!),
        home: const RestaurantLandingView(),
      ),
    ));
    await tester.pump();
  }

  testWidgets('los accesos llevan a su sección y las preguntas se abren de a una', (tester) async {
    await open(tester, disableAnimations: true);
    const first = 'No. Funciona en el navegador de cualquier celular';
    expect(find.textContaining(first), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'Preguntas'));
    await tester.pumpAndSettle();
    expect(find.text('Lo que suelen preguntarnos').hitTestable(), findsOneWidget);

    await tester.tap(find.text('¿Puedo gestionar varios locales?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Desde una sola cuenta administras'), findsOneWidget);
    expect(find.textContaining(first), findsNothing);
  });

  testWidgets('la actividad en vivo rota, salvo que se pida menos movimiento', (tester) async {
    await open(tester);
    expect(find.text('Mesa 4 · 3 platos'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3300));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Delivery D-2041 · 2 platos'), findsOneWidget);

    await open(tester, disableAnimations: true);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Delivery D-2041 · 2 platos'), findsOneWidget);
  });
}
