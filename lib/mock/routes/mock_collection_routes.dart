import '../../core/utils/json.dart';
import '../../core/utils/string.dart';
import '../data/mock_organization.dart';
import '../mock_database.dart';
import '../mock_request.dart';

/// Rutas que todavía no migran a `/api/v1`: leer, crear, editar y borrar por colección.
Object? handleCollectionRoute(MockDatabase database, MockRequest request) => switch ((request.method, request.path)) {
      ('GET', [final name]) => database.query(name, request.query),
      ('GET', [final name, final id]) => database.require(name, id),
      ('POST', ['restaurants']) => _createRestaurant(database, request.body),
      ('POST', [final name]) => database.insert(name, request.body),
      ('PATCH', [final name, final id]) => database.update(name, id, request.body),
      ('PUT', [final name, final id]) => database.replace(name, id, request.body),
      ('DELETE', [final name, final id]) => _delete(database, name, id),
      _ => throw request.notSupported,
    };

Object? _delete(MockDatabase database, String name, String id) {
  database.delete(name, id);
  return null;
}

/// Una sede nueva nace activa y con su plano de mesas vacío, para poder configurarla.
JsonMap _createRestaurant(MockDatabase database, JsonMap body) {
  final floors = asInt(body['floorsCount'], 1);
  final site = database.insert('restaurants', {
    ...body,
    'slug': slugify(asString(body['name'])),
    'status': 'ACTIVE',
    'fulfillment': {'dineIn': true, 'pickup': false, 'delivery': false},
  });

  database.insert('siteOperations', emptySiteOperation(asId(site['id']), floors: floors));
  return site;
}
