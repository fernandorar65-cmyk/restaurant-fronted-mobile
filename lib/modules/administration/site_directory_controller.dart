import 'package:flutter/foundation.dart';

import '../../core/http/http_client.dart';
import '../restaurants/api.dart' as restaurants_api;
import '../restaurants/api.dart' show RestaurantDraft;
import '../restaurants/types.dart';

export '../restaurants/api.dart' show RestaurantDraft;

/// Valor del filtro que muestra todas las categorías.
const String allSitesFilter = 'all';

/// Operaciones del API que usa el directorio de sedes; se reemplazan en las pruebas.
class SiteDirectoryApi {
  const SiteDirectoryApi({
    this.fetchSites = _fetchSites,
    this.fetchOrganizations = restaurants_api.fetchOrganizations,
    this.createSite = _createSite,
  });

  final Future<List<RestaurantSite>> Function(String? organizationId) fetchSites;
  final Future<List<Organization>> Function() fetchOrganizations;
  final Future<RestaurantSite> Function(RestaurantDraft draft, String organizationId) createSite;

  static Future<List<RestaurantSite>> _fetchSites(String? organizationId) =>
      restaurants_api.fetchRestaurants(organizationId: organizationId);

  static Future<RestaurantSite> _createSite(RestaurantDraft draft, String organizationId) =>
      restaurants_api.createRestaurant(draft, organizationId: organizationId);
}

/// Sedes de la organización a las que accede el usuario, con búsqueda y filtro por categoría.
class SiteDirectoryController extends ChangeNotifier {
  SiteDirectoryController({this._api = const SiteDirectoryApi()});

  final SiteDirectoryApi _api;

  List<RestaurantSite> _sites = const [];
  Organization? _organization;
  String _search = '';
  String _category = allSitesFilter;
  int _lastRequest = 0;
  bool _disposed = false;

  bool isLoading = true;
  String? loadError;

  int get siteCount => _sites.length;

  Organization? get organization => _organization;

  int countOf(RestaurantCategory category) => _sites.where((site) => site.category == category).length;

  String get search => _search;

  set search(String value) {
    _search = value;
    notifyListeners();
  }

  /// [allSitesFilter] o una categoría de sede.
  String get category => _category;

  set category(String value) {
    _category = value;
    notifyListeners();
  }

  /// Sedes que cumplen los filtros, buscando por nombre, ciudad o código.
  List<RestaurantSite> get filteredSites {
    final query = _search.trim().toLowerCase();

    return _sites
        .where((site) => _category == allSitesFilter || site.category == _category)
        .where((site) => [site.name, site.city, site.code].any((text) => text.toLowerCase().contains(query)))
        .toList();
  }

  /// Carga el directorio con solo las sedes que permite [canAccess].
  Future<void> load({required String? organizationId, required bool Function(String siteId) canAccess}) async {
    final request = ++_lastRequest;
    isLoading = true;
    loadError = null;
    notifyListeners();

    try {
      final sitesRequest = _api.fetchSites(organizationId);
      final organizationsRequest = _api.fetchOrganizations();
      await Future.wait<Object>([sitesRequest, organizationsRequest]);
      final sites = await sitesRequest;
      final organizations = await organizationsRequest;
      if (request != _lastRequest) return;

      _sites = sites.where((site) => canAccess(site.id)).toList();
      _organization = organizations.where((organization) => organization.id == organizationId).firstOrNull;
    } catch (error) {
      if (request == _lastRequest) loadError = _messageOf(error, 'No se pudo cargar el directorio de sedes.');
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
      return (site: null, error: _messageOf(error, 'No se pudo crear la sede. Inténtalo de nuevo.'));
    }
  }

  static String _messageOf(Object error, String fallback) => error is HttpError ? error.message : fallback;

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
