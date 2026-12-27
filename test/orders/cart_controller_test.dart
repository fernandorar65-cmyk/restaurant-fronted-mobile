import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/modules/orders/cart_controller.dart';
import 'package:restaurant_fronted_mobile/stores/cart_store.dart';

import 'cart_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CartFixture fixture;
  late CartController controller;

  setUp(() async {
    await resetStorage();
    fixture = CartFixture()..seatAtTable();
    controller = fixture.controller();
  });

  Future<void> loseConnection() async => throw HttpError('Sin conexión', 0);

  group('revisión contra la carta', () {
    test('un producto agotado impide el envío y se puede quitar', () async {
      fixture.menu = [menuProduct('ceviche', isAvailable: false), menuProduct('lomo')];
      fixture
        ..add('ceviche')
        ..add('lomo');

      await controller.submitOrder();

      expect(fixture.submitted, isEmpty);
      expect(controller.issues.single.kind, 'unavailable');
      expect(controller.isLocked, isFalse);

      controller.removeUnavailable();
      expect(controller.issues, isEmpty);
      expect(fixture.cart.items.single.productId, 'lomo');
    });

    test('un precio distinto impide el envío hasta aceptarlo', () async {
      fixture.menu = [menuProduct('ceviche', price: 12)];
      fixture.add('ceviche');

      await controller.submitOrder();
      expect(fixture.submitted, isEmpty);
      expect(controller.issues.single.currentPrice, 12);

      controller.acceptNewPrices();
      expect(fixture.cart.subtotal, 12);

      await controller.submitOrder();
      expect(fixture.submitted, hasLength(1));
    });

    test('el paso al pago también revisa la carta', () async {
      fixture.add('ceviche');
      expect(await controller.reviewForCheckout(), isTrue);

      fixture.menu = [];
      expect(await controller.reviewForCheckout(), isFalse);
      expect(controller.issues.single.kind, 'missing');
    });
  });

  group('envío', () {
    test('un envío correcto vacía el carrito y guarda la atención', () async {
      fixture.add('ceviche', quantity: 2);

      await controller.submitOrder();

      expect(fixture.cart.items, isEmpty);
      expect(fixture.cart.pendingOrder, isNull);
      expect(fixture.diner.attentionId, 'atencion');
      expect(controller.sent, (attentionId: 'atencion', count: 2));
    });

    test('dos toques seguidos envían una sola vez', () async {
      fixture.add('ceviche');
      await Future.wait([controller.submitOrder(), controller.submitOrder()]);
      expect(fixture.submitted, hasLength(1));
    });

    test('las notas generales van con el primer producto', () async {
      fixture
        ..add('ceviche')
        ..add('lomo');
      fixture.cart.setNotes('ceviche', 'Sin ají');
      fixture.cart.setOrderNotes('Bebidas primero');

      await controller.submitOrder();

      expect(fixture.submitted.single.lines.map((line) => line.customerNote), ['Sin ají · Bebidas primero', '']);
    });

    test('avisa si las notas superan el límite del API', () async {
      fixture.add('ceviche');
      fixture.cart.setNotes('ceviche', 'a' * 501);

      await controller.submitOrder();

      expect(fixture.submitted, isEmpty);
      expect(controller.submitError, contains('muy largas'));
      expect(controller.isLocked, isFalse);
    });
  });

  group('envío sin confirmar', () {
    test('el reintento repite el mismo id y los mismos productos', () async {
      fixture.add('ceviche');
      fixture.onSubmit = loseConnection;
      await controller.submitOrder();

      expect(controller.hasUnconfirmedOrder, isTrue);
      expect(fixture.cart.items, hasLength(1));

      fixture.onSubmit = () async {};
      await controller.submitOrder();

      expect(fixture.submitted.map((order) => order.requestId), ['request-1', 'request-1']);
      expect(fixture.cart.items, isEmpty);
      expect(controller.isLocked, isFalse);
    });

    test('se conserva al cerrar y volver a abrir la app', () async {
      fixture.add('ceviche');
      fixture.onSubmit = loseConnection;
      await controller.submitOrder();

      final restored = CartStore();

      expect(restored.pendingOrder!.requestId, 'request-1');
      expect(restored.pendingOrder!.qrToken, 'qr-5');
      expect(restored.pendingOrder!.lines.single.productId, 'ceviche');
    });

    test('se guarda antes de tener respuesta', () async {
      final response = Completer<void>();
      fixture.add('ceviche');
      fixture.onSubmit = () => response.future;

      final submission = controller.submitOrder();
      await pumpEventQueue();
      expect(CartStore().pendingOrder!.requestId, 'request-1');

      response.complete();
      await submission;
      expect(CartStore().pendingOrder, isNull);
    });

    test('lo agregado después no entra en el reintento y queda en el carrito', () async {
      fixture.add('ceviche');
      fixture.onSubmit = loseConnection;
      await controller.submitOrder();

      fixture
        ..add('ceviche')
        ..add('lomo');
      fixture.onSubmit = () async {};
      await controller.submitOrder();

      expect(fixture.submitted.last.lines.single.quantity, 1);
      expect({for (final item in fixture.cart.items) item.productId: item.quantity}, {'ceviche': 1, 'lomo': 1});
    });

    test('un rechazo del servidor permite editar y usa otro id', () async {
      fixture.add('ceviche');
      fixture.onSubmit = () async => throw HttpError('La sede está cerrada', 422);
      await controller.submitOrder();

      expect(controller.isLocked, isFalse);
      expect(controller.submitError, 'La sede está cerrada');

      fixture.onSubmit = () async {};
      await controller.submitOrder();
      expect(fixture.submitted.last.requestId, 'request-2');
    });

    test('un error interno del servidor no se toma como rechazo', () async {
      fixture.add('ceviche');
      fixture.onSubmit = () async => throw HttpError('Error', 500);
      await controller.submitOrder();
      expect(controller.hasUnconfirmedOrder, isTrue);
    });

    test('modificar el pedido lo desbloquea', () async {
      fixture.add('ceviche');
      fixture.onSubmit = loseConnection;
      await controller.submitOrder();

      controller.editUnconfirmedOrder();

      expect(controller.isLocked, isFalse);
      expect(controller.submitError, isNull);
      expect(fixture.cart.items, hasLength(1));
    });

    test('no se reintenta en otra mesa', () async {
      fixture.add('ceviche');
      fixture.onSubmit = loseConnection;
      await controller.submitOrder();

      fixture.diner.setQrToken('qr-6');
      expect(controller.hasUnconfirmedOrder, isFalse);

      fixture.onSubmit = () async {};
      await controller.submitOrder();
      expect(fixture.submitted.last.requestId, 'request-2');
      expect(fixture.submitted.last.qrToken, 'qr-6');
    });

    test('cambiar de sede lo descarta', () async {
      fixture.add('ceviche');
      fixture.onSubmit = loseConnection;
      await controller.submitOrder();

      fixture.cart.ensureRestaurant('otra');
      expect(fixture.cart.pendingOrder, isNull);
    });
  });
}
