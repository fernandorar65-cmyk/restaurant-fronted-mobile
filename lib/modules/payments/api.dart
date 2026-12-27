import '../../core/http/http_client.dart';
import '../../core/utils/json.dart';
import '../../core/utils/time.dart';
import '../../widgets/base/status_badge.dart' show StatusTone;
import 'types.dart';

bool _isIdLike(Object? value) => value is String || value is num;

bool _isPayment(Object? value) {
  if (value is! Map) {
    return false;
  }

  final payerName = value['payerName'];
  final processedBy = value['processedByEmployeeName'];
  final externalReference = value['externalReference'];

  return _isIdLike(value['id']) &&
      _isIdLike(value['attentionId']) &&
      value['amount'] is num &&
      asEnumOrNull(PaymentMethod.values, value['method']) != null &&
      asEnumOrNull(PaymentStatus.values, value['status']) != null &&
      (payerName == null || payerName is String) &&
      (processedBy == null || processedBy is String) &&
      (externalReference == null || externalReference is String) &&
      value['createdAt'] is String;
}

Payment _toPayment(Object? value) => Payment.fromJson(asMap(value));

Future<List<Payment>> _fetchPayments([Map<String, Object>? where]) async {
  final payload = await http(where == null ? '/payments' : '/payments?${whereQuery(where)}');

  if (payload is! List) {
    return [];
  }

  return payload.where(_isPayment).map(_toPayment).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

Future<List<Payment>> fetchAllPayments() => _fetchPayments();

Future<List<Payment>> fetchPaymentsByAttention(String attentionId) => _fetchPayments({'attentionId': attentionId});

/// Pagos de varias atenciones en una sola consulta.
Future<List<Payment>> fetchPaymentsByAttentions(List<String> attentionIds) async =>
    attentionIds.isEmpty ? [] : _fetchPayments({'attentionId': attentionIds});

/// Pago registrado con ese `requestId`, si ya existe.
Future<Payment?> fetchPaymentByRequestId(String requestId) async {
  final payload = await http('/payments?requestId=${encodeQuery(requestId)}');
  return payload is List ? payload.where(_isPayment).map(_toPayment).firstOrNull : null;
}

/// Guarda el pago sin validar el saldo: para cobrar una cuenta, usar `createPayment` de `orders/account_api.dart`.
Future<Payment> insertPayment(CreatePaymentPayload draft, {required double amount}) async {
  final payload = await http('/payments', method: 'POST', body: {
    ...draft.toJson(),
    'amount': amount,
    'orderedProductIds': draft.allocations.map((item) => item.orderedProductId).toList(),
    'createdAt': nowIso(),
  });

  if (!_isPayment(payload)) {
    throw HttpError('No se pudo registrar el pago.', 500);
  }

  return _toPayment(payload);
}

/// Cambia el estado sin validar el saldo: usar `updatePaymentStatus` de `orders/account_api.dart`.
Future<Payment> patchPaymentStatus(String paymentId, PaymentStatus status) async {
  final payload = await http('/payments/$paymentId', method: 'PATCH', body: {'status': status.value});

  if (!_isPayment(payload)) {
    throw HttpError('No se pudo actualizar el pago.', 500);
  }

  return _toPayment(payload);
}

const Map<PaymentStatus, List<PaymentStatus>> _paymentTransitions = {
  PaymentStatus.pending: [PaymentStatus.processing, PaymentStatus.paid, PaymentStatus.failed, PaymentStatus.cancelled],
  PaymentStatus.processing: [PaymentStatus.paid, PaymentStatus.failed, PaymentStatus.cancelled],
  PaymentStatus.paid: [PaymentStatus.refunded],
  PaymentStatus.failed: [],
  PaymentStatus.cancelled: [],
  PaymentStatus.refunded: [],
};

List<PaymentStatus> nextPaymentStatuses(PaymentStatus status) => _paymentTransitions[status] ?? const [];

const Map<PaymentMethod, String> paymentMethodLabel = {
  PaymentMethod.cash: 'Efectivo',
  PaymentMethod.card: 'Tarjeta',
  PaymentMethod.transfer: 'Transferencia',
  PaymentMethod.yape: 'Yape',
  PaymentMethod.plin: 'Plin',
  PaymentMethod.other: 'Otro',
};

const Map<PaymentStatus, String> paymentStatusLabel = {
  PaymentStatus.pending: 'Pendiente',
  PaymentStatus.processing: 'Procesando',
  PaymentStatus.paid: 'Pagado',
  PaymentStatus.failed: 'Fallido',
  PaymentStatus.cancelled: 'Cancelado',
  PaymentStatus.refunded: 'Reembolsado',
};

const Map<PaymentStatus, String> paymentStatusBadgeClass = {
  PaymentStatus.pending: 'bg-secondary-container text-on-secondary-container',
  PaymentStatus.processing: 'bg-primary-fixed text-on-primary-fixed',
  PaymentStatus.paid: 'bg-success-container text-on-success-container',
  PaymentStatus.failed: 'bg-error-container text-on-error-container',
  PaymentStatus.cancelled: 'bg-surface-container-high text-on-surface-variant',
  PaymentStatus.refunded: 'bg-tertiary-fixed text-on-tertiary-container',
};

const Map<PaymentStatus, StatusTone> paymentStatusTone = {
  PaymentStatus.pending: 'warning',
  PaymentStatus.processing: 'info',
  PaymentStatus.paid: 'success',
  PaymentStatus.failed: 'danger',
  PaymentStatus.cancelled: 'muted',
  PaymentStatus.refunded: 'neutral',
};
