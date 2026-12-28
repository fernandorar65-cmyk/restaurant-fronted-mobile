import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Request;
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/modules/owner_home/owner_home_controller.dart';
import 'package:restaurant_fronted_mobile/modules/owner_home/site_indicators.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/api.dart' show RestaurantDraft, fetchRestaurants;
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';

import '../support/fake_backend.dart';

const _draft = RestaurantDraft(name: 'Nueva', address: '', currency: 'PEN', timezone: 'America/Lima', status: RestaurantOperationalStatus.active);

const _access = SiteIndicatorAccess(revenue: true, stock: true, tables: true);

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

  Future<void> load(OwnerHomeController controller) => controller.load(organizationId: 'org', canAccess: (id) => id != '3', access: _access);

  OwnerHomeController build({
    Future<List<RestaurantSite>> Function(String?)? fetchSites,
    Future<Map<String, SiteIndicators>> Function(List<RestaurantSite>, SiteIndicatorAccess)? fetchIndicators,
    Future<RestaurantSite> Function(RestaurantDraft, String)? createSite,
  }) =>
      OwnerHomeController(
        api: OwnerHomeApi(
          fetchSites: fetchSites ?? (_) async => sites,
          fetchIndicators: fetchIndicators ?? (_, _) async => const {},
          createSite: createSite ?? (_, _) async => sites.first,
        ),
      );

  test('muestra solo las sedes con acceso y las busca por nombre', () async {
    final controller = build();
    await load(controller);

    expect(controller.filteredSites, hasLength(2));
    controller.search = ' PLAYA ';
    expect(controller.filteredSites.map((site) => site.id), ['2']);
  });

  test('muestra las sedes antes de tener sus indicadores', () async {
    final pending = Completer<Map<String, SiteIndicators>>();
    final controller = build(fetchIndicators: (_, _) => pending.future);

    final loading = load(controller);
    await pumpEventQueue();
    expect((controller.isLoading, controller.filteredSites.length), (false, 2));
    expect(controller.indicatorsOf('1'), isNull);

    pending.complete({'1': const SiteIndicators(revenue: 50)});
    await loading;
    expect(controller.indicatorsOf('1')?.revenue, 50);
  });

  test('un fallo al cargar muestra el mensaje del API o el de respaldo', () async {
    final rejected = build(fetchSites: (_) async => throw HttpError('Sin permiso', 403));
    await load(rejected);
    expect((rejected.loadError, rejected.isLoading), ('Sin permiso', false));

    final broken = build(fetchSites: (_) async => throw Exception());
    await load(broken);
    expect(broken.loadError, 'No se pudieron cargar tus sedes.');
  });

  test('gana la última carga', () async {
    final slow = Completer<List<RestaurantSite>>();
    var calls = 0;
    final controller = build(fetchSites: (_) => calls++ == 0 ? slow.future : Future.value([sites.first]));

    final first = load(controller);
    await load(controller);
    slow.complete(sites);
    await first;

    expect(controller.filteredSites, hasLength(1));
  });

  test('crear devuelve la sede o el motivo del error', () async {
    expect((await build().create(_draft, organizationId: 'org')).site, sites.first);

    final failed = await build(createSite: (_, _) async => throw Exception()).create(_draft, organizationId: 'org');
    expect((failed.site, failed.error), (null, 'No se pudo crear la sede. Inténtalo de nuevo.'));
  });
}
