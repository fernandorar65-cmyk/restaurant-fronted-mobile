import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/mock/mock_api_client.dart';
import 'package:restaurant_fronted_mobile/modules/administration/views/inventory_view.dart';
import 'package:restaurant_fronted_mobile/modules/auth/api.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;

void main() {
  setUp(() async {
    apiClientFactory = () => MockApiClient(latency: Duration.zero);
    await resetStorage();
  });

  testWidgets('filtra por sede y ajusta el stock desde la hoja', (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = SessionStore()..setSession(await login(const LoginPayload(email: 'admin@restaurant.com', password: 'admin1234')));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: InventoryView())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Alertas (4)'), findsOneWidget);

    await tester.tap(find.text('Todas mis sedes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sazón del Puerto'));
    await tester.pumpAndSettle();
    expect(find.text('Alertas (2)'), findsOneWidget);
    expect(find.text('3 kg'), findsOneWidget);

    await tester.tap(find.text('Langostinos'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe una cantidad válida.'), findsOneWidget);

    await tester.tap(find.text('Reabastecer a 10 kg'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Guardar'), findsNothing);
    expect(find.text('Alertas (1)'), findsOneWidget);
  });
}
