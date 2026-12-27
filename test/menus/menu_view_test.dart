import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/menus/views/menu_view.dart';
import 'package:restaurant_fronted_mobile/modules/menus/widgets/menu_category_tabs.dart';
import 'package:restaurant_fronted_mobile/stores/cart_store.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';

Map<String, Object?> _product(String section, int index) => {
      'id': '$section-$index',
      'menuSectionId': section,
      'name': '$section $index',
      'description': '',
      'price': 10,
      'isAvailable': true,
    };

void main() {
  late GoRouter router;

  setUp(() async {
    await resetStorage();
    respond = (request) => switch (request.url.pathSegments) {
          [..., 'slug', final slug] when slug != 'nada' => {
              'id': slug,
              'slug': slug,
              'name': 'Sede $slug',
              'address': 'Calle $slug',
              'currencyCode': 'PEN',
            },
          [..., 'menu'] => {
              'menu': {'id': 'm'},
              'sections': [
                for (final id in ['Entradas', 'Fondos', 'Postres']) {'id': id, 'name': id, 'description': ''},
              ],
              'products': [
                for (final id in ['Entradas', 'Fondos', 'Postres'])
                  for (var index = 1; index <= 8; index++) _product(id, index),
              ],
            },
          _ => null,
        };
  });

  Future<void> open(WidgetTester tester, String slug) => withFakeBackend(() async {
        tester.view.physicalSize = const Size(1000, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);

        router = GoRouter(initialLocation: '/$slug/menu', routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('Inicio')),
          GoRoute(
            path: '/:slug/menu',
            // La misma vista recibe la nueva sede, como al cambiar de carta.
            pageBuilder: (_, state) => NoTransitionPage(
              key: const ValueKey('carta'),
              child: Scaffold(body: MenuView(restaurantSlug: state.pathParameters['slug']!)),
            ),
          ),
        ]);
        await tester.pumpWidget(MultiProvider(
          providers: [ChangeNotifierProvider(create: (_) => DinerStore()), ChangeNotifierProvider(create: (_) => CartStore())],
          child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
        ));
        await tester.pumpAndSettle();
      });

  bool isSelected(WidgetTester tester, String tab) {
    final semantics = find.ancestor(of: find.text(tab).first, matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.selected != null));
    return tester.widget<Semantics>(semantics.first).properties.selected!;
  }

  testWidgets('la pestaña lleva a su categoría y sigue al scroll', (tester) async {
    await open(tester, 'a');
    expect(isSelected(tester, 'Todos'), isTrue);

    await tester.tap(find.text('Fondos').first);
    await tester.pumpAndSettle();
    expect(isSelected(tester, 'Fondos'), isTrue);
    final heading = find.text('Fondos').last;
    expect(tester.getTopLeft(heading).dy, closeTo(MenuCategoryTabsDelegate.height, 1));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 5000));
    await tester.pumpAndSettle();
    expect(isSelected(tester, 'Todos'), isTrue);
  });

  testWidgets('la búsqueda sin resultados lo indica', (tester) async {
    await open(tester, 'a');
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('No encontramos productos con esa búsqueda.'), findsOneWidget);
  });

  testWidgets('al cambiar de sede carga la otra carta', (tester) async {
    await open(tester, 'a');
    expect(find.text('Calle a'), findsOneWidget);

    router.go('/b/menu');
    await tester.pumpAndSettle();
    expect(find.text('Calle b'), findsOneWidget);
  });

  testWidgets('una sede inexistente ofrece ver otras', (tester) async {
    await open(tester, 'nada');
    expect(find.text('No encontramos esta sede'), findsOneWidget);

    await tester.tap(find.text('Ver otras sedes'));
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
  });
}
