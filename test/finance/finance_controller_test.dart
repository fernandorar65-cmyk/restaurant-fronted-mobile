import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/finance/finance_controller.dart';
import 'package:restaurant_fronted_mobile/modules/finance/period.dart';
import 'package:restaurant_fronted_mobile/modules/finance/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';

import 'finance_test_support.dart';

const _june = PeriodRange(from: '2026-06-01', to: '2026-06-30');
const _july = PeriodRange(from: '2026-07-01', to: '2026-07-31');

RestaurantSite _site(String id) => RestaurantSite.fromJson({'id': id, 'name': 'Sede $id'});

void main() {
  test('ordena las sedes por número y respeta los permisos', () async {
    final controller = FinanceController(fetchSites: () async => [_site('10'), _site('2'), _site('1')], fetchRows: (_, _) async => []);
    await controller.load(_june);

    expect(controller.sitesWhere((id) => id != '1').map((site) => site.id), ['2', '10']);
  });

  test('si fallan las sedes muestra el error y al recargar las vuelve a pedir', () async {
    var isOnline = false;
    final controller = FinanceController(
      fetchSites: () async => isOnline ? [_site('1')] : throw Exception('sin conexión'),
      fetchRows: (_, _) async => [daily('2026-06-01')],
    );

    await controller.load(_june);
    expect(controller.hasError, isTrue);

    isOnline = true;
    await controller.load(_june);
    expect(controller.hasError, isFalse);
    expect(controller.sitesWhere((_) => true), hasLength(1));
    expect(controller.rows, hasLength(1));
  });

  test('gana el último período pedido, aunque el anterior responda o falle después', () async {
    final june = Completer<List<DailyFinancial>>();
    final controller = FinanceController(
      fetchSites: () async => [_site('1')],
      fetchRows: (from, _) => from == _june.from ? june.future : Future.value([daily('2026-07-01')]),
    );

    final slow = controller.show(_june);
    await controller.show(_july);
    june.completeError(Exception('tarde'));
    await slow;

    expect(controller.hasError, isFalse);
    expect(controller.rows.single.date, '2026-07-01');
  });

  test('no vuelve a pedir el mismo rango', () async {
    var requests = 0;
    final controller = FinanceController(
      fetchSites: () async => [],
      fetchRows: (_, _) async {
        requests++;
        return [];
      },
    );

    await controller.show(_june);
    await controller.show(_june);

    expect(requests, 1);
  });
}
