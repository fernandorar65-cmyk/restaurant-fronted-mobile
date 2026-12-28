import '../../core/utils/json.dart';
import '../mock_api_exception.dart';
import '../mock_database.dart';
import '../mock_request.dart';
import 'mock_attention_routes.dart';

/// `/api/v1/...` sin sesión del personal: sedes, carta y pedidos del comensal.
Object? handlePublicRoute(MockDatabase database, MockRequest request, List<String> path) =>
    switch ((request.method, path)) {
      ('GET', ['restaurants']) => {
          'items': _publicSites(database).map(_siteDto).toList(),
          'meta': {'totalPages': 1},
        },
      ('GET', ['restaurants', 'slug', final slug]) => _findSite(database, 'slug', slug),
      ('GET', ['restaurants', final id]) => _findSite(database, 'id', id),
      ('GET', ['restaurants', final id, 'menu']) => _menu(database, id),
      ('POST', ['attentions']) => createAttention(database, request),
      ('GET', ['attentions', final id]) => attentionDetail(database, id),
      ('POST', ['attentions', final id, 'orders']) => addOrder(database, request, id),
      _ => throw request.notSupported,
    };

Iterable<JsonMap> _publicSites(MockDatabase database) =>
    database.table('restaurants').where((site) => site['status'] == 'ACTIVE');

JsonMap _findSite(MockDatabase database, String field, String value) => _siteDto(
      _publicSites(database).where((site) => site[field] == value).firstOrNull ??
          (throw MockApiException.notFound('la sede')),
    );

JsonMap _siteDto(JsonMap site) {
  final fulfillment = asMap(site['fulfillment']);
  JsonMap service(String mode, {Object? fee, Object? minimum}) =>
      {'fulfillmentMode': mode, 'deliveryFee': fee ?? 0, 'minimumOrderAmount': minimum ?? 0};

  return {
    ...site,
    'services': [
      if (fulfillment['dineIn'] == true) service('DINE_IN'),
      if (fulfillment['pickup'] == true) service('PICKUP'),
      if (fulfillment['delivery'] == true)
        service('DELIVERY', fee: fulfillment['deliveryFee'], minimum: fulfillment['minOrder']),
    ],
  };
}

JsonMap _menu(MockDatabase database, String restaurantId) {
  final menu = database
      .table('menus')
      .where((row) => row['restaurantId'] == restaurantId && row['status'] == 'active')
      .firstOrNull;
  if (menu == null) return {'menu': null, 'sections': <Object>[], 'products': <Object>[]};

  final sections = database.table('menuCategories').where((row) => row['menuId'] == menu['id']).toList()
    ..sort((a, b) => asInt(a['position']).compareTo(asInt(b['position'])));
  final sectionIds = sections.map((row) => row['id']).toSet();
  final products = database
      .table('menuProducts')
      .where((row) => row['isActive'] == true && sectionIds.contains(row['categoryId']))
      .toList()
    ..sort((a, b) => asInt(a['position']).compareTo(asInt(b['position'])));

  return {
    'menu': menu,
    'sections': sections,
    'products': [
      for (final product in products)
        {...product, 'menuSectionId': product['categoryId'], 'preparationMinutes': product['prepMinutes']},
    ],
  };
}
