import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/site_activity_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';

const siteJson = {
  'id': 'sede',
  'slug': 'centro',
  'name': 'Sede Centro',
  'status': 'ACTIVE',
  'currencyCode': 'PEN',
  'timezone': 'America/Lima',
};

const staffUser = AuthUser(
  id: 'u',
  name: 'Ana',
  email: 'ana@example.com',
  roleId: null,
  roleName: null,
  permissions: ['orders.manage', 'kitchen.manage', 'payments.manage'],
  restaurantIds: [],
  employeeId: null,
  organizationId: 'org',
);

OrderedProduct siteProduct(
  String id, {
  String batch = 'b1',
  OrderedProductStatus status = OrderedProductStatus.sent,
  double price = 10,
  String requestedAt = '2026-01-01T12:00:00Z',
  String? createdBy,
}) =>
    OrderedProduct(
      id: id,
      attentionId: 'a',
      restaurantId: 'sede',
      productId: id,
      name: id,
      unitPrice: price,
      quantity: 1,
      subtotal: price,
      notes: '',
      status: status,
      requestedAt: requestedAt,
      batchId: batch,
      createdBy: createdBy,
    );

AttentionWithProducts siteAttention(
  String id, {
  String table = '1',
  AttentionStatus status = AttentionStatus.open,
  String openedAt = '2026-01-01T12:00:00Z',
  String? closedAt,
  String? guestName,
  List<OrderedProduct> products = const [],
}) =>
    AttentionWithProducts(
      id: id,
      restaurantId: 'sede',
      tableNumber: table,
      status: status,
      openedAt: openedAt,
      closedAt: closedAt,
      guestName: guestName,
      products: products,
    );

/// Abre [view] con las tiendas del portal y un usuario con permisos.
Future<void> pumpSiteView(WidgetTester tester, Widget view, {String query = ''}) async {
  tester.view.physicalSize = const Size(1400, 5000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/$query',
    routes: [GoRoute(path: '/', builder: (_, _) => Scaffold(body: view))],
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SessionStore()..user = staffUser),
        ChangeNotifierProvider(create: (_) => ToastStore()),
        ChangeNotifierProvider(create: (context) => SiteActivityStore(context.read(), context.read())),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}
