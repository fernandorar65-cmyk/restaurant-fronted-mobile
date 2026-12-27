import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/modules/inventory/site_supplies_controller.dart';
import 'package:restaurant_fronted_mobile/modules/inventory/types.dart';

Supply _supply(String id, {String? name, double stock = 10, double minStock = 2, double cost = 1, String category = 'pantry', bool active = true}) =>
    Supply.fromJson({
      'id': id,
      'restaurantId': 'sede',
      'name': name ?? id,
      'category': category,
      'unit': 'kg',
      'stock': stock,
      'minStock': minStock,
      'unitCost': cost,
      'supplier': '',
      'isActive': active,
    });

StockMovement _movement(String id, {String item = 'arroz', String type = 'purchase', double delta = 1, double? cost, String at = '2026-06-10T10:00:00Z'}) =>
    StockMovement.fromJson({
      'id': id,
      'restaurantId': 'sede',
      'itemId': item,
      'itemName': 'Nombre de $item',
      'type': type,
      'delta': delta,
      'unitCost': cost,
      'createdAt': at,
    });

const _draft = MovementDraft(type: 'usage', quantity: 1, reason: '', supplier: '', registerExpense: false);

void main() {
  SiteSuppliesController controllerWith(List<Supply> supplies, {List<StockMovement> movements = const []}) => SiteSuppliesController(
        api: SiteSuppliesApi(fetchSupplies: (_) async => supplies, fetchMovements: (_) async => movements),
      );

  test('el resumen cuenta solo activos y suma las compras y mermas del mes', () {
    final summary = SuppliesSummary.from(
      [_supply('arroz', stock: 10, cost: 2), _supply('sal', stock: 0), _supply('viejo', active: false, stock: 99)],
      [
        _movement('1', delta: 5, cost: 3),
        _movement('2', type: 'waste', delta: -4),
        _movement('3', delta: 50, cost: 3, at: '2026-05-31T10:00:00Z'),
      ],
      month: '2026-06',
    );

    expect((summary.active, summary.toRestock, summary.outOfStock), (2, 1, 1));
    expect((summary.inventoryValue, summary.monthPurchases, summary.monthWaste), (20, 15, 8));
  });

  test('ordena por urgencia y filtra por texto, categoría y estado', () async {
    final controller = controllerWith([
      _supply('a', name: 'Ajo'),
      _supply('b', name: 'Limón', stock: 0, category: 'produce'),
      _supply('c', name: 'Vino', active: false),
    ]);
    await controller.load('sede');
    List<String> names() => controller.filteredSupplies.map((item) => item.name).toList();

    expect(names(), ['Limón', 'Ajo']);
    controller.search = 'limon';
    expect(names(), ['Limón']);
    controller
      ..search = ''
      ..category = 'pantry';
    expect(names(), ['Ajo']);
    controller
      ..category = allSuppliesFilter
      ..status = 'restock';
    expect(names(), ['Limón']);
    controller.status = 'inactive';
    expect(names(), ['Vino']);
  });

  test('la página no pasa de la última y vuelve a la primera al filtrar', () async {
    final controller = controllerWith([for (var i = 0; i < 20; i++) _supply('$i')]);
    await controller.load('sede');

    controller.stockPage = 9;
    expect(controller.stockPage, 2);
    controller.category = 'pantry';
    expect(controller.stockPage, 1);
  });

  test('el historial de un insumo borrado conserva su nombre', () async {
    final controller = controllerWith([], movements: [_movement('1', item: 'borrado'), _movement('2')]);
    await controller.load('sede');
    controller.showMovementsOf('borrado');

    expect(controller.filteredMovements.map((movement) => movement.id), ['1']);
    expect(controller.movementItemName, 'Nombre de borrado');
  });

  test('ignora la respuesta de la sede anterior', () async {
    final slow = Completer<List<Supply>>();
    final controller = SiteSuppliesController(
      api: SiteSuppliesApi(
        fetchSupplies: (site) => site == 'lenta' ? slow.future : Future.value([_supply('nueva')]),
        fetchMovements: (_) async => [],
      ),
    );

    final first = controller.load('lenta');
    await controller.load('sede');
    slow.complete([_supply('vieja')]);
    await first;

    expect(controller.filteredSupplies.single.id, 'nueva');
  });

  test('registrar un movimiento actualiza el stock y lo pone primero', () async {
    final controller = SiteSuppliesController(
      api: SiteSuppliesApi(
        fetchSupplies: (_) async => [_supply('arroz')],
        fetchMovements: (_) async => [_movement('1')],
        registerMovement: (_, _, _) async => (item: _supply('arroz', stock: 9), movement: _movement('2', type: 'usage', delta: -1)),
      ),
    );
    await controller.load('sede');
    final result = await controller.saveMovement(controller.filteredSupplies.single, _draft);

    expect(result.error, isNull);
    expect(controller.filteredSupplies.single.stock, 9);
    expect(controller.filteredMovements.map((movement) => movement.id), ['2', '1']);
  });

  test('un movimiento rechazado devuelve el motivo y no cambia nada', () async {
    final controller = SiteSuppliesController(
      api: SiteSuppliesApi(
        fetchSupplies: (_) async => [_supply('arroz')],
        fetchMovements: (_) async => [],
        registerMovement: (_, _, _) async => throw HttpError('No hay stock suficiente', 400),
      ),
    );
    await controller.load('sede');
    final result = await controller.saveMovement(controller.filteredSupplies.single, _draft);

    expect(result.error, 'No hay stock suficiente');
    expect(result.item, isNull);
    expect(controller.filteredSupplies.single.stock, 10);
  });
}
