import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/orders/views/cart_view.dart';

import 'cart_test_support.dart';

void main() {
  late CartFixture fixture;

  setUp(() async {
    await resetStorage();
    fixture = CartFixture()..seatAtTable();
  });

  Future<void> pumpCart(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: CartView(controller: fixture.controller())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sin productos muestra el carrito vacío', (tester) async {
    await pumpCart(tester);
    expect(find.text('Tu carrito está vacío'), findsOneWidget);
  });

  testWidgets('cambia la cantidad y quita el producto', (tester) async {
    fixture.add('ceviche');
    await pumpCart(tester);

    await tester.tap(find.byTooltip('Agregar una unidad de ceviche'));
    await tester.pumpAndSettle();
    expect(find.text('2 productos'), findsOneWidget);

    await tester.tap(find.byTooltip('Quitar una unidad de ceviche'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quitar ceviche'));
    await tester.pumpAndSettle();
    expect(find.text('Tu carrito está vacío'), findsOneWidget);
  });

  testWidgets('guarda la nota de cocina', (tester) async {
    fixture.add('ceviche');
    await pumpCart(tester);

    await tester.tap(find.text('Agregar nota para cocina'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nota para cocina'), 'Sin ají');
    await tester.pumpAndSettle();

    expect(find.text('Nota: Sin ají'), findsOneWidget);
    expect(fixture.cart.items.single.notes, 'Sin ají');
  });

  testWidgets('envía el pedido y muestra la confirmación', (tester) async {
    fixture.add('ceviche');
    await pumpCart(tester);

    await tester.tap(find.text('Enviar pedido a cocina'));
    await tester.pumpAndSettle();

    expect(find.text('Ver cómo va mi pedido'), findsOneWidget);
  });

  testWidgets('sin respuesta bloquea la edición hasta confirmar que se quiere modificar', (tester) async {
    fixture.add('ceviche');
    fixture.onSubmit = () async => throw HttpError('Sin conexión', 0);
    await pumpCart(tester);

    await tester.tap(find.text('Enviar pedido a cocina'));
    await tester.pumpAndSettle();
    expect(find.text('Reintentar envío'), findsOneWidget);

    await tester.tap(find.byTooltip('Agregar una unidad de ceviche'));
    await tester.pumpAndSettle();
    expect(fixture.cart.quantityOf('ceviche'), 1);

    await tester.tap(find.text('Modificar pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modificar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Agregar una unidad de ceviche'));
    await tester.pumpAndSettle();
    expect(fixture.cart.quantityOf('ceviche'), 2);
  });
}
