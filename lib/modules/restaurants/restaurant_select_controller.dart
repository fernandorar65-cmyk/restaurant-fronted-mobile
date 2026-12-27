import 'package:flutter/foundation.dart';

import '../../core/utils/string.dart';
import '../../stores/diner_store.dart' show RecentRestaurant;
import 'api.dart' as restaurants_api;
import 'device_location.dart';
import 'site_presentation.dart';
import 'types.dart';
import 'widgets/restaurant_map.dart' show MapPoint;

enum SiteListMode { nearby, map, recents }

/// Sede encontrada y su distancia en km, si se conoce la ubicación del comensal.
typedef SiteResult = ({RestaurantSite site, double? distance});

typedef RecentVisit = ({RestaurantSite site, String visitedAt});

Future<List<RestaurantSite>> _fetchSites({required bool refresh}) => restaurants_api.fetchPublicRestaurants(refresh: refresh);

/// Buscador de sedes del comensal: carga, filtros, ubicación y sede elegida en el mapa.
class RestaurantSelectController extends ChangeNotifier {
  /// [cachedSites]: sedes ya cargadas en esta sesión; null = todavía no hay datos.
  RestaurantSelectController({
    List<RestaurantSite>? cachedSites,
    this._fetch = _fetchSites,
    this._findLocation = findDeviceLocation,
  })  : _sites = cachedSites ?? const [],
        _hasCache = cachedSites != null,
        _isLoading = cachedSites == null;

  RestaurantSelectController.fromCache() : this(cachedSites: restaurants_api.cachedPublicRestaurants);

  final Future<List<RestaurantSite>> Function({required bool refresh}) _fetch;
  final Future<MapPoint?> Function({required bool askPermission}) _findLocation;
  final bool _hasCache;

  List<RestaurantSite> _sites;
  bool _isLoading;
  bool _hasLoadError = false;
  String _query = '';
  String? _category;
  String? _selectedId;
  SiteListMode _mode = SiteListMode.nearby;
  MapPoint? _userLocation;
  String? _locationError;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  bool get hasLoadError => _hasLoadError;

  SiteListMode get mode => _mode;

  /// Tipo de restaurante elegido; null = todos.
  String? get category => _category;

  String? get selectedId => _selectedId;

  MapPoint? get userLocation => _userLocation;

  String? get locationError => _locationError;

  /// Las sedes inactivas o suspendidas no se muestran al comensal.
  List<RestaurantSite> get openSites => _sites.where(restaurants_api.isRestaurantOpen).toList();

  List<String> get categories => {for (final site in openSites) site.categoryLabel}.toList();

  /// Resultado de la búsqueda: filtra por texto y tipo; ordena por cercanía si hay ubicación.
  List<SiteResult> get results {
    final matches = openSites.where((site) =>
        (_category == null || site.categoryLabel == _category) &&
        _matches([site.name, site.city, site.cuisine, site.address, site.categoryLabel]));

    return [for (final site in matches) (site: site, distance: _distanceTo(site))]..sort((a, b) {
        if (a.distance != null && b.distance != null) return a.distance!.compareTo(b.distance!);
        return normalizeSearch(a.site.name).compareTo(normalizeSearch(b.site.name));
      });
  }

  /// Sede destacada bajo el mapa: la elegida o, si no, la primera que tenga ubicación.
  SiteResult? get highlighted {
    final items = results;
    return items.where((item) => item.site.id == _selectedId).firstOrNull ??
        items.where((item) => hasCoordinates(item.site)).firstOrNull ??
        items.firstOrNull;
  }

  /// Visitas recientes a sedes que siguen disponibles.
  List<RecentVisit> recentVisits(List<RecentRestaurant> recents) {
    final open = openSites;
    return [
      for (final recent in recents)
        for (final site in open.where((item) => item.id == recent.id)) (site: site, visitedAt: recent.visitedAt),
    ];
  }

  List<RecentVisit> searchVisits(List<RecentVisit> visits) =>
      visits.where((visit) => _matches([visit.site.name, visit.site.city, visit.site.cuisine, visit.site.address])).toList();

  bool _matches(List<String> fields) => _query.isEmpty || fields.any((field) => normalizeSearch(field).contains(_query));

  double? _distanceTo(RestaurantSite site) {
    final user = _userLocation;
    if (user == null || site.lat == null || site.lng == null) return null;
    return distanceKm(user, (lat: site.lat!, lng: site.lng!));
  }

  /// Muestra las sedes en caché mientras las confirma y ubica al comensal si ya dio permiso.
  Future<void> start() => Future.wait([load(silent: _hasCache), locate(askPermission: false)]);

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _hasLoadError = false;
      notifyListeners();
    }

    try {
      _sites = await _fetch(refresh: !silent);
      _hasLoadError = false;
      // Si el tipo elegido ya no existe, la lista quedaría vacía sin explicación.
      if (!categories.contains(_category)) _category = null;
    } catch (_) {
      if (_sites.isEmpty) _hasLoadError = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sin [askPermission] no pregunta ni avisa de errores: el comensal no lo pidió.
  Future<void> locate({bool askPermission = true}) async {
    if (askPermission) _setLocationError(null);

    try {
      final location = await _findLocation(askPermission: askPermission);
      if (location == null) return;
      _userLocation = location;
      _selectedId = null;
      notifyListeners();
    } on LocationServiceDisabled {
      if (askPermission) _setLocationError('La ubicación del teléfono está desactivada. Puedes buscar por ciudad o nombre.');
    } catch (_) {
      if (askPermission) _setLocationError('No pudimos obtener tu ubicación. Inténtalo de nuevo.');
    }
  }

  void _setLocationError(String? message) {
    _locationError = message;
    notifyListeners();
  }

  void search(String text) {
    final query = normalizeSearch(text);
    if (query == _query) return;
    _query = query;
    notifyListeners();
  }

  void selectCategory(String? category) {
    _category = category;
    notifyListeners();
  }

  void selectSite(String id) {
    _selectedId = id;
    notifyListeners();
  }

  void showNearby() => _setMode(SiteListMode.nearby);

  void showRecents() => _setMode(SiteListMode.recents);

  /// Abre el mapa en la primera sede con ubicación y pide la del comensal.
  Future<void> showMap() {
    _selectedId ??= results.where((item) => hasCoordinates(item.site)).firstOrNull?.site.id;
    _setMode(SiteListMode.map);
    return locate();
  }

  void _setMode(SiteListMode mode) {
    _mode = mode;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
