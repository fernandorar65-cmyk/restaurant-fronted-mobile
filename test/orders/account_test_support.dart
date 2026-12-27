import 'package:restaurant_fronted_mobile/modules/orders/account_controller.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/payments/types.dart';

const openAttention = Attention(
  id: 'atencion',
  restaurantId: 'sede',
  tableNumber: '5',
  status: AttentionStatus.open,
  openedAt: '2026-01-01T12:00:00Z',
);

OrderedProduct orderedProduct(String id, double price, {OrderedProductStatus status = OrderedProductStatus.delivered}) => OrderedProduct(
      id: id,
      attentionId: 'atencion',
      restaurantId: 'sede',
      productId: id,
      name: id,
      unitPrice: price,
      quantity: 1,
      subtotal: price,
      notes: '',
      status: status,
      requestedAt: '2026-01-01T12:00:00Z',
      batchId: 'b',
    );

/// API de cobros en memoria. Como el real, no repite un pago con el mismo `requestId`.
class FakeAccountApi {
  final List<Payment> stored = [];
  final List<CreatePaymentPayload> requests = [];
  int closed = 0;

  /// Fallos simulados; null = funciona.
  Object? createError;
  Object? fetchError;
  Object? closeError;

  /// El pago se guarda, pero la respuesta no llega.
  bool loseResponse = false;

  AccountApi get api => AccountApi(
        fetchPayments: (_) async {
          if (fetchError case final error?) throw error;
          return [...stored];
        },
        createPayment: _create,
        updatePaymentStatus: (payment, status) async {
          final updated = payment.copyWith(status: status);
          stored[stored.indexWhere((item) => item.id == payment.id)] = updated;
          return updated;
        },
        closeAttention: (attention, _) async {
          if (closeError case final error?) throw error;
          closed++;
          return attention.copyWith(status: AttentionStatus.closed);
        },
        cancelAttention: (attention, _, _) async => attention.copyWith(status: AttentionStatus.cancelled),
      );

  Future<Payment> _create(CreatePaymentPayload payload) async {
    requests.add(payload);

    final previous = stored.where((item) => item.requestId == payload.requestId).firstOrNull;
    if (previous != null) return previous;

    if (createError != null && !loseResponse) throw createError!;

    final payment = Payment(
      id: 'pago-${stored.length + 1}',
      attentionId: payload.attentionId,
      orderedProductIds: const [],
      allocations: payload.allocations,
      amount: payload.amount,
      method: payload.method,
      status: payload.status,
      payerName: payload.payerName,
      externalReference: payload.externalReference,
      createdAt: '2026-01-01T13:00:00Z',
      requestId: payload.requestId,
    );
    stored.insert(0, payment);

    if (loseResponse) throw createError!;
    return payment;
  }
}
