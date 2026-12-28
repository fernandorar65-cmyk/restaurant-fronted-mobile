import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/orders/api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/board_card.dart';
import 'package:restaurant_fronted_mobile/modules/orders/site_orders_controller.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';

import 'site_test_support.dart';

class _FakeApi {
  List<AttentionWithProducts> attentions = [];
  final List<(String, OrderedProductStatus, String?, String?)> updates = [];
  Object? fetchError;
  Object? updateError;

  SiteOrdersController controller() => SiteOrdersController(
        staffName: () => 'Ana',
        api: SiteOrdersApi(
          fetchAttentions: (_) async => fetchError != null ? throw fetchError! : attentions,
          updateProducts: (products, to, staffName) async {
            if (updateError case final error?) throw error;
            updates.addAll([for (final product in products) (product.id, to, staffName, null)]);
            return BulkUpdateResult(updated: products, failed: const []);
          },
          updateProduct: (product, to, staffName, [reason]) async {
            if (updateError case final error?) throw error;
            updates.add((product.id, to, staffName, reason));
            return product;
          },
        ),
      );
}

void main() {
  late _FakeApi fake;

  setUp(() => fake = _FakeApi());

  test('las rondas por confirmar solo incluyen lo enviado en atenciones activas, de la más antigua a la más reciente', () async {
    fake.attentions = [
      siteAttention('a', products: [
        siteProduct('p1', batch: 'b1', status: OrderedProductStatus.preparing, requestedAt: '2026-01-01T10:00:00Z'),
        siteProduct('p2', batch: 'b2', requestedAt: '2026-01-01T12:00:00Z'),
        siteProduct('p3', batch: 'b2', status: OrderedProductStatus.rejected, requestedAt: '2026-01-01T12:00:00Z'),
      ]),
      siteAttention('b', table: '2', products: [siteProduct('p4', batch: 'b3', requestedAt: '2026-01-01T11:00:00Z')]),
      siteAttention('c', status: AttentionStatus.closed, products: [siteProduct('p5', batch: 'b4')]),
    ];
    final controller = fake.controller();
    await controller.load('sede');
    final rounds = controller.incomingRounds;

    expect(rounds.map((round) => round.key), ['b3', 'b2']);
    expect(rounds.last.roundNumber, 2);
    expect(rounds.last.products.single.id, 'p2');

    expect(controller.visibleAttentions, hasLength(2));
    controller.showClosed = true;
    expect(controller.visibleAttentions, hasLength(3));
  });

  test('confirmar una ronda manda sus productos a cocina con el nombre del personal', () async {
    fake.attentions = [siteAttention('a', products: [siteProduct('p1'), siteProduct('p2')])];
    final controller = fake.controller();
    await controller.load('sede');
    var notified = 0;

    await controller.confirmRound(controller.incomingRounds.single, onUpdated: (result) => notified = result.updated.length);

    expect(notified, 2);
    expect(fake.updates, [('p1', OrderedProductStatus.preparing, 'Ana', null), ('p2', OrderedProductStatus.preparing, 'Ana', null)]);
    expect(controller.busyKey, isNull);
  });

  test('rechazar exige un motivo y conserva el formulario si falla', () async {
    final product = siteProduct('p1');
    final controller = fake.controller();
    await controller.load('sede');
    controller.startReject('p1');

    await controller.reject(product, '   ');
    expect(fake.updates, isEmpty);

    fake.updateError = Exception('x');
    await controller.reject(product, 'Agotado');
    expect(controller.rejectingId, 'p1');
    expect(controller.error, 'No se pudo rechazar el producto.');

    fake.updateError = null;
    await controller.reject(product, ' Agotado ');
    expect(controller.rejectingId, isNull);
    expect(controller.error, isNull);
    expect(fake.updates.single, ('p1', OrderedProductStatus.rejected, 'Ana', 'Agotado'));
  });

  test('el error de una acción sigue visible tras recargar; el de recarga se quita al recuperarse', () async {
    final controller = fake.controller();
    await controller.load('sede');

    fake.fetchError = Exception('sin conexión');
    await controller.reload();
    expect(controller.error, 'No se pudieron actualizar los pedidos.');

    fake.fetchError = null;
    await controller.reload();
    expect(controller.error, isNull);

    fake.updateError = Exception('x');
    await controller.advance(
      AdvancePayload(key: 'k', placeLabel: 'Mesa 1', products: [siteProduct('p1')], to: OrderedProductStatus.preparing),
      onUpdated: (_) => fail('no debe avisar'),
    );
    await controller.reload();
    expect(controller.error, 'No se pudieron actualizar los pedidos.');
  });

  test('una respuesta lenta no reemplaza datos más recientes', () async {
    final slow = Completer<List<AttentionWithProducts>>();
    final controller = SiteOrdersController(staffName: () => 'Ana', api: SiteOrdersApi(fetchAttentions: (_) => slow.future));
    final loading = controller.load('sede');

    await controller.reload(latest: [siteAttention('nueva')]);
    slow.complete([siteAttention('vieja')]);
    await loading;

    expect(controller.attentions.single.id, 'nueva');
  });

  test('una petición lenta que falla no muestra un error si ya hay datos más recientes', () async {
    final slow = Completer<List<AttentionWithProducts>>();
    final controller = SiteOrdersController(staffName: () => 'Ana', api: SiteOrdersApi(fetchAttentions: (_) => slow.future));
    await controller.reload();
    unawaited(controller.load('sede').catchError((_) {}));
    final reloading = controller.reload();

    await controller.reload(latest: [siteAttention('nueva')]);
    slow.completeError(Exception('tarde'));
    await reloading;

    expect(controller.error, isNull);
    expect(controller.attentions.single.id, 'nueva');
  });

  test('no falla si se cierra la pantalla durante la carga', () async {
    final pending = Completer<List<AttentionWithProducts>>();
    final controller = SiteOrdersController(staffName: () => 'Ana', api: SiteOrdersApi(fetchAttentions: (_) => pending.future));
    final loading = controller.load('sede');
    controller.dispose();
    pending.complete([]);

    await expectLater(loading, completes);
  });
}
