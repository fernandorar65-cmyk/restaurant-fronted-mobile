import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';

import '../orders/account_test_support.dart' show orderedProduct;
import 'site_tables_test_support.dart';

void main() {
  group('ocupación', () {
    test('una mesa con atención activa figura como ocupada', () async {
      final fake = FakeSiteTablesApi(tables: [tableJson('1'), tableJson('2')], attentions: [attentionAt('2')]);
      final controller = fake.controller();
      await controller.load('sede');

      expect(controller.tables.map((table) => table.floorStatus), [TableFloorStatus.available, TableFloorStatus.occupied]);
      expect(controller.tables.last.occupiedSeats, 2);
      expect(controller.selectedTable?.number, '2', reason: 'se abre en la primera ocupada');
    });

    test('sin atención activa se libera, y se respetan reservada y limpieza', () async {
      final fake = FakeSiteTablesApi(
        tables: [
          tableJson('1', floorStatus: 'occupied', occupiedSeats: 3),
          tableJson('2', floorStatus: 'reserved'),
          tableJson('3', floorStatus: 'cleaning'),
        ],
        attentions: [attentionAt('1', status: AttentionStatus.closed)],
      );
      final controller = fake.controller();
      await controller.load('sede');

      expect(controller.tables.map((table) => table.floorStatus), [TableFloorStatus.available, TableFloorStatus.reserved, TableFloorStatus.cleaning]);
      expect(controller.tables.first.occupiedSeats, 0);
    });

    test('los indicadores solo cuentan atenciones activas y productos cobrables', () async {
      final fake = FakeSiteTablesApi(
        tables: [tableJson('1'), tableJson('2'), tableJson('3', status: 'maintenance')],
        attentions: [
          attentionAt('1', status: AttentionStatus.accountRequested, products: [
            orderedProduct('a', 30),
            orderedProduct('b', 20, status: OrderedProductStatus.preparing),
            orderedProduct('c', 99, status: OrderedProductStatus.rejected),
          ]),
          attentionAt('2', status: AttentionStatus.closed, products: [orderedProduct('d', 50)]),
        ],
      );
      final controller = fake.controller();
      await controller.load('sede');
      final summary = controller.summary;

      expect(summary.openTotal, 50);
      expect((summary.occupied, summary.available, summary.outOfService), (1, 2, 1));
      expect((summary.openAttentions, summary.billRequests, summary.productsInKitchen), (1, 1, 1));
      expect(summary.seatPercent, 17);
    });
  });

  group('mesa con atención abierta', () {
    late FakeSiteTablesApi fake;

    setUp(() => fake = FakeSiteTablesApi(tables: [tableJson('1'), tableJson('2')], attentions: [attentionAt('1')]));

    test('no se puede renumerar', () async {
      final controller = fake.controller();
      await controller.load('sede');
      final table = controller.savedTable('1')!;

      final error = await controller.saveTable(table.copyWith(number: '9'), original: table);

      expect(error, contains('No se puede renumerar la mesa 1'));
      expect(controller.actionError, error);
      expect(fake.saves, 0);
    });

    test('sí se pueden cambiar sus otros datos', () async {
      final controller = fake.controller();
      await controller.load('sede');
      final table = controller.savedTable('1')!;

      expect(await controller.saveTable(table.copyWith(seats: 6), original: table), isNull);
      expect(controller.savedTable('1')?.seats, 6);
    });

    test('no se puede eliminar, aunque se abra mientras se confirma', () async {
      fake.attentions = const [];
      final controller = fake.controller();
      await controller.load('sede');
      expect(controller.removalBlocker('1'), isNull);

      await controller.refreshAttentions(latest: [attentionAt('1')]);

      expect(await controller.removeTable('1'), contains('tiene una atención abierta'));
      expect(fake.saves, 0);
    });
  });

  test('crear una mesa la agrega y la selecciona; eliminarla selecciona la primera', () async {
    final fake = FakeSiteTablesApi(tables: [tableJson('1')]);
    final controller = fake.controller();
    await controller.load('sede');

    await controller.saveTable(controller.savedTable('1')!.copyWith(number: '2'));
    expect(controller.savedTables.map((table) => table.number), ['1', '2']);
    expect(controller.selectedTable?.number, '2');

    expect(await controller.removeTable('2'), isNull);
    expect(controller.selectedTable?.number, '1');
  });

  test('si no se puede guardar, se avisa y la mesa no cambia', () async {
    final fake = FakeSiteTablesApi(tables: [tableJson('1')])..saveError = Exception('sin conexión');
    final controller = fake.controller();
    await controller.load('sede');

    expect(await controller.toggleQr('1'), 'No se pudo actualizar el QR.');
    expect(controller.savedTable('1')?.qrActive, isTrue);
    expect(controller.actionError, 'No se pudo actualizar el QR.');

    fake.saveError = null;
    expect(await controller.toggleQr('1'), isNull);
    expect(controller.savedTable('1')?.qrActive, isFalse);
    expect(controller.actionError, isNull);
  });

  test('regenerar el QR cambia el enlace de la mesa', () async {
    final controller = FakeSiteTablesApi(tables: [tableJson('1')]).controller();
    await controller.load('sede');
    final before = controller.tableUrl(controller.selectedTable!);
    expect(before, endsWith('/table/1?restaurant=sede&token=qr-1'));

    await controller.regenerateQr('1');

    expect(controller.tableUrl(controller.selectedTable!), isNot(before));
  });

  test('las mesas se agrupan por piso y se filtran por piso y estado', () async {
    final fake = FakeSiteTablesApi(
      tables: [tableJson('1'), tableJson('2', floorId: 'p2'), tableJson('3')],
      attentions: [attentionAt('3')],
    );
    final controller = fake.controller();
    await controller.load('sede');
    List<(String?, String)> visible() => [
          for (final group in controller.visibleGroups) (group.name, group.tables.map((table) => table.number).join(',')),
        ];

    expect(visible(), [('Planta baja', '1,3'), ('Terraza', '2')]);

    controller.statusFilter = TableFloorStatus.occupied;
    expect(visible(), [('Planta baja', '3')]);

    controller.floorFilter = 'p2';
    expect(visible(), isEmpty);

    // Al quitar el piso elegido, se vuelve a mostrar todos.
    await controller.saveFloors(
      [controller.floors.first],
      [for (final table in controller.savedTables) table.copyWith(floorId: 'p1')],
    );
    controller.statusFilter = null;
    expect(visible(), [(null, '1,2,3')]);
  });

  test('un guardado que termina después de cambiar de sede no reemplaza sus mesas', () async {
    final fake = FakeSiteTablesApi(tables: [tableJson('1')]);
    final controller = fake.controller();
    await controller.load('sede');

    fake.saveGate = Completer();
    final saving = controller.toggleQr('1');
    await controller.load('otra');
    fake.saveGate!.complete();
    await saving;

    expect(controller.savedTable('1')?.qrActive, isTrue);
  });

  test('sin datos operativos se informa el motivo', () async {
    final fake = FakeSiteTablesApi(tables: [])..operation = null;

    await expectLater(
      fake.controller().load('sede'),
      throwsA(isA<HttpError>().having((error) => error.message, 'message', 'No hay datos operativos para esta sede.')),
    );
  });
}
