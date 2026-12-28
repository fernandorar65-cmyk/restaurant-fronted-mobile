import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/permissions.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/router/landing.dart';
import 'package:restaurant_fronted_mobile/router/routes.dart';

AuthUser _user(List<Permission> permissions, {List<String> sites = const []}) => AuthUser(
      id: 'u',
      name: 'Ana',
      email: 'ana@example.com',
      roleId: null,
      roleName: null,
      permissions: permissions,
      restaurantIds: sites,
      employeeId: null,
      organizationId: 'org',
    );

void main() {
  test('al entrar a una sede, quien gestiona pedidos los ve primero', () {
    expect(siteLandingRoute(_user(permissionsList), 'sede'), Routes.siteOrders('sede'));
    expect(landingRouteFor(_user([Permissions.ordersManage], sites: ['sede'])), Routes.siteOrders('sede'));
  });

  test('sin permiso de pedidos, entra a la primera sección que puede ver', () {
    expect(siteLandingRoute(_user([Permissions.paymentsManage, Permissions.reportsView]), 'sede'), Routes.siteAccounts('sede'));
    expect(siteLandingRoute(_user([Permissions.sitesManage]), 'sede'), Routes.siteDashboard('sede'));
  });
}
