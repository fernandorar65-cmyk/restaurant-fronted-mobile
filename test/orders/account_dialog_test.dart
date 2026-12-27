import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/orders/widgets/account_dialog.dart';
import 'package:restaurant_fronted_mobile/modules/payments/types.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import 'account_test_support.dart';
import 'cart_test_support.dart' show resetStorage;

void main() {
  late FakeAccountApi fake;
  late int changes;

  setUpAll(() async {
    tz_data.initializeTimeZones();
    await initializeDateFormatting('es');
  });

  setUp(() async {
    await resetStorage();
    fake = FakeAccountApi();
    changes = 0;
  });

  Future<void> openDialog(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SessionStore()),
          ChangeNotifierProvider(create: (_) => ToastStore()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AccountDialog(
              attention: openAttention,
              products: [orderedProduct('ceviche', 30), orderedProduct('lomo', 20)],
              currency: 'PEN',
              timezone: 'America/Lima',
              api: fake.api,
              onChanged: () async => changes++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder chargeButton() => find.textContaining('Cobrar ');

  testWidgets('dividir actualiza el campo y el botón de cobro', (tester) async {
    await openDialog(tester);

    await tester.tap(find.text('Un monto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '12.50'), findsOneWidget);
    expect(tester.widget<Text>(chargeButton()).data, contains('12,50'));

    await tester.enterText(find.widgetWithText(TextField, '12.50'), '60');
    await tester.pumpAndSettle();
    expect(find.textContaining('El monto supera el saldo'), findsOneWidget);
    await tester.tap(chargeButton());
    await tester.pumpAndSettle();
    expect(fake.requests, isEmpty);
  });

  testWidgets('cobra un producto y lo muestra en el historial', (tester) async {
    await openDialog(tester);

    await tester.tap(find.text('Por productos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yape'));
    await tester.pumpAndSettle();
    await tester.tap(chargeButton());
    await tester.pumpAndSettle();

    expect(fake.requests.single.amount, 20);
    expect(fake.requests.single.method, PaymentMethod.yape);
    expect(find.text('HISTORIAL DE PAGOS'), findsOneWidget);
    expect(find.text('Cancelar atención'), findsNothing);
  });

  testWidgets('si el cierre falla ofrece cerrar la cuenta', (tester) async {
    fake.closeError = HttpError('Error interno', 500);
    await openDialog(tester);

    await tester.tap(chargeButton());
    await tester.pumpAndSettle();

    expect(find.textContaining('El pago se registró'), findsOneWidget);
    expect(find.text('Cerrar cuenta'), findsOneWidget);
    expect(changes, 0);
  });

  testWidgets('saldar la cuenta avisa a la vista', (tester) async {
    await openDialog(tester);
    await tester.tap(chargeButton());
    await tester.pumpAndSettle();

    expect(changes, 1);
    expect(chargeButton(), findsNothing);
    expect(find.text('Cerrar cuenta'), findsNothing);

    // Deja vencer el temporizador del aviso.
    await tester.pump(const Duration(seconds: 30));
  });
}
