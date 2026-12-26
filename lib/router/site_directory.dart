import '../modules/restaurants/api.dart';
import '../modules/restaurants/types.dart';

/// Directorio de sedes en memoria para traducir entre el slug de la URL
/// (/owner/sede/bodega-san-telmo-grand-cru) y el id que usan la API y los permisos.
class SiteDirectory {
  SiteDirectory._();

  static List<RestaurantSite>? _sites;
  static Future<void>? _pending;

  static String? _organizationId;

  static void invalidate() {
    _sites = null;
    _pending = null;
  }

  static Future<void> ensure({String? organizationId, bool force = false}) async {
    if (_organizationId != organizationId || force) invalidate();
    _organizationId = organizationId;
    if (_sites != null || organizationId == null) return;

    if (_pending == null) {
      late final Future<void> load;
      load = fetchRestaurants(organizationId: organizationId).then((list) {
        if (identical(_pending, load)) _sites = list;
      }).whenComplete(() {
        if (identical(_pending, load)) _pending = null;
      });
      _pending = load;
    }
    await _pending;
  }

  /// Sede por slug o id. Recarga una vez si la sede acaba de crearse.
  static Future<({String id, String slug})?> find(String slugOrId, {String? organizationId}) async {
    await ensure(organizationId: organizationId);
    var match = lookup(slugOrId);

    if (match == null) {
      await ensure(organizationId: organizationId, force: true);
      match = lookup(slugOrId);
    }

    return match == null ? null : (id: match.id, slug: match.slug);
  }

  /// Búsqueda síncrona en lo ya cargado.
  static RestaurantSite? lookup(String slugOrId) {
    final sites = _sites ?? const <RestaurantSite>[];

    for (final site in sites) {
      if (site.slug == slugOrId) return site;
    }

    for (final site in sites) {
      if (site.id == slugOrId) return site;
    }

    return null;
  }

  /// Slug de una sede ya cargada. Si el directorio aún no cargó, usa el id como respaldo.
  static String slugFor(String id) => lookup(id)?.slug ?? id;

  /// Id de la sede para un slug ya cargado (null si no está).
  static String? idFor(String slug) => lookup(slug)?.id;
}
