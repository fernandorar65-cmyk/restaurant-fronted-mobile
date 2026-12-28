import '../../core/utils/json.dart';
import '../../core/utils/time.dart';
import '../../modules/orders/types.dart';
import '../mock_api_exception.dart';
import '../mock_database.dart';
import '../mock_request.dart';
import '../mock_tokens.dart';

/// `/api/v1/customer/...`: sesión, perfil y visitas del comensal.
Object? handleCustomerRoute(MockDatabase database, MockRequest request, List<String> path) {
  JsonMap customer() => MockAccount.customer.require(database, request.token);

  return switch ((request.method, path)) {
    ('POST', ['auth', 'login']) => _session(MockAccount.customer.login(database, request.body)),
    ('POST', ['auth', 'register']) => _session(_register(database, request.body)),
    ('POST', ['auth', 'refresh']) => MockAccount.customer.refresh(database, request.body['refreshToken']),
    ('POST', ['auth', 'logout']) => null,
    ('GET', ['me']) => _dto(customer()),
    ('PATCH', ['me']) => _dto(customer()..addAll(request.body)),
    ('PATCH', ['me', 'password']) => _changePassword(customer(), request.body),
    ('GET', ['me', 'attentions']) => _visits(database, customer()),
    _ => throw request.notSupported,
  };
}

JsonMap _dto(JsonMap customer) => {...customer}..remove('password');

JsonMap _session(JsonMap customer) => {
      ...MockAccount.customer.tokensFor(asId(customer['id'])),
      'user': _dto(customer),
    };

JsonMap _register(MockDatabase database, JsonMap body) {
  MockAccount.customer.assertEmailIsFree(database, body['email']);
  return database.insert('customers', {
    ...body,
    'phone': null,
    'birthDate': null,
    'dietaryPreferences': null,
    'allergies': null,
    'marketingOptIn': false,
    'createdAt': nowIso(),
  });
}

Object? _changePassword(JsonMap customer, JsonMap body) {
  if (customer['password'] != body['currentPassword']) {
    throw const MockApiException(400, 'INVALID_CURRENT_PASSWORD', 'La contraseña actual no es correcta.');
  }
  customer['password'] = body['newPassword'];
  return null;
}

JsonMap _visits(MockDatabase database, JsonMap customer) {
  final attentions = database.table('attentions').where((row) => row['customerId'] == customer['id']).toList()
    ..sort((a, b) => asString(b['openedAt']).compareTo(asString(a['openedAt'])));

  return {
    'items': [for (final attention in attentions) _visit(database, attention)],
    'meta': {'totalPages': 1},
  };
}

JsonMap _visit(MockDatabase database, JsonMap attention) {
  const discarded = [OrderedProductStatus.rejected, OrderedProductStatus.cancelled];
  final products = database.table('orderedProducts').where((row) =>
      row['attentionId'] == attention['id'] &&
      !discarded.contains(asEnumOrNull(OrderedProductStatus.values, row['status'])));

  return {
    'attention': {
      ...attention,
      'status': asEnumOrNull(AttentionStatus.values, attention['status'])?.apiValue,
    },
    'restaurant': database.findById('restaurants', asString(attention['restaurantId'])),
    'total': products.fold<double>(0, (sum, row) => sum + asDouble(row['subtotal'])),
  };
}
