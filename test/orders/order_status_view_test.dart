import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/orders/views/order_status_view.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';

import '../support/fake_backend.dart';
import 'cart_test_support.dart' show CartFixture, resetStorage;

Map<String, Object?> _detail({String status = 'OPEN', String itemStatus = 'SUBMITTED'}) => {
      'id': 'atencion',
      'restaurantId': 'sede',
      'status': status,
      'attentionNumber': 'A-12',
      'openedAt': '2026-01-01T12:00:00Z',
      'orders': [
        {
          'id': 'orden',
          'submittedAt': '2026-01-01T12:00:00Z',
          'items': [
            {'id': 'i1', 'productId': 'lomo', 'productName': 'Lomo', 'quantity': 2, 'unitPrice': 10, 'status': itemStatus},
          ],
        },
      ],
    };

void main() {
  late CartFixture fixture;
  late Map<String, Object?>? payload;

  setUp(() async {
    await resetStorage();
    fixture = CartFixture()..seatAtTable();
    respond = (request) => request.url.path.endsWith('/attentions/atencion') ? payload : null;
  });

  Future<ToastStore> open(WidgetTester tester) async {
    final toast = ToastStore();
    await withFakeBackend(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<DinerStore>.value(value: fixture.diner),
            ChangeNotifierProvider<ToastStore>.value(value: toast),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: OrderStatusView(attentionId: 'atencion')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    });
    return toast;
  }

  testWidgets('muestra el avance y avisa cuando el plato está listo', (tester) async {
    payload = _detail();
    final toast = await open(tester);

    expect(find.text('Orden A-12'), findsOneWidget);
    expect(find.text('Tu pedido fue recibido'), findsOneWidget);
    expect(find.text('2×  Lomo'), findsOneWidget);
    expect(find.text('Pedir algo más'), findsOneWidget);

    payload = _detail(itemStatus: 'READY');
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Tu pedido está listo'), findsOneWidget);
    expect(toast.toasts.map((item) => item.title), ['¡Lomo está listo!']);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('con la cuenta cerrada se despide y no deja pedir más', (tester) async {
    payload = _detail(status: 'CLOSED', itemStatus: 'SERVED');
    await open(tester);

    expect(find.text('¡Gracias por tu visita!'), findsOneWidget);
    expect(find.text('Terminar'), findsOneWidget);
    expect(find.text('Pedir algo más'), findsNothing);
  });

  testWidgets('avisa si el pedido no existe', (tester) async {
    payload = null;
    await open(tester);
    expect(find.text('No encontramos este pedido'), findsOneWidget);
  });
}
