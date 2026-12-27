import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/diners/views/diner_profile_view.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import 'diner_profile_test_support.dart';

void main() {
  late FakeDinerProfile fake;

  setUp(() async {
    await resetStorage();
    fake = FakeDinerProfile();
  });

  Future<void> open(WidgetTester tester, {Size size = const Size(1000, 6000)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => signedInDiner()),
          ChangeNotifierProvider(create: (_) => ToastStore()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: DinerProfileView(api: fake.api)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('edita y guarda el perfil', (tester) async {
    await open(tester);
    expect(find.text('Visitas'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Ana Ruiz'), 'Ana Paz ');
    await tester.tap(find.text('Halal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(fake.saved.single.dietaryPreferences, ['Vegano', 'Halal']);
    expect(find.widgetWithText(TextField, 'Ana Paz'), findsOneWidget);
    expect(find.text('Ana Paz'), findsNWidgets(2));
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('lo escrito no se pierde al desplazarse fuera de la vista', (tester) async {
    await open(tester, size: const Size(1000, 1200));
    await tester.enterText(find.widgetWithText(TextField, 'Ana Ruiz'), 'Ana Paz');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Cerrar sesión'), 300, scrollable: find.byType(Scrollable).first);
    await tester.scrollUntilVisible(find.text('Nombre'), -300, scrollable: find.byType(Scrollable).first);

    expect(find.widgetWithText(TextField, 'Ana Paz'), findsOneWidget);
  });

  testWidgets('si no carga permite reintentar', (tester) async {
    fake.loadError = Exception('x');
    await open(tester);
    expect(find.text('No pudimos cargar tu perfil.'), findsOneWidget);

    fake.loadError = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Datos personales'), findsOneWidget);
  });
}
