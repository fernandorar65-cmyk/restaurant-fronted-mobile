import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/errors/app_errors.dart';
import 'package:restaurant_fronted_mobile/modules/orders/customer_account_controller.dart';

import 'customer_account_test_support.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';

void main() {
  late FakeCustomerAccount fake;
  late CustomerAccountController controller;

  setUp(() {
    fake = FakeCustomerAccount();
    controller = CustomerAccountController(defaultCurrency: 'EUR', api: fake.api);
  });

  test('el saldo excluye lo rechazado y los pagos fallidos, en la moneda de la sede', () async {
    expect(controller.currency, 'EUR');
    await controller.open('atencion');

    final account = controller.account;
    expect((account.total, account.paid, account.remaining), (50, 20, 30));
    expect(controller.discardedProducts.single.name, 'Flan');
    expect((controller.currency, controller.timezone), ('PEN', 'America/Lima'));
  });

  test('un fallo al actualizar conserva la última cuenta', () async {
    await controller.open('atencion');
    fake.loadError = Exception('sin conexión');
    await controller.load();

    expect(controller.hasConnectionError, isFalse);
    expect(controller.account.remaining, 30);
  });

  test('si otra cuenta no carga, no se muestran los importes de la anterior', () async {
    await controller.open('atencion');
    fake.loadError = Exception('sin conexión');
    await controller.open('otra');

    expect(controller.attention, isNull);
    expect(controller.hasConnectionError, isTrue);
    expect(controller.account.total, 0);
  });

  test('pedir la cuenta avisa una sola vez aunque se repita', () async {
    await controller.open('atencion');

    final results = await Future.wait([controller.requestBill(), controller.requestBill()]);

    expect(results, [true, false]);
    expect(fake.billRequests, 1);
    expect(controller.attention?.status, AttentionStatus.accountRequested);
  });

  test('si falla la solicitud se explica y se puede reintentar', () async {
    await controller.open('atencion');
    fake.billError = BusinessRuleError('Esta atención ya fue cerrada.');
    expect(await controller.requestBill(), isFalse);
    expect((controller.requestError, controller.isRequesting), ('Esta atención ya fue cerrada.', false));

    fake.billError = null;
    expect(await controller.requestBill(), isTrue);
    expect(controller.requestError, isNull);
  });

  test('una consulta iniciada antes de pedir la cuenta no la muestra otra vez como abierta', () async {
    await controller.open('atencion');
    final gate = Completer<void>();
    fake.onFetch = () => gate.future;

    final polling = controller.load();
    await controller.requestBill();
    gate.complete();
    await polling;

    expect(controller.attention?.status, AttentionStatus.accountRequested);
  });

  test('una atención cerrada ya no se consulta', () async {
    fake.attention = fake.attention!.copyWith(status: AttentionStatus.closed);
    await controller.open('atencion');
    expect(controller.isFinished, isTrue);
  });
}
