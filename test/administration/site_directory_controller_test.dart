import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Request;
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/modules/administration/site_directory_controller.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/api.dart' show fetchRestaurants;
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';

import '../support/fake_backend.dart';

const _draft = RestaurantDraft(name: 'Nueva', address: '', currency: 'PEN', timezone: 'America/Lima', status: RestaurantOperationalStatus.active);

void main() {
  late List<RestaurantSite> sites;

  setUpAll(() async {
    respond = (Request _) => {
          'items': [
            for (final (id, name) in [('1', 'Centro'), ('2', 'Playa'), ('3', 'Ajena')])
              {'id': id, 'slug': id, 'name': name, 'status': 'ACTIVE', 'currencyCode': 'PEN', 'timezone': 'America/Lima'},
          ],
          'meta': {'totalPages': 1},
        };
    await withFakeBackend(() async => sites = await fetchRestaurants(organizationId: 'org'));
  });

  Future<void> load(SiteDirectoryController controller) => controller.load(organizationId: 'org', canAccess: (id) => id != '3');

  SiteDirectoryController build({
    Future<List<RestaurantSite>> Function(String?)? fetchSites,
    Future<RestaurantSite> Function(RestaurantDraft, String)? createSite,
  }) =>
      SiteDirectoryController(
        api: SiteDirectoryApi(
          fetchSites: fetchSites ?? (_) async => sites,
          fetchOrganizations: () async => [],
          createSite: createSite ?? (_, _) async => sites.first,
        ),
      );

  test('muestra solo las sedes con acceso y las busca por nombre', () async {
    final controller = build();
    await load(controller);

    expect(controller.siteCount, 2);
    controller.search = ' PLAYA ';
    expect(controller.filteredSites.map((site) => site.id), ['2']);
  });

  test('filtra por categoría y el conteo no depende del filtro', () async {
    final controller = build();
    await load(controller);
    final category = sites.first.category;
    final count = controller.countOf(category);

    controller.category = category;
    expect(controller.filteredSites, hasLength(count));
    controller.category = 'inexistente';
    expect(controller.filteredSites, isEmpty);
    expect(controller.countOf(category), count);
  });

  test('un fallo al cargar muestra el mensaje del API o el de respaldo', () async {
    final rejected = build(fetchSites: (_) async => throw HttpError('Sin permiso', 403));
    await load(rejected);
    expect((rejected.loadError, rejected.isLoading), ('Sin permiso', false));

    final broken = build(fetchSites: (_) async => throw Exception());
    await load(broken);
    expect(broken.loadError, 'No se pudo cargar el directorio de sedes.');
  });

  test('gana la última carga', () async {
    final slow = Completer<List<RestaurantSite>>();
    var calls = 0;
    final controller = build(fetchSites: (_) => calls++ == 0 ? slow.future : Future.value([sites.first]));

    final first = load(controller);
    await load(controller);
    slow.complete(sites);
    await first;

    expect(controller.siteCount, 1);
  });

  test('crear devuelve la sede o el motivo del error', () async {
    expect((await build().create(_draft, organizationId: 'org')).site, sites.first);

    final failed = await build(createSite: (_, _) async => throw Exception()).create(_draft, organizationId: 'org');
    expect((failed.site, failed.error), (null, 'No se pudo crear la sede. Inténtalo de nuevo.'));
  });
}
