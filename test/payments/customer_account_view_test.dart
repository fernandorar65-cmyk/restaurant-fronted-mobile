import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/core/utils/money.dart';
import 'package:restaurant_fronted_mobile/modules/payments/views/customer_account_view.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import '../orders/cart_test_support.dart' show resetStorage;
import 'customer_account_test_support.dart';

void main() {
  late FakeCustomerAccount fake;

  setUpAll(() async {
    tz_data.initializeTimeZones();
    await initializeDateFormatting('es');
  });

  setUp(() async {
    await resetStorage();
    fake = FakeCustomerAccount();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => DinerStore()),
          ChangeNotifierProvider(create: (_) => ToastStore()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: CustomerAccountView(attentionId: 'atencion', api: fake.api)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra saldo, consumo y pagos', (tester) async {
    await open(tester);

    expect(find.text(formatMoney(30, 'PEN')), findsWidgets);
    expect(find.text(formatMoney(50, 'PEN')), findsOneWidget);
    expect(find.text('1× Flan'), findsOneWidget);
    expect(find.textContaining('no se cobra'), findsOneWidget);
    expect(find.text('08:00 · Yape'), findsNWidgets(2));
    expect(find.text('Fallido'), findsOneWidget);
  });

  testWidgets('pide la cuenta tras confirmar', (tester) async {
    await open(tester);
    await tester.tap(find.text('Solicitar la cuenta'));
    await tester.pumpAndSettle();
    expect(fake.billRequests, 0);

    await tester.tap(find.text('Sí, pedir la cuenta'));
    await tester.pumpAndSettle();

    expect(fake.billRequests, 1);
    expect(find.text('Cuenta solicitada: el personal vendrá a cobrarte.'), findsOneWidget);
    expect(find.text('Solicitar la cuenta'), findsNothing);
    await tester.pump(const Duration(seconds: 30));
  });
}
