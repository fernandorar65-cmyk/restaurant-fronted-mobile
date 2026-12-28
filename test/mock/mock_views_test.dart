import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/app.dart';
import 'package:restaurant_fronted_mobile/core/config/demo_access.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/layouts/portal_bottom_bar.dart';
import 'package:restaurant_fronted_mobile/mock/mock_api_client.dart';
import 'package:restaurant_fronted_mobile/modules/auth/api.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/modules/diners/api.dart';
import 'package:restaurant_fronted_mobile/modules/payments/checkout.dart';
import 'package:restaurant_fronted_mobile/router/app_router.dart';
import 'package:restaurant_fronted_mobile/router/routes.dart';
import 'package:restaurant_fronted_mobile/stores/cart_store.dart';
import 'package:restaurant_fronted_mobile/stores/checkout_store.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/site_activity_store.dart';
import 'package:restaurant_fronted_mobile/stores/theme_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import '../orders/cart_test_support.dart' show resetStorage;

const _slug = 'sazon-del-puerto';

/// Ruta → texto que solo aparece si la pantalla cargó con datos.
final Map<String, String> _ownerViews = {
  Routes.ownerHome: 'Sazón del Puerto',
  Routes.siteDashboard(_slug): '05',
  Routes.siteOrders(_slug): 'Mesa 02',
  Routes.siteAccounts(_slug): 'Mesa 04',
  Routes.siteMenu(_slug): 'Ceviche clásico',
  Routes.siteSupplies(_slug): 'Langostinos',
  Routes.siteMetrics(_slug): '',
  Routes.siteClosing(_slug): '',
  Routes.finance: 'Brasa Norteña',
  Routes.financeSite('sede-1'): 'Sazón del Puerto',
  Routes.staffProfile: 'Ana Torres',
  Routes.adminHome: '',
  Routes.adminRestaurants: 'Café Amancay',
  Routes.adminEmployees: 'Lucía Ramos',
  Routes.adminUsers: 'Rosa Huamán',
  Routes.adminRoles: 'Cajero',
  Routes.adminInventory: 'Langostinos',
  Routes.adminSettings: 'Grupo Sazón Demo',
};

final Map<String, String> _dinerViews = {
  Routes.home: 'Sazón del Puerto',
  Routes.menu(_slug): 'Ceviche clásico',
  Routes.cart: '',
  Routes.checkoutFulfillment: '',
  Routes.checkout: '',
  Routes.checkoutMethod('card'): '',
  Routes.checkoutMethod('yape'): '',
  Routes.orderStatus('att-1'): 'Ceviche clásico',
  Routes.orderAccount('att-1'): 'Ceviche clásico',
  Routes.dinerProfile: 'Camila Rojas',
  Routes.dinerVisits: 'Brasa Norteña',
};

void main() {
  setUpAll(() async {
    apiClientFactory = () => MockApiClient(latency: Duration.zero);
    tz_data.initializeTimeZones();
    await initializeDateFormatting('es');
    await _loadAppFont();
  });

  setUp(resetStorage);

  testWidgets('el propietario demo abre todas sus pantallas', (tester) async {
    final account = demoStaffAccounts.first;
    final session = SessionStore();
    session.setSession(await login(LoginPayload(email: account.email, password: account.password)));

    await _pumpApp(tester, session: session, diner: DinerStore());
    await _openAll(tester, _ownerViews);
    await _openAccountMenuFromHome(tester);

    // Funciones ocultas: ninguna entrada al pedido manual.
    await _open(tester, Routes.siteOrders(_slug), 'Mesa 02');
    expect(find.text('+ Pedido manual'), findsNothing);
    await _open(tester, Routes.siteOrderDetail(_slug, 'att-1'), 'Cancelar atención');
    expect(find.text('+ Agregar productos'), findsNothing);
    await tester.tap(find.text('Cerrar'));
    await _settle(tester);
    await _open(tester, Routes.siteDashboard(_slug), 'Ver detalle');
    expect(find.text('+ Pedido manual'), findsNothing);
    // Salir del portal hacia el lado del comensal tampoco falla.
    await _open(tester, Routes.home, 'Sazón del Puerto');
  });

  testWidgets('el comensal demo abre todas sus pantallas', (tester) async {
    final diner = DinerStore();
    await loginCustomer(diner, demoDinerAccount.email, demoDinerAccount.password);

    await _pumpApp(tester, session: SessionStore(), diner: diner);
    await _open(
      tester,
      Uri(
        path: Routes.tableEntry(demoTable.number),
        queryParameters: {'restaurant': demoTable.restaurantId, 'token': demoTable.qrToken},
      ).toString(),
      'Mesa ${demoTable.number}',
    );
    await tester.tap(find.textContaining('Sí, es mi mesa'));
    await _settle(tester);
    expect(diner.isReadyToOrder, isTrue);

    final context = rootNavigatorKey.currentContext!;
    context.read<CartStore>()
      ..ensureRestaurant(demoTable.restaurantId)
      ..addItem(productId: 'sede-1-ceviche-clasico', name: 'Ceviche clásico', price: 42, quantity: 2);
    context.read<CheckoutStore>()
      ..ensureRestaurant(demoTable.restaurantId)
      ..setMode(FulfillmentMode.dineIn);

    await _openAll(tester, _dinerViews);
  });

  testWidgets('el pedido pagado aparece en Mi pedido y le llega al restaurante', (tester) async {
    final account = demoStaffAccounts.first;
    final session = SessionStore();
    session.setSession(await login(LoginPayload(email: account.email, password: account.password)));
    final diner = DinerStore();

    await _pumpApp(tester, session: session, diner: diner);
    await _open(tester, Routes.menu(_slug), 'Ceviche clásico');

    final context = rootNavigatorKey.currentContext!;
    context.read<CartStore>().addItem(productId: 'sede-1-ceviche-clasico', name: 'Ceviche clásico', price: 42);
    context.read<CheckoutStore>()
      ..ensureRestaurant(demoTable.restaurantId)
      ..contact = CheckoutContact(name: 'Camila', phone: '999888777')
      ..delivery = DeliveryDetails(address: 'Av. Larco 123')
      ..setMode(FulfillmentMode.delivery);

    await _open(tester, Routes.checkoutMethod('yape'), 'Ya pagué');
    await tester.enterText(find.byType(TextField), '12345678');
    await tester.tap(find.text('Ya pagué'));
    await tester.pump(const Duration(milliseconds: 1500));
    await _settle(tester);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ver mi pedido'));
    await _settle(tester);
    expect(find.text('Tu pedido fue recibido'), findsOneWidget);
    expect(find.textContaining('Ceviche clásico'), findsOneWidget);

    await _open(tester, Routes.menu(_slug), 'Ceviche clásico');
    await tester.tap(find.text('Mi pedido'));
    await _settle(tester);
    expect(find.text('Tu pedido fue recibido'), findsOneWidget);

    await _open(tester, Routes.orderAccount(diner.attentionId!), 'Delivery');
    expect(find.text('Solicitar la cuenta'), findsNothing);
    await _open(tester, Routes.siteOrders(_slug), 'Delivery');
    await _open(tester, Routes.siteAccounts(_slug), 'Delivery');
    // Sale del portal para que deje de consultar la sede antes de cerrar la app.
    await _open(tester, Routes.home, 'Sazón del Puerto');
  });

  testWidgets('entrar a una sede muestra primero los pedidos', (tester) async {
    final account = demoStaffAccounts.first;
    final session = SessionStore();
    session.setSession(await login(LoginPayload(email: account.email, password: account.password)));
    String path() => GoRouter.of(rootNavigatorKey.currentContext!).routerDelegate.currentConfiguration.uri.path;

    await _pumpApp(tester, session: session, diner: DinerStore());
    await _open(tester, Routes.ownerHome, 'Mis sedes');
    await tester.tap(find.text('Entrar').first);
    await _settle(tester);
    expect(path(), Routes.siteOrders(_slug));

    await _open(tester, Routes.staffProfile, 'Ana Torres');
    await tester.tap(find.text('Sazón del Puerto').first);
    await _settle(tester);
    expect(path(), Routes.siteOrders(_slug));
    await _open(tester, Routes.home, 'Sazón del Puerto');
  });

  testWidgets('la barra inferior mueve entre las secciones de la sede', (tester) async {
    await _loginAndOpenOrders(tester, demoStaffAccounts.first);
    expect(find.byTooltip('Open navigation menu'), findsNothing);

    for (final (label, route) in [
      ('Mesas', Routes.siteDashboard(_slug)),
      ('Cuentas', Routes.siteAccounts(_slug)),
      ('Menú', Routes.siteMenu(_slug)),
      ('Pedidos', Routes.siteOrders(_slug)),
    ]) {
      await tester.tap(_inBar(label));
      await _settle(tester);
      expect(_currentPath(), route);
    }

    await tester.tap(_inBar('Más'));
    await _settle(tester);
    expect(find.text('Mis sedes'), findsOneWidget);
    await tester.tap(find.text('Insumos'));
    await _settle(tester);
    expect(_currentPath(), Routes.siteSupplies(_slug));
    expect(tester.takeException(), isNull);
    await _open(tester, Routes.home, 'Sazón del Puerto');
  });

  testWidgets('la barra inferior solo muestra lo que permite el rol', (tester) async {
    await _loginAndOpenOrders(tester, demoStaffAccounts[2]);
    expect(_inBar('Pedidos'), findsOneWidget);
    expect(_inBar('Menú'), findsOneWidget);
    expect(_inBar('Mesas'), findsNothing);
    expect(_inBar('Cuentas'), findsNothing);
    await _open(tester, Routes.home, 'Sazón del Puerto');
  });
}

Finder _inBar(String label) => find.descendant(of: find.byType(PortalBottomBar), matching: find.text(label));

String _currentPath() => GoRouter.of(rootNavigatorKey.currentContext!).routerDelegate.currentConfiguration.uri.path;

Future<void> _loginAndOpenOrders(WidgetTester tester, DemoAccount account) async {
  final session = SessionStore();
  session.setSession(await login(LoginPayload(email: account.email, password: account.password)));
  await _pumpApp(tester, session: session, diner: DinerStore());
  await _open(tester, Routes.siteOrders(_slug), 'Mesa 02');
}

/// El inicio no tiene menú lateral: el del avatar lleva a las secciones generales.
Future<void> _openAccountMenuFromHome(WidgetTester tester) async {
  await _open(tester, '/owner/home', 'Mis sedes');
  expect(find.text('2 bajos'), findsNWidgets(2));
  expect(find.text('Completo'), findsOneWidget);
  expect(find.textContaining('/10\nmesas'), findsOneWidget);
  expect(find.byTooltip('Open navigation menu'), findsNothing);

  await tester.tap(find.byTooltip('Mi cuenta'));
  await _settle(tester);
  expect(find.text('Administración'), findsOneWidget);
  await tester.tap(find.text('Finanzas'));
  await _settle(tester);
  expect(GoRouter.of(rootNavigatorKey.currentContext!).routerDelegate.currentConfiguration.uri.path, Routes.finance);
}

/// Con la fuente real, un desborde en el test también lo es en el teléfono.
Future<void> _loadAppFont() async {
  final loader = FontLoader('Poppins');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Poppins-$weight.ttf'));
  }
  await loader.load();
}

Future<void> _pumpApp(WidgetTester tester, {required SessionStore session, required DinerStore diner}) async {
  tester.view.physicalSize = const Size(1200, 7500);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final toast = ToastStore();

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeStore()),
      ChangeNotifierProvider.value(value: toast),
      ChangeNotifierProvider.value(value: session),
      ChangeNotifierProvider.value(value: diner),
      ChangeNotifierProvider(create: (_) => CartStore()),
      ChangeNotifierProvider(create: (_) => CheckoutStore()),
      ChangeNotifierProvider(create: (_) => SiteActivityStore(session, toast)),
    ],
    child: const RestaurantApp(),
  ));
  await _settle(tester);
}

Future<void> _openAll(WidgetTester tester, Map<String, String> views) async {
  for (final MapEntry(key: route, value: text) in views.entries) {
    await _open(tester, route, text);
  }
}

Future<void> _open(WidgetTester tester, String route, String text) async {
  final router = GoRouter.of(rootNavigatorKey.currentContext!)..go(route);
  await _settle(tester);

  expect(router.routerDelegate.currentConfiguration.uri.path, Uri.parse(route).path, reason: 'redirige: $route');
  expect(tester.takeException(), isNull, reason: route);
  if (text.isNotEmpty) expect(find.textContaining(text), findsWidgets, reason: route);
}

/// Hay animaciones y consultas periódicas: se avanza un tiempo fijo en vez de esperar a que todo pare.
Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
