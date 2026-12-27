import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/errors/app_errors.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/modules/orders/account_controller.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';

import 'account_test_support.dart';
import 'package:restaurant_fronted_mobile/modules/payments/types.dart';

void main() {
  late FakeAccountApi fake;
  late int autoClosed;

  setUp(() {
    fake = FakeAccountApi();
    autoClosed = 0;
  });

  Future<AccountController> open(List<OrderedProduct> products) async {
    final controller = AccountController(
      attention: openAttention,
      products: products,
      staffName: 'Ana',
      onAutoClosed: () async => autoClosed++,
      api: fake.api,
    );
    await controller.load();
    return controller;
  }

  test('parseAmount acepta coma y punto', () {
    expect(parseAmount('12,50'), 12.5);
    expect(parseAmount(' 12.5 '), 12.5);
    expect(parseAmount('1.2.3'), 0);
    expect(parseAmount(''), 0);
  });

  group('cobro', () {
    test('el saldo completo cierra la cuenta', () async {
      final controller = await open([orderedProduct('ceviche', 30), orderedProduct('agua', 5, status: OrderedProductStatus.rejected)]);

      await controller.registerPayment();

      expect(fake.requests.single.amount, 30);
      expect(fake.requests.single.processedByEmployeeName, 'Ana');
      expect(controller.account.remaining, 0);
      expect(fake.closed, 1);
      expect(autoClosed, 1);
      expect(controller.isActive, isFalse);
    });

    test('un monto parcial deja la cuenta abierta', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      controller
        ..setScope('amount')
        ..setAmount('12,50');

      expect(controller.remainingAfterCharge, 17.5);
      await controller.registerPayment();

      expect(controller.account.remaining, 17.5);
      expect(fake.closed, 0);
      expect(controller.scope, 'all');
      expect(controller.amountToCharge, 17.5);
    });

    test('por productos cobra solo los elegidos', () async {
      final controller = await open([orderedProduct('ceviche', 30), orderedProduct('lomo', 20)]);
      controller
        ..setScope('products')
        ..toggleProduct(controller.payableProducts.last);

      await controller.registerPayment();

      final allocation = fake.requests.single.allocations.single;
      expect((allocation.orderedProductId, allocation.amount), ('lomo', 20));
      expect(controller.payableProducts.single.product.id, 'ceviche');
    });

    test('un producto rechazado mientras se cobra sale del monto', () async {
      final controller = await open([orderedProduct('ceviche', 30), orderedProduct('lomo', 20)]);
      controller.setScope('products');
      controller.payableProducts.forEach(controller.toggleProduct);
      expect(controller.amountToCharge, 50);

      controller.update(openAttention, [orderedProduct('ceviche', 30), orderedProduct('lomo', 20, status: OrderedProductStatus.rejected)]);
      expect(controller.amountToCharge, 30);
    });

    test('no permite cobrar cero ni más que el saldo', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      controller
        ..setScope('amount')
        ..setAmount('30.01');
      expect(controller.exceedsBalance, isTrue);
      await controller.registerPayment();

      controller.setAmount('0');
      await controller.registerPayment();
      expect(fake.requests, isEmpty);
    });

    test('el efectivo no lleva número de operación', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      controller
        ..setExternalReference('123')
        ..setMethod(PaymentMethod.cash);
      await controller.registerPayment();
      expect(fake.requests.single.externalReference, isNull);
    });

    test('un pago por confirmar no salda la cuenta hasta marcarlo pagado', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      controller.setPendingConfirmation(true);
      await controller.registerPayment();
      expect(controller.account.remaining, 30);
      expect(fake.closed, 0);

      await controller.changePaymentStatus(controller.payments.single, PaymentStatus.paid);
      expect(fake.closed, 1);
    });
  });

  group('división', () {
    test('entre tres personas cobra exactamente el total', () async {
      final controller = await open([orderedProduct('ceviche', 100)]);

      for (final parts in [3, 2]) {
        controller
          ..setScope('amount')
          ..splitTotal(parts);
        await controller.registerPayment();
      }
      await controller.registerPayment();

      expect(fake.requests.map((request) => request.amount), [33.33, 33.34, 33.33]);
      expect(controller.account.paid, 100);
      expect(fake.closed, 1);
    });

    test('comparte un producto', () async {
      final controller = await open([orderedProduct('ceviche', 25)]);
      final item = controller.payableProducts.single;
      controller
        ..setScope('products')
        ..toggleProduct(item)
        ..splitProduct(item, 2);
      expect(controller.amountToCharge, 12.5);
    });
  });

  group('fallos', () {
    test('un reintento conserva el requestId y no duplica el cobro', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      fake
        ..createError = HttpError('Sin conexión', 0)
        ..fetchError = HttpError('Sin conexión', 0)
        ..loseResponse = true;
      await controller.registerPayment();
      expect(controller.error, contains('Sin conexión'));

      fake
        ..createError = null
        ..fetchError = null
        ..loseResponse = false;
      await controller.registerPayment();

      expect(fake.requests, hasLength(2));
      expect(fake.requests.first.requestId, fake.requests.last.requestId);
      expect(fake.stored, hasLength(1));
      expect(controller.error, isNull);
      expect(fake.closed, 1);
    });

    test('reconoce el cobro registrado aunque se pierda la respuesta', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      fake
        ..createError = HttpError('Sin conexión', 0)
        ..loseResponse = true;

      await controller.registerPayment();

      expect(controller.error, isNull);
      expect(controller.account.paid, 30);
      expect(fake.closed, 1);
    });

    test('avisa si el cobro registrado no es el que se pidió', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      controller
        ..setScope('amount')
        ..setAmount('20');
      fake
        ..createError = HttpError('Sin conexión', 0)
        ..fetchError = HttpError('Sin conexión', 0)
        ..loseResponse = true;
      await controller.registerPayment();

      fake
        ..createError = null
        ..fetchError = null
        ..loseResponse = false;
      controller.setAmount('10');
      await controller.registerPayment();

      expect(controller.account.paid, 20);
      expect(controller.error, contains('20.00 sí se había registrado'));
    });

    test('un rechazo muestra el motivo y conserva el formulario', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      controller
        ..setScope('amount')
        ..setAmount('10');
      fake.createError = BusinessRuleError('La atención ya está cerrada.');
      await controller.registerPayment();

      expect(controller.error, 'La atención ya está cerrada.');
      expect(controller.amountToCharge, 10);
    });

    test('si falla el cierre, el pago queda y se puede cerrar después', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      fake.closeError = HttpError('Error interno', 500);
      await controller.registerPayment();

      expect(controller.account.paid, 30);
      expect(controller.error, contains('El pago se registró'));
      expect(controller.canClose, isTrue);
      expect(autoClosed, 0);

      fake.closeError = null;
      expect(await controller.close(), isTrue);
      expect(controller.isActive, isFalse);
    });

    test('dos toques seguidos cobran una sola vez', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      await Future.wait([controller.registerPayment(), controller.registerPayment()]);
      expect(fake.requests, hasLength(1));
    });
  });

  group('cierre y cancelación', () {
    test('sin consumo se puede cerrar sin cargo', () async {
      final controller = await open([orderedProduct('ceviche', 30, status: OrderedProductStatus.rejected)]);
      expect(controller.canClose, isTrue);
      expect(controller.canRegisterPayment, isFalse);
    });

    test('con pagos ya no se puede cancelar', () async {
      final controller = await open([orderedProduct('ceviche', 30)]);
      expect(controller.canCancel, isTrue);
      controller
        ..setScope('amount')
        ..setAmount('10');
      await controller.registerPayment();
      expect(controller.canCancel, isFalse);
      expect(controller.canClose, isFalse);
    });
  });
}
