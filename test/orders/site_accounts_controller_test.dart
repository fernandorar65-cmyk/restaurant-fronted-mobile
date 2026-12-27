import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/orders/site_accounts_controller.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/payments/types.dart';

import 'site_test_support.dart';

Payment _payment(String attentionId, double amount) => Payment(
      id: 'pago-$attentionId',
      attentionId: attentionId,
      orderedProductIds: const [],
      allocations: const [],
      amount: amount,
      method: PaymentMethod.cash,
      status: PaymentStatus.paid,
      payerName: null,
      externalReference: null,
      createdAt: '2026-01-01T13:00:00Z',
      requestId: 'r-$attentionId',
    );

StatusHistoryEntry _request(String attentionId, String at) =>
    StatusHistoryEntry(id: 'h$attentionId', entityType: 'attention', entityId: attentionId, toStatus: 'account-requested', changedAt: at);

void main() {
  late List<AttentionWithProducts> attentions;
  Object? fetchError;

  SiteAccountsController create({List<Payment> payments = const [], List<StatusHistoryEntry> requests = const []}) =>
      SiteAccountsController(
        api: SiteAccountsApi(
          fetchAttentions: (_) async => fetchError != null ? throw fetchError! : attentions,
          fetchPayments: () async => payments,
          fetchAccountRequests: () async => requests,
        ),
      );

  setUp(() {
    fetchError = null;
    attentions = [
      siteAttention('cerrada-vieja', table: '1', status: AttentionStatus.closed, closedAt: '2026-01-01T14:00:00Z'),
      siteAttention('abierta', table: '2', products: [siteProduct('p1', price: 30)]),
      siteAttention('pidio-despues', table: '3', status: AttentionStatus.accountRequested, guestName: 'Lucía'),
      siteAttention('pidio-antes', table: '4', status: AttentionStatus.accountRequested, products: [siteProduct('p2', price: 20)]),
      siteAttention('cerrada-nueva', table: '12', status: AttentionStatus.closed, closedAt: '2026-01-01T15:00:00Z', products: [siteProduct('p3', price: 99)]),
    ];
  });

  List<String> ids(SiteAccountsController controller) => controller.pageRows.map((row) => row.attention.id).toList();

  test('ordena: pidieron la cuenta, abiertas y cerradas recientes', () async {
    final controller = create(requests: [_request('pidio-despues', '2026-01-01T13:30:00Z'), _request('pidio-antes', '2026-01-01T13:00:00Z')]);
    await controller.load('sede');
    controller.filter = 'all';

    expect(ids(controller), ['pidio-antes', 'pidio-despues', 'abierta', 'cerrada-nueva', 'cerrada-vieja']);
    expect(controller.pageRows.first.requestedAt, '2026-01-01T13:00:00Z');
  });

  test('el pendiente por cobrar descuenta lo pagado y no cuenta las cerradas', () async {
    final controller = create(payments: [_payment('abierta', 12), _payment('otra-sede', 500)]);
    await controller.load('sede');

    expect(controller.openTotal, 38);
  });

  test('filtra, cuenta y busca por mesa o cliente', () async {
    final controller = create();
    await controller.load('sede');

    expect(siteAccountFilters.map(controller.countOf), [3, 2, 2, 5]);
    controller.filter = 'closed';
    expect(ids(controller), ['cerrada-nueva', 'cerrada-vieja']);

    controller.filter = 'all';
    controller.search = '  MESA 12 ';
    expect(ids(controller), ['cerrada-nueva']);
    controller.search = 'lucía';
    expect(ids(controller), ['pidio-despues']);
  });

  test('si la lista se acorta, muestra la última página que existe', () async {
    attentions = [for (var i = 0; i < 20; i++) siteAttention('a$i', table: '$i')];
    final controller = create();
    await controller.load('sede');
    controller.page = 2;
    expect(controller.pageRows, hasLength(5));

    await controller.reload(latest: attentions.take(3).toList());

    expect(controller.page, 1);
    expect(controller.pageRows, hasLength(3));
  });

  test('el error de actualización se quita cuando vuelve a funcionar', () async {
    final controller = create();
    await controller.load('sede');

    fetchError = Exception('sin conexión');
    await controller.reload();
    expect(controller.error, 'No se pudieron actualizar las cuentas.');
    expect(controller.pageRows, isNotEmpty);

    fetchError = null;
    await controller.reload();
    expect(controller.error, isNull);
  });

  test('una petición lenta que falla no muestra un error si ya hay datos más recientes', () async {
    final slow = Completer<List<AttentionWithProducts>>();
    var requests = 0;
    final controller = SiteAccountsController(
      api: SiteAccountsApi(
        fetchAttentions: (_) => ++requests == 1 ? Future.value(attentions) : slow.future,
        fetchPayments: () async => [],
        fetchAccountRequests: () async => [],
      ),
    );
    await controller.load('sede');

    final reloading = controller.reload();
    await controller.reload(latest: attentions);
    slow.completeError(Exception('tarde'));
    await reloading;

    expect(controller.error, isNull);
  });
}
