import '../../core/permissions.dart';
import '../../core/utils/json.dart';
import '../../core/utils/time.dart';
import '../data/mock_organization.dart';
import '../mock_api_exception.dart';
import '../mock_database.dart';
import '../mock_request.dart';
import '../mock_tokens.dart';

/// Permiso de la app → código del backend (la app hace la conversión inversa al iniciar sesión).
const Map<Permission, String> _backendCodes = {
  Permissions.orgManage: 'organizations.manage',
  Permissions.sitesManage: 'restaurants.manage',
  Permissions.usersManage: 'staff.manage',
  Permissions.staffManage: 'staff.manage',
  Permissions.ordersManage: 'attentions.manage',
  Permissions.kitchenManage: 'kitchen.manage',
  Permissions.menuManage: 'catalog.manage',
  Permissions.paymentsManage: 'payments.manage',
  Permissions.inventoryManage: 'inventory.manage',
  Permissions.reportsView: 'finance.read',
};

/// `/api/v1/owner/...`: sesión y perfil del personal.
Object? handleOwnerRoute(MockDatabase database, MockRequest request, List<String> path) =>
    switch ((request.method, path)) {
      ('POST', ['auth', 'login']) => _login(database, request.body),
      ('POST', ['auth', 'register']) => _register(database, request.body),
      ('POST', ['auth', 'refresh']) => MockAccount.staff.refresh(database, request.body['refreshToken']),
      ('POST', ['auth', 'logout']) => null,
      ('GET', ['me', 'profile']) => _profile(database, MockAccount.staff.require(database, request.token)),
      _ => throw request.notSupported,
    };

JsonMap _login(MockDatabase database, JsonMap credentials) {
  final user = MockAccount.staff.login(database, credentials);
  return {...MockAccount.staff.tokensFor(asId(user['id'])), ..._profile(database, user)};
}

JsonMap _profile(MockDatabase database, JsonMap user) {
  if (user['isActive'] != true || user['isBlocked'] == true) {
    throw const MockApiException(403, 'ACCOUNT_DISABLED', 'Tu cuenta está desactivada. Habla con el administrador.');
  }

  final role = database.findById('roles', asString(user['roleId']));
  final restaurantIds = asStringList(user['restaurantIds']);

  return {
    'user': _userDto(user),
    'isPlatformAdmin': false,
    'access': [
      {
        'organizationId': user['organizationId'],
        'role': role == null ? null : {'id': role['id'], 'name': role['name']},
        'allRestaurants': restaurantIds.isEmpty,
        'restaurantIds': restaurantIds,
        'permissions': {for (final permission in asStringList(role?['permissions'])) ?_backendCodes[permission]}.toList(),
      },
    ],
    'employments': [
      if (user['employeeId'] != null) {'employeeId': user['employeeId'], 'organizationId': user['organizationId']},
    ],
  };
}

JsonMap _userDto(JsonMap user) {
  final [firstName, ...lastNames] = asString(user['name']).split(' ');
  return {'id': user['id'], 'email': user['email'], 'firstName': firstName, 'lastName': lastNames.join(' ')};
}

JsonMap _register(MockDatabase database, JsonMap body) {
  MockAccount.staff.assertEmailIsFree(database, body['email']);

  final organization = database.insert('organizations', {
    'name': asMap(body['organization'])['name'],
    'code': 'ORG-${database.table('organizations').length + 1}',
  });
  final user = database.insert('users', {
    'organizationId': organization['id'],
    'name': [asString(body['firstName']), asString(body['lastName'])].where((part) => part.isNotEmpty).join(' '),
    'email': body['email'],
    'password': body['password'],
    'phone': null,
    'jobTitle': null,
    'isActive': true,
    'isBlocked': false,
    'roleId': ownerRoleId,
    'restaurantIds': <String>[],
    'employeeId': null,
    'createdAt': nowIso(),
  });

  return {
    ...MockAccount.staff.tokensFor(asId(user['id'])),
    'user': _userDto(user),
    'organization': organization,
    'roleId': ownerRoleId,
  };
}
