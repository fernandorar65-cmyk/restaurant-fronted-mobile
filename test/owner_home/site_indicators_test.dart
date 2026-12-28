import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/config/demo_access.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/core/utils/money.dart';
import 'package:restaurant_fronted_mobile/mock/mock_api_client.dart';
import 'package:restaurant_fronted_mobile/modules/owner_home/site_indicators.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/api.dart';
import 'package:timezone/data/latest.dart' as tz_data;

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
    apiClientFactory = () => MockApiClient(latency: Duration.zero);
  });

  test('reúne ventas de hoy, stock y mesas ocupadas de cada sede', () async {
    final sites = await fetchRestaurants();
    final indicators = await fetchSiteIndicators(sites, const SiteIndicatorAccess(revenue: true, stock: true, tables: true));
    final main = indicators[demoTable.restaurantId]!;

    expect(main.revenue, greaterThan(0));
    expect(main.stock, (items: 12, low: 2));
    expect(main.tables, (total: 10, occupied: 4));
    expect(indicators['sede-2']!.stock!.low, 0);
    expect(indicators['sede-4']!.tables, (total: 0, occupied: 0));
  });

  test('no consulta lo que el rol no puede ver', () async {
    final sites = await fetchRestaurants();
    final indicators = await fetchSiteIndicators(sites, SiteIndicatorAccess.of((permission) => permission == 'orders.manage'));
    final main = indicators[demoTable.restaurantId]!;

    expect((main.revenue, main.stock), (null, null));
    expect(main.tables, isNotNull);
  });

  test('el importe se muestra sin decimales y con el símbolo delante', () {
    expect(formatWholeMoney(2840.4, 'PEN'), 'S/ 2,840');
  });
}
