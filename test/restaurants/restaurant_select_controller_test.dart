import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/device_location.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/restaurant_select_controller.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/site_presentation.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/widgets/restaurant_map.dart' show MapPoint;
import 'package:restaurant_fronted_mobile/stores/diner_store.dart' show RecentRestaurant;

RestaurantSite _site(String id, {String category = 'Peruana', String city = 'Lima', String status = 'active', double? lat, double? lng}) =>
    RestaurantSite.fromJson({'id': id, 'name': id, 'city': city, 'categoryLabel': category, 'status': status, 'lat': lat, 'lng': lng});

RestaurantSelectController _controller(
  List<RestaurantSite> sites, {
  Future<MapPoint?> Function({required bool askPermission})? locate,
}) =>
    RestaurantSelectController(
      fetch: ({required refresh}) async => sites,
      findLocation: locate ?? ({required askPermission}) async => null,
    );

List<String> _ids(RestaurantSelectController controller) => controller.results.map((item) => item.site.id).toList();

void main() {
  test('oculta las sedes cerradas y ordena por nombre sin ubicación', () async {
    final controller = _controller([_site('Tío'), _site('Ánfora'), _site('Cerrada', status: 'inactive')]);
    await controller.start();

    expect(_ids(controller), ['Ánfora', 'Tío']);
    expect(controller.isLoading, isFalse);
  });

  test('busca sin tildes y filtra por tipo', () async {
    final controller = _controller([_site('A', city: 'Chancay'), _site('B', city: 'Junín', category: 'Café'), _site('C', category: 'Café')]);
    await controller.load();

    controller.selectCategory('Café');
    expect(_ids(controller), ['B', 'C']);

    controller.search('  junin ');
    expect(_ids(controller), ['B']);
  });

  test('si el tipo elegido desaparece al recargar, vuelve a mostrar todas', () async {
    final sites = [_site('A'), _site('B', category: 'Café')];
    final controller = _controller(sites);
    await controller.load();
    controller.selectCategory('Café');

    sites.removeLast();
    await controller.load();

    expect(controller.category, isNull);
    expect(_ids(controller), ['A']);
  });

  test('con ubicación ordena por cercanía', () async {
    final controller = _controller(
      [_site('Lejos', lat: -13, lng: -77), _site('Cerca', lat: -12.01, lng: -77)],
      locate: ({required askPermission}) async => (lat: -12.0, lng: -77.0),
    );
    await controller.start();

    expect(_ids(controller), ['Cerca', 'Lejos']);
    expect(controller.results.first.distance, closeTo(1.11, 0.01));
  });

  test('el mapa destaca la sede elegida o la primera con ubicación', () async {
    final controller = _controller([_site('A', category: 'Café'), _site('B', lat: 1, lng: 1), _site('C', lat: 2, lng: 2)]);
    await controller.load();

    await controller.showMap();
    expect(controller.selectedId, 'B');

    controller.selectSite('C');
    expect(controller.highlighted?.site.id, 'C');

    controller.selectCategory('Café');
    expect(controller.highlighted?.site.id, 'A');
  });

  test('solo avisa de problemas de ubicación si el comensal la pidió', () async {
    final asked = <bool>[];
    final controller = _controller([_site('A')], locate: ({required askPermission}) async {
      asked.add(askPermission);
      throw const LocationServiceDisabled();
    });

    await controller.start();
    expect(controller.locationError, isNull);

    await controller.showMap();
    expect(controller.locationError, contains('está desactivada'));
    expect(asked, [false, true]);
  });

  test('un fallo al recargar conserva las sedes; sin sedes muestra el error', () async {
    var isOnline = true;
    final controller = RestaurantSelectController(
      fetch: ({required refresh}) async => isOnline ? [_site('A')] : throw Exception('sin conexión'),
      findLocation: ({required askPermission}) async => null,
    );
    await controller.load();
    isOnline = false;
    await controller.load();
    expect(controller.hasLoadError, isFalse);
    expect(_ids(controller), ['A']);

    final empty = RestaurantSelectController(
      fetch: ({required refresh}) async => throw Exception('sin conexión'),
      findLocation: ({required askPermission}) async => null,
    );
    await empty.load();
    expect(empty.hasLoadError, isTrue);
  });

  test('con sedes en caché no muestra la carga', () async {
    final pending = Completer<List<RestaurantSite>>();
    final controller = RestaurantSelectController(
      cachedSites: [_site('A')],
      fetch: ({required refresh}) {
        expect(refresh, isFalse);
        return pending.future;
      },
      findLocation: ({required askPermission}) async => null,
    );
    final started = controller.start();

    expect(controller.isLoading, isFalse);
    expect(_ids(controller), ['A']);
    pending.complete([_site('B')]);
    await started;
    expect(_ids(controller), ['B']);
  });

  test('los recientes siguen su orden y omiten sedes no disponibles', () async {
    final controller = _controller([_site('A', city: 'Lima'), _site('B', city: 'Cusco')]);
    await controller.load();
    final visits = controller.recentVisits(const [
      RecentRestaurant(id: 'B', visitedAt: '2026-01-01T12:00:00Z'),
      RecentRestaurant(id: 'X', visitedAt: '2026-01-01T12:00:00Z'),
      RecentRestaurant(id: 'A', visitedAt: '2026-01-01T12:00:00Z'),
    ]);
    expect(visits.map((visit) => visit.site.id), ['B', 'A']);

    controller.search('lima');
    expect(controller.searchVisits(visits).map((visit) => visit.site.id), ['A']);
  });

  test('textos de distancia, visita y modalidades', () {
    expect(formatDistance(0.45), '450 m');
    expect(formatDistance(2.34), '2,3 km');

    final now = DateTime.utc(2026, 1, 10, 12);
    String visited(Duration ago) => formatVisitedAt(now.subtract(ago).toIso8601String(), now: now);
    expect(visited(const Duration(seconds: 5)), 'ahora');
    expect(visited(const Duration(minutes: 1)), 'hace 1 minuto');
    expect(visited(const Duration(hours: 3)), 'hace 3 horas');
    expect(visited(const Duration(days: 1)), 'ayer');
    expect(visited(const Duration(days: 5)), 'hace 5 días');

    final fulfillment = RestaurantSite.fromJson({
      'id': 'A',
      'fulfillment': {'dineIn': true, 'pickup': false, 'delivery': true},
    }).fulfillment;
    expect(fulfillmentLabel(fulfillment), 'Mesa · Delivery');
    expect(fulfillmentPhrase(fulfillment), 'Pide en mesa y delivery');
  });
}
