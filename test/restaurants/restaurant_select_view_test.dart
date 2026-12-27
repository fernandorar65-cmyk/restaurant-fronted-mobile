import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/restaurant_select_controller.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/views/restaurant_select_view.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;

RestaurantSite _site(String id, String name) =>
    RestaurantSite.fromJson({'id': id, 'slug': 'sede-$id', 'name': name, 'city': 'Lima', 'categoryLabel': 'Cocina $id', 'status': 'active'});

void main() {
  late DinerStore diner;

  setUp(() async {
    await resetStorage();
    diner = DinerStore();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final controller = RestaurantSelectController(
      fetch: ({required refresh}) async => [_site('1', 'Mar Azul'), _site('2', 'Fogón')],
      findLocation: ({required askPermission}) async => null,
    );
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => Scaffold(body: RestaurantSelectView(controller: controller))),
      GoRoute(path: '/:slug/menu', builder: (_, state) => Text('Carta de ${state.pathParameters['slug']}')),
    ]);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: diner, child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('busca una sede, limpia la búsqueda y abre su carta', (tester) async {
    await open(tester);
    expect(find.text('2 sedes'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'fogon');
    await tester.pumpAndSettle();
    expect(find.text('1 sede'), findsOneWidget);
    expect(find.text('Mar Azul'), findsNothing);

    await tester.tap(find.byTooltip('Borrar búsqueda'));
    await tester.pumpAndSettle();
    expect(find.text('2 sedes'), findsOneWidget);

    await tester.tap(find.text('Mar Azul'));
    await tester.pumpAndSettle();
    expect(find.text('Carta de sede-1'), findsOneWidget);
    expect(diner.restaurantId, '1');
  });

  testWidgets('sin coordenadas el mapa lo explica y los recientes empiezan vacíos', (tester) async {
    await open(tester);

    await tester.tap(find.text('Ver mapa'));
    await tester.pumpAndSettle();
    expect(find.textContaining('todavía no tienen ubicación en el mapa'), findsOneWidget);
    expect(find.text('Mar Azul'), findsOneWidget);

    await tester.tap(find.text('Recientes'));
    await tester.pumpAndSettle();
    expect(find.text('Aquí verás las sedes que visites o cuya carta consultes.'), findsOneWidget);
    expect(find.text('Cocina 1'), findsNothing);
  });

  testWidgets('en la mesa ofrece continuar y muestra la visita reciente', (tester) async {
    diner.setTable(restaurantId: '1', restaurantSlug: 'sede-1', restaurantName: 'Mar Azul', currency: 'PEN', tableNumber: '5', entry: 'qr');
    diner.confirmTable();
    await open(tester);

    expect(find.text('Mar Azul · Mesa 5'), findsOneWidget);
    await tester.tap(find.text('Recientes'));
    await tester.pumpAndSettle();
    expect(find.text('Lima · ahora'), findsOneWidget);
  });
}
