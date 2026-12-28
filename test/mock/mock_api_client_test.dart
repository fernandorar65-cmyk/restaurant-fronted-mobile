import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/config/demo_access.dart';
import 'package:restaurant_fronted_mobile/core/http/auth_tokens.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/mock/mock_api_client.dart';
import 'package:restaurant_fronted_mobile/modules/administration/api.dart';
import 'package:restaurant_fronted_mobile/modules/auth/api.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/modules/diners/api.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/api.dart';
import 'package:restaurant_fronted_mobile/modules/finance/api.dart';
import 'package:restaurant_fronted_mobile/modules/inventory/api.dart';
import 'package:restaurant_fronted_mobile/modules/menus/api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/customer_api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/pending_order.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/reports/api.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/api.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;

Future<AuthSession> _loginAs(DemoAccount account) => login(LoginPayload(email: account.email, password: account.password));

void main() {
  setUpAll(() => apiClientFactory = () => MockApiClient(latency: Duration.zero));

  setUp(() async {
    AuthTokens.accessToken = null;
    AuthTokens.refreshToken = null;
    await resetStorage();
  });

  test('cada cuenta demo del personal inicia sesión con permisos', () async {
    for (final account in demoStaffAccounts) {
      final session = await _loginAs(account);
      expect(session.user.permissions, isNotEmpty, reason: account.role);
      expect(session.user.organizationId, isNotNull, reason: account.role);
    }
  });

  test('la sesión del propietario se puede releer', () async {
    final session = await _loginAs(demoStaffAccounts.first);
    AuthTokens.accessToken = session.accessToken;

    final user = await refreshAuthUser(session.user.id);
    expect(user?.permissions, session.user.permissions);
    expect((await fetchStaffProfile(session.user.id)).restaurants, isNotEmpty);
  });

  test('rechaza una contraseña incorrecta', () {
    final account = demoStaffAccounts.first;
    expect(
      login(LoginPayload(email: account.email, password: 'incorrecta')),
      throwsA(isA<HttpError>().having((error) => error.status, 'status', 401)),
    );
  });

  test('todas las secciones del portal tienen datos que la app acepta', () async {
    final siteId = demoTable.restaurantId;

    expect(await fetchRestaurants(organizationId: 'org-1'), hasLength(4));
    expect((await fetchSiteOperation(siteId))?.tables, hasLength(10));
    expect(await fetchMenus(siteId), hasLength(2));
    expect(await fetchMenuCategories(siteId), isNotEmpty);
    expect(await fetchMenuProducts(siteId), hasLength(14));
    expect(await searchMenuSuggestions(siteId, 'aji'), isNotEmpty);
    expect(await fetchSupplies(siteId), hasLength(12));
    expect(await fetchMovements(siteId), hasLength(36));
    expect(await fetchExpenses(siteId, '2000-01-01', '2999-12-31'), isNotEmpty);
    expect(await fetchExpenseCategories(), hasLength(8));
    expect(await fetchDailyFinancials('2000-01-01', '2999-12-31'), hasLength(3 * 731));
    expect(await fetchDailyClosings(siteId), hasLength(5));
    expect(await fetchEmployees(), hasLength(7));
    expect(await fetchRoles(), hasLength(4));
    expect(await fetchUsers(), hasLength(4));

    final active = (await fetchAttentionsWithProductsBySite(siteId)).where(isAttentionActive).toList();
    expect(active.map((attention) => attention.tableNumber).toSet(), {'02', '04', '05', '07'});
    expect(active.every((attention) => attention.products.isNotEmpty), isTrue);
  });

  test('el comensal demo tiene perfil y visitas', () async {
    final diner = DinerStore();
    await loginCustomer(diner, demoDinerAccount.email, demoDinerAccount.password);

    expect((await fetchCustomerProfile(diner)).allergens, ['Frutos secos']);
    expect(await fetchCustomerVisits(diner), isNotEmpty);
  });

  test('lo que pide el comensal le aparece al restaurante, sin duplicarse al reintentar', () async {
    final diner = DinerStore()
      ..setTable(
        restaurantId: demoTable.restaurantId,
        restaurantSlug: 'sazon-del-puerto',
        restaurantName: 'Sazón del Puerto',
        currency: 'PEN',
        tableNumber: demoTable.number,
        entry: 'qr',
      )
      ..setQrToken(demoTable.qrToken);
    final product = (await fetchPublicMenu(demoTable.restaurantId)).products.first;
    final order = PendingOrder(
      requestId: createRequestId(),
      qrToken: demoTable.qrToken,
      lines: [OrderLine(productId: product.id, quantity: 2, customerNote: 'Sin ají')],
    );

    final detail = await submitDinerOrder(diner, order);
    await submitDinerOrder(diner, order);
    expect(detail.products.single.quantity, 2);

    final received = (await fetchOrderedProductsByAttention(detail.attention.id)).single;
    expect(received.notes, 'Sin ají');

    await updateOrderedProductStatus(received, OrderedProductStatus.preparing, 'Cocina');
    final updated = await fetchCustomerAttention(diner, detail.attention.id);
    expect(updated?.products.single.status, OrderedProductStatus.preparing);
  });
}
