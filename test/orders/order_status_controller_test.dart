import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/menus/types.dart';
import 'package:restaurant_fronted_mobile/modules/orders/customer_api.dart';
import 'package:restaurant_fronted_mobile/modules/orders/order_status_controller.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';

import 'account_test_support.dart' show openAttention, orderedProduct;
import 'cart_test_support.dart' show CartFixture, resetStorage;

void main() {
  late CartFixture fixture;
  late Future<CustomerAttentionDetail?> Function(String id) respond;
  late List<(String, OrderUpdate)> updates;
  late OrderStatusController controller;
  // Los productos de prueba se piden a las 12:00.
  final now = DateTime.utc(2026, 1, 1, 12, 5);

  CustomerAttentionDetail detail(List<OrderedProduct> products, {Attention attention = openAttention, String? readyAt}) =>
      CustomerAttentionDetail(attention: attention, products: products, estimatedReadyAt: readyAt);

  setUp(() async {
    await resetStorage();
    fixture = CartFixture()..seatAtTable();
    updates = [];
    controller = OrderStatusController(
      diner: fixture.diner,
      onUpdate: (product, update) => updates.add((product.name, update)),
      loadDetail: (_, id) => respond(id),
      loadMenu: (_) async => (
        categories: <MenuCategory>[],
        products: [
          MenuProduct.fromJson({'id': 'lomo', 'restaurantId': 'sede', 'name': 'lomo', 'price': 10, 'prepMinutes': 20}),
        ],
      ),
      now: () => now,
    );
  });

  test('resume el estado más relevante e ignora lo que no se cobra', () async {
    Future<(String, int)> summaryOf(List<OrderedProductStatus> statuses) async {
      respond = (_) async => detail([for (final (i, status) in statuses.indexed) orderedProduct('p$i', 10, status: status)]);
      await controller.open('atencion');
      return (controller.summary.title, controller.progressStep);
    }

    expect(await summaryOf([OrderedProductStatus.sent]), ('Tu pedido fue recibido', 0));
    expect(await summaryOf([OrderedProductStatus.sent, OrderedProductStatus.preparing]), ('Tu pedido está en cocina', 1));
    expect(await summaryOf([OrderedProductStatus.preparing, OrderedProductStatus.ready]), ('Tu pedido está listo', 1));
    expect(await summaryOf([OrderedProductStatus.delivered, OrderedProductStatus.sent]), ('Tu pedido fue recibido', 1));
    expect(await summaryOf([OrderedProductStatus.delivered, OrderedProductStatus.rejected]), ('Tu pedido ya está en la mesa', 2));
    expect(await summaryOf([OrderedProductStatus.rejected]), ('Aún no hay productos', 0));
  });

  test('avisa solo de los cambios posteriores a la primera carga', () async {
    respond = (_) async => detail([
          orderedProduct('a', 1, status: OrderedProductStatus.sent),
          orderedProduct('b', 1, status: OrderedProductStatus.preparing),
          orderedProduct('c', 1, status: OrderedProductStatus.sent),
          orderedProduct('d', 1, status: OrderedProductStatus.ready),
        ]);
    await controller.open('atencion');
    expect(updates, isEmpty);

    respond = (_) async => detail([
          orderedProduct('a', 1, status: OrderedProductStatus.preparing),
          orderedProduct('b', 1, status: OrderedProductStatus.ready),
          orderedProduct('c', 1, status: OrderedProductStatus.rejected),
          orderedProduct('d', 1, status: OrderedProductStatus.delivered),
        ]);
    await controller.load();
    await controller.load();

    expect(updates, [('a', OrderUpdate.confirmed), ('b', OrderUpdate.ready), ('c', OrderUpdate.rejected)]);
  });

  test('el estimado viene del servidor y, si falta, de la carta', () async {
    respond = (_) async => detail([orderedProduct('lomo', 1, status: OrderedProductStatus.preparing)]);
    await controller.open('atencion');
    expect(controller.etaMinutes, 15);

    respond = (_) async => detail([orderedProduct('lomo', 1, status: OrderedProductStatus.preparing)], readyAt: '2026-01-01T12:12:00Z');
    await controller.load();
    expect(controller.etaMinutes, 7);

    respond = (_) async => detail([orderedProduct('lomo', 1)]);
    await controller.load();
    expect(controller.etaMinutes, isNull);
  });

  test('un fallo solo muestra el error si no había nada que mostrar', () async {
    respond = (_) async => throw Exception('sin conexión');
    await controller.open('atencion');
    expect((controller.hasConnectionError, controller.isLoading), (true, false));

    respond = (_) async => detail([orderedProduct('a', 1)]);
    await controller.load();
    respond = (_) async => throw Exception('sin conexión');
    await controller.load();

    expect(controller.hasConnectionError, isFalse);
    expect(controller.products, hasLength(1));
  });

  test('al abrir otro pedido se ignora la respuesta del anterior', () async {
    final slow = Completer<CustomerAttentionDetail?>();
    final next = Completer<CustomerAttentionDetail?>();
    respond = (id) => id == 'vieja' ? slow.future : next.future;

    final first = controller.open('vieja');
    final second = controller.open('atencion');
    slow.completeError(Exception('tarde'));
    await first;
    expect((controller.isLoading, controller.hasConnectionError), (true, false));

    next.complete(detail([orderedProduct('a', 1)]));
    await second;
    expect(controller.attention?.id, 'atencion');
  });

  group('atención del comensal', () {
    test('se guarda la del pedido en curso de su mesa', () async {
      respond = (_) async => detail([]);
      await controller.open('atencion');
      expect(fixture.diner.attentionId, 'atencion');
    });

    test('no se guarda una cerrada ni la de otra sede', () async {
      respond = (_) async => detail([], attention: openAttention.copyWith(status: AttentionStatus.closed));
      await controller.open('atencion');
      expect(controller.isFinished, isTrue);

      respond = (_) async => detail([], attention: openAttention.copyWith(restaurantId: 'otra'));
      await controller.open('atencion');
      expect(fixture.diner.attentionId, isNull);
    });

    test('terminar la visita solo deja la mesa si el pedido era de la suya', () async {
      respond = (_) async => detail([], attention: openAttention.copyWith(restaurantId: 'otra'));
      await controller.open('atencion');
      controller.finishVisit();
      expect(fixture.diner.hasTable, isTrue);

      respond = (_) async => detail([], attention: openAttention.copyWith(status: AttentionStatus.closed));
      await controller.open('atencion');
      controller.finishVisit();
      expect(fixture.diner.hasTable, isFalse);
    });
  });
}
