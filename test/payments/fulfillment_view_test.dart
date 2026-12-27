import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/core/utils/money.dart';
import 'package:restaurant_fronted_mobile/modules/payments/views/fulfillment_view.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';
import 'fulfillment_test_support.dart';

void main() {
  late FulfillmentFixture fixture;

  setUp(() async {
    await resetStorage();
    fixture = FulfillmentFixture();
  });

  Future<void> open(WidgetTester tester) => withFakeBackend(() async {
        tester.view.physicalSize = const Size(1000, 4000);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: fixture.diner),
              ChangeNotifierProvider.value(value: fixture.cart),
              ChangeNotifierProvider.value(value: fixture.checkout),
            ],
            child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: FulfillmentView())),
          ),
        );
        await tester.pumpAndSettle();
      });

  testWidgets('delivery muestra sus condiciones, el total con envío y lo que falta', (tester) async {
    fixture.checkout.contact.name = 'Ana';
    await open(tester);

    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Ana'), findsOneWidget);
    expect(find.text('Pedido mínimo: ${formatMoney(30, 'PEN')}'), findsOneWidget);
    expect(find.text('Llega en unos 55 min.'), findsOneWidget);
    expect(find.text(formatMoney(25, 'PEN')), findsOneWidget);

    await tester.tap(find.text('Continuar al pago'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa un teléfono válido para avisarte.'), findsOneWidget);
  });

  testWidgets('una modalidad que la sede no ofrece no se puede elegir', (tester) async {
    fixture.modes = ['DINE_IN', 'PICKUP'];
    await open(tester);

    expect(find.text('No disponible en esta sede'), findsOneWidget);
    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();
    expect(fixture.checkout.mode, isNull);
  });

  testWidgets('sin conexión permite reintentar', (tester) async {
    fixture.isOnline = false;
    await open(tester);
    expect(find.text('Continuar al pago'), findsNothing);

    fixture.isOnline = true;
    await withFakeBackend(() async {
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
    });
    expect(find.text('Continuar al pago'), findsOneWidget);
  });
}
