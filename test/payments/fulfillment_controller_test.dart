import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/payments/checkout.dart';
import 'package:restaurant_fronted_mobile/modules/payments/checkout_controller.dart' show GeoPoint;
import 'package:restaurant_fronted_mobile/modules/payments/fulfillment_controller.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import '../support/fake_backend.dart';
import 'fulfillment_test_support.dart';

void main() {
  late FulfillmentFixture fixture;

  setUp(() async {
    await resetStorage();
    fixture = FulfillmentFixture();
  });

  Future<FulfillmentController> load({Future<GeoPoint> Function()? readLocation}) async {
    late final FulfillmentController controller;
    await withFakeBackend(() async {
      controller = FulfillmentController(
        diner: fixture.diner,
        cart: fixture.cart,
        store: fixture.checkout,
        readLocation: readLocation ?? () async => (lat: -12.0, lng: -77.0),
      );
      while (controller.isLoading) {
        await Future<void>.delayed(Duration.zero);
      }
    });
    addTearDown(controller.dispose);
    return controller;
  }

  group('modalidad inicial', () {
    test('conserva la que se eligió en el carrito', () async {
      fixture.checkout.setMode(FulfillmentMode.delivery);
      final controller = await load();
      expect(controller.mode, FulfillmentMode.delivery);
    });

    test('la conserva también si la sede no carga, para el reintento', () async {
      fixture.checkout.setMode(FulfillmentMode.pickup);
      fixture.isOnline = false;
      final controller = await load();
      expect(controller.options, isNull);
      expect(controller.mode, FulfillmentMode.pickup);
    });

    test('si la sede ya no la ofrece, elige la única disponible', () async {
      fixture.checkout.setMode(FulfillmentMode.delivery);
      fixture.modes = ['PICKUP'];
      expect((await load()).mode, FulfillmentMode.pickup);
    });

    test('sin elección previa usa la mesa si hay código; si no, ninguna', () async {
      expect((await load()).mode, isNull);
      fixture.diner.setTableCode('sede', '12');
      expect((await load()).mode, FulfillmentMode.dineIn);
    });
  });

  test('el envío se suma solo en delivery', () async {
    final controller = await load();

    controller.selectMode(FulfillmentMode.pickup);
    expect((controller.subtotal, controller.deliveryFee, controller.total), (20, 0, 20));

    controller.selectMode(FulfillmentMode.delivery);
    expect((controller.subtotal, controller.deliveryFee, controller.total), (20, 5, 25));
    expect(controller.prepMinutes, 35);
  });

  test('no deja pagar por debajo del pedido mínimo y se actualiza al agregar platos', () async {
    final controller = await load();
    controller
      ..selectMode(FulfillmentMode.delivery)
      ..setName('Ana')
      ..setPhone('999 999 999')
      ..setAddress('Av. Siempre Viva 1');
    expect(controller.visibleError, isNull, reason: 'todavía no intentó continuar');

    expect(controller.validate(), isFalse);
    expect(controller.visibleError, 'El pedido no llega al mínimo para delivery.');

    fixture.cart.addItem(productId: 'lomo', name: 'Lomo', price: 10, quantity: 1);
    expect(controller.visibleError, isNull);
    expect(controller.validate(), isTrue);
  });

  test('el código de mesa se guarda al escribir y se borra al vaciarlo', () async {
    final controller = await load();
    controller.selectMode(FulfillmentMode.dineIn);
    expect(controller.validate(), isFalse);

    controller.setTableCode('T-04 ');
    expect((controller.tableCode, controller.validate()), ('T-04', true));

    controller.setTableCode('  ');
    expect(controller.tableCode, '');
  });

  group('ubicación', () {
    test('se guarda en el borrador', () async {
      final controller = await load();
      await controller.shareLocation();
      expect((fixture.checkout.delivery.lat, fixture.checkout.delivery.lng), (-12.0, -77.0));
      expect((controller.isLocating, controller.locationError), (false, null));
    });

    test('si falla se avisa y se puede reintentar', () async {
      var allowed = false;
      final controller = await load(readLocation: () async => allowed ? (lat: 1.0, lng: 2.0) : throw Exception('denegado'));

      await controller.shareLocation();
      expect(controller.locationError, 'No pudimos obtener tu ubicación.');
      expect(fixture.checkout.delivery.lat, isNull);

      allowed = true;
      await controller.shareLocation();
      expect(controller.locationError, isNull);
      expect(fixture.checkout.delivery.lat, 1);
    });
  });
}
