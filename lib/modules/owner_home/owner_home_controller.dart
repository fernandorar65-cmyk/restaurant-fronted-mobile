import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../core/utils/string.dart';
import '../restaurants/api.dart' as restaurants_api;
import '../restaurants/api.dart' show RestaurantDraft;
import '../restaurants/types.dart';
import 'site_indicators.dart';

/// Operaciones del API que usa el inicio del dueño; se reemplazan en las pruebas.
class OwnerHomeApi {
  const OwnerHomeApi({
    this.fetchSites = _fetchSites,
    this.fetchIndicators = fetchSiteIndicators,
    this.createSite = _createSite,
  });

  final Future<List<RestaurantSite>> Function(String? organizationId) fetchSites;
  final Future<Map<String, SiteIndicators>> Function(List<RestaurantSite> sites, SiteIndicatorAccess access) fetchIndicators;
  final Future<RestaurantSite> Function(RestaurantDraft draft, String organizationId) createSite;

  static Future<List<RestaurantSite>> _fetchSites(String? organizationId) =>
      restaurants_api.fetchRestaurants(organizationId: organizationId);

  static Future<RestaurantSite> _createSite(RestaurantDraft draft, String organizationId) =>
      restaurants_api.createRestaurant(draft, organizationId: organizationId);
}

/// Inicio del dueño: sus sedes con los datos del día, búsqueda y alta de sedes.
class OwnerHomeController extends ChangeNotifier {
  OwnerHomeController({this._api = const OwnerHomeApi()});

  final OwnerHomeApi _api;

  List<RestaurantSite> _sites = const [];
  Map<String, SiteIndicators> _indicators = const {};
  String _search = '';
  int _lastRequest = 0;
  bool _disposed = false;

  bool isLoading = true;
  String? loadError;

  bool get hasSites => _sites.isNotEmpty;

  String get search => _search;

  set search(String value) {
    _search = value;
    notifyListeners();
  }

  /// Sedes que cumplen la búsqueda por nombre, distrito o dirección.
  List<RestaurantSite> get filteredSites {
    final query = normalizeSearch(_search);
    return _sites.where((site) => normalizeSearch('${site.name} ${site.city} ${site.address}').contains(query)).toList();
  }

  /// Datos del día de la sede; null mientras se consultan.
  SiteIndicators? indicatorsOf(String siteId) => _indicators[siteId];

  /// Carga las sedes que permite [canAccess] y después sus indicadores.
  Future<void> load({
    required String? organizationId,
    required bool Function(String siteId) canAccess,
    required SiteIndicatorAccess access,
  }) async {
    final request = ++_lastRequest;
    isLoading = !hasSites;
    loadError = null;
    notifyListeners();

    try {
      final sites = await _api.fetchSites(organizationId);
      if (request != _lastRequest) return;

      _sites = sites.where((site) => canAccess(site.id)).toList();
      isLoading = false;
      notifyListeners();

      final indicators = await _api.fetchIndicators(_sites, access);
      if (request == _lastRequest) _indicators = indicators;
    } catch (error) {
      if (request == _lastRequest) loadError = errorMessage(error, 'No se pudieron cargar tus sedes.');
    } finally {
      if (request == _lastRequest) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Crea la sede. Devuelve la creada o el motivo del error.
  Future<({RestaurantSite? site, String? error})> create(RestaurantDraft draft, {required String? organizationId}) async {
    try {
      return (site: await _api.createSite(draft, organizationId ?? ''), error: null);
    } catch (error) {
      return (site: null, error: errorMessage(error, 'No se pudo crear la sede. Inténtalo de nuevo.'));
    }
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
