import '../../core/http/http_client.dart';
import '../../core/utils/json.dart';
import 'site_labels.dart';
import 'types.dart';

bool _isId(Object? value) => value is String || value is num;

bool _isOrganization(Object? value) {
  if (value is! Map) {
    return false;
  }

  return _isId(value['id']) && value['name'] is String && value['code'] is String;
}

RestaurantSite _toRestaurantSite(JsonMap data) {
  final status = asString(data['status']).toLowerCase();
  return RestaurantSite.fromJson({
    ...data,
    'status': status,
    'statusLabel': restaurantStatusLabel[asEnumOrNull(RestaurantOperationalStatus.values, status)] ?? status,
    'currency': data['currencyCode'] ?? data['currency'],
    'lat': data['latitude'] ?? data['lat'],
    'lng': data['longitude'] ?? data['lng'],
  });
}

bool isRestaurantOpen(RestaurantSite site) => site.status == RestaurantOperationalStatus.active;

Future<List<T>> _fetchDirectory<T>(String path, T Function(JsonMap) convert, {Map<String, String> query = const {}}) async {
  final records = <T>[];
  var page = 1;
  int totalPages;
  do {
    final uri = Uri(path: path, queryParameters: {...query, 'page': '$page', 'limit': '100'});
    final payload = await http(uri.toString());
    final data = asMap(payload);
    records.addAll(asMapList(payload is List ? payload : data['items']).map(convert));
    totalPages = asInt(asMap(data['meta'])['totalPages']);
    page++;
  } while (page <= totalPages);
  return records;
}

Future<List<Organization>> fetchOrganizations() => _fetchDirectory('/organizations', Organization.fromJson);

Future<List<RestaurantSite>> fetchRestaurants({String? organizationId}) => _fetchDirectory(
      '/restaurants',
      _toRestaurantSite,
      query: {'organizationId': ?organizationId},
    );

RestaurantSite _storefrontSite(JsonMap data) {
  final services = {
    for (final service in asMapList(data['services'])) service['fulfillmentMode']: service,
  };
  final delivery = services['DELIVERY'];

  return RestaurantSite.fromJson({
    ...data,
    'status': 'active',
    'currency': data['currencyCode'],
    'lat': data['latitude'],
    'lng': data['longitude'],
    'fulfillment': {
      'dineIn': services.containsKey('DINE_IN'),
      'pickup': services.containsKey('PICKUP'),
      'delivery': delivery != null,
      'deliveryFee': delivery?['deliveryFee'],
      'minOrder': delivery?['minimumOrderAmount'],
    },
  });
}

List<RestaurantSite>? _publicRestaurants;
Future<List<RestaurantSite>>? _publicRestaurantsInflight;

/// Sedes públicas ya cargadas en esta sesión. null = todavía no hay datos.
List<RestaurantSite>? get cachedPublicRestaurants => _publicRestaurants;

Future<List<RestaurantSite>> _loadPublicRestaurants() async {
  final sites = <RestaurantSite>[];
  var page = 1;
  int totalPages;
  do {
    final data = asMap(await http('/api/v1/restaurants?page=$page&limit=100', authenticated: false));
    sites.addAll(asMapList(data['items']).map(_storefrontSite));
    totalPages = asInt(asMap(data['meta'])['totalPages']);
    page++;
  } while (page <= totalPages);
  _publicRestaurants = sites;
  return sites;
}

/// Carta de sedes del inicio. Reutiliza la carga en curso o el resultado ya obtenido.
Future<List<RestaurantSite>> fetchPublicRestaurants({bool refresh = false}) {
  if (!refresh && _publicRestaurants != null) {
    return Future.value(_publicRestaurants);
  }

  if (!refresh && _publicRestaurantsInflight != null) {
    return _publicRestaurantsInflight!;
  }

  final future = _loadPublicRestaurants();
  _publicRestaurantsInflight = future;
  return future.whenComplete(() {
    if (identical(_publicRestaurantsInflight, future)) {
      _publicRestaurantsInflight = null;
    }
  });
}

Future<RestaurantSite?> fetchRestaurantBySlug(String slug) =>
    _fetchPublicRestaurant('/api/v1/restaurants/slug/${Uri.encodeComponent(slug)}');

Future<RestaurantSite?> fetchPublicRestaurantById(String id) =>
    _fetchPublicRestaurant('/api/v1/restaurants/${Uri.encodeComponent(id)}');

Future<RestaurantSite?> _fetchPublicRestaurant(String path) async {
  try {
    final data = await http(path, authenticated: false);
    return _storefrontSite(asMap(data));
  } on HttpError catch (error) {
    if (error.status == 404) return null;
    rethrow;
  }
}

Future<RestaurantSite?> fetchRestaurantById(String id) async {
  try {
    final payload = await http('/restaurants/$id');
    return payload is Map ? _toRestaurantSite(asMap(payload)) : null;
  } on HttpError catch (error) {
    if (error.status == 404) {
      return null;
    }

    rethrow;
  }
}

class RestaurantDraft {
  const RestaurantDraft({
    required this.name,
    required this.address,
    required this.currency,
    required this.timezone,
    required this.status,
    this.latitude,
    this.longitude,
    this.floorsCount,
  });

  final String name;
  final String address;
  final String currency;
  final String timezone;
  final RestaurantOperationalStatus status;
  final double? latitude;
  final double? longitude;
  final int? floorsCount;

  JsonMap toJson() => {
        'name': name,
        'address': address.isEmpty ? null : address,
        'currencyCode': currency,
        'timezone': timezone,
        if (latitude != null && longitude != null) ...{
          'latitude': latitude,
          'longitude': longitude,
        },
      };
}

RestaurantSite _savedRestaurant(Object? value) {
  final data = asMap(value);
  if (asId(data['id']).isEmpty) throw HttpError('La API devolvió una sede sin identificador.', 500);
  return _toRestaurantSite(data);
}

Future<RestaurantSite> createRestaurant(RestaurantDraft draft, {required String organizationId}) async {
  if (organizationId.isEmpty) throw HttpError('Selecciona una organización para crear la sede.', 400);
  final body = draft.toJson();
  if (draft.address.isEmpty) body.remove('address');
  return _savedRestaurant(await http('/restaurants', method: 'POST', body: {
    ...body,
    'organizationId': organizationId,
    if (draft.floorsCount != null) 'floorsCount': draft.floorsCount,
  }));
}

Future<RestaurantSite> updateRestaurant(String id, RestaurantDraft draft) async =>
    _savedRestaurant(await http('/restaurants/$id', method: 'PATCH', body: {
      ...draft.toJson(),
      'status': draft.status.value.toUpperCase(),
    }));

class OrganizationDraft {
  const OrganizationDraft({required this.name, required this.code});

  final String name;
  final String code;

  factory OrganizationDraft.fromJson(JsonMap json) =>
      OrganizationDraft(name: asString(json['name']), code: asString(json['code']));

  JsonMap toJson() => {'name': name, 'code': code};
}

Future<Organization> updateOrganization(String id, OrganizationDraft draft) async {
  final payload = await http('/organizations/$id', method: 'PATCH', body: draft.toJson());

  if (!_isOrganization(payload)) {
    throw HttpError('No se pudo actualizar la organización.', 500);
  }

  return Organization.fromJson(asMap(payload));
}

bool _isLiveTable(Object? value) {
  if (value is! Map) {
    return false;
  }

  return value['number'] is String &&
      value['seats'] is num &&
      value['occupiedSeats'] is num &&
      asEnumOrNull(TableFloorStatus.values, value['floorStatus']) != null &&
      value['guests'] is num &&
      value['tagLabel'] is String &&
      tableTagTones.contains(value['tagTone']) &&
      value['location'] is String &&
      value['staff'] is String &&
      value['statusLabel'] is String &&
      value['courseLabel'] is String &&
      value['dish'] is String &&
      value['note'] is String &&
      value['qrToken'] is String &&
      value['qrActive'] is bool;
}

bool _isSiteStaffMember(Object? value) {
  if (value is! Map) {
    return false;
  }

  return _isId(value['id']) &&
      value['name'] is String &&
      value['role'] is String &&
      staffAreas.contains(value['area']) &&
      staffShiftStatuses.contains(value['status']);
}

bool _isSiteOperation(Object? value) {
  if (value is! Map ||
      value['kpis'] is! Map ||
      value['quality'] is! Map ||
      value['cellar'] is! Map ||
      value['brigade'] is! Map) {
    return false;
  }

  final tables = value['tables'];
  final staff = value['staff'];

  return _isId(value['id']) &&
      _isId(value['restaurantId']) &&
      value['shiftLabel'] is String &&
      tables is List &&
      tables.every(_isLiveTable) &&
      staff is List &&
      staff.every(_isSiteStaffMember) &&
      value['stations'] is List &&
      value['alerts'] is List;
}

/// Normaliza pisos y mesas (ver `SiteOperation.fromJson`).
SiteOperation _toSiteOperation(Object? value) => SiteOperation.fromJson(asMap(value));

Future<List<SiteOperation>> fetchSiteOperations() async {
  final payload = await http('/siteOperations');
  return payload is List ? payload.where(_isSiteOperation).map(_toSiteOperation).toList() : const [];
}

Future<SiteOperation?> fetchSiteOperation(String restaurantId) async =>
    (await fetchSiteOperations()).where((operation) => operation.restaurantId == restaurantId).firstOrNull;

/// Guarda pisos y mesas juntos (al eliminar un piso, sus mesas pasan a otro).
Future<SiteOperation> updateSiteOperationFloors(String operationId, List<SiteFloor> floors, List<LiveTable> tables) async {
  final payload = await http('/siteOperations/$operationId', method: 'PATCH', body: {
    'floors': floors.map((floor) => floor.toJson()).toList(),
    'tables': tables.map((table) => table.toJson()).toList(),
  });

  if (!_isSiteOperation(payload)) {
    throw HttpError('No se pudieron guardar los pisos.', 500);
  }

  return _toSiteOperation(payload);
}

Future<SiteOperation> updateSiteOperationTables(String operationId, List<LiveTable> tables) async {
  final payload = await http('/siteOperations/$operationId', method: 'PATCH', body: {
    'tables': tables.map((table) => table.toJson()).toList(),
  });

  if (!_isSiteOperation(payload)) {
    throw HttpError('No se pudo actualizar el plano de sala.', 500);
  }

  return _toSiteOperation(payload);
}
