import '../../core/errors/app_errors.dart';
import '../../core/utils/money.dart';
import '../payments/api.dart';
import '../payments/types.dart';
import 'account.dart';
import 'api.dart';
import 'types.dart';

/// Reglas para cobrar la cuenta de una atención.

Future<(List<OrderedProduct>, List<Payment>)> _fetchAccountData(String attentionId) async {
  final productsRequest = fetchOrderedProductsByAttention(attentionId);
  final paymentsRequest = fetchPaymentsByAttention(attentionId);
  // `Future.wait` relanza el error original, que `errorMessage` sabe reconocer.
  await Future.wait<Object?>([productsRequest, paymentsRequest]);
  return (await productsRequest, await paymentsRequest);
}

/// Registra un pago validando contra el estado actual en el servidor:
/// no supera el saldo pendiente, ni lo pendiente de cada producto asignado,
/// y un reintento con el mismo `requestId` no duplica el pago.
Future<Payment> createPayment(CreatePaymentPayload draft) async {
  final existing = await fetchPaymentByRequestId(draft.requestId);
  if (existing != null) return existing;

  final amount = roundMoney(draft.amount);

  if (amount <= 0) {
    throw BusinessRuleError('El monto debe ser mayor que cero.');
  }

  final attention = await fetchAttentionById(draft.attentionId);

  if (attention == null || !isAttentionActive(attention)) {
    throw BusinessRuleError('La atención ya está cerrada o cancelada.');
  }

  final (products, payments) = await _fetchAccountData(draft.attentionId);
  final account = computeAccount(products, payments);

  if (draft.status == PaymentStatus.paid && amount > account.remaining + moneyEpsilon) {
    throw BusinessRuleError('El monto supera el saldo pendiente de la cuenta.');
  }

  var allocated = 0.0;

  for (final allocation in draft.allocations) {
    final matches = account.products.where((item) => item.product.id == allocation.orderedProductId);

    if (matches.isEmpty) {
      throw BusinessRuleError('Uno de los productos no se puede cobrar (rechazado o cancelado).');
    }

    final balance = matches.first;

    if (allocation.amount > balance.pending + moneyEpsilon) {
      throw BusinessRuleError('No se puede asignar a "${balance.product.name}" más de lo que tiene pendiente.');
    }

    allocated += allocation.amount;
  }

  if (draft.allocations.isNotEmpty && (roundMoney(allocated) - amount).abs() > moneyEpsilon) {
    throw BusinessRuleError('La suma asignada a los productos no coincide con el monto del pago.');
  }

  return insertPayment(draft, amount: amount);
}

/// Cambia el estado de un pago. Marcarlo como pagado no puede superar el saldo pendiente.
Future<Payment> updatePaymentStatus(Payment payment, PaymentStatus status) async {
  if (!nextPaymentStatuses(payment.status).contains(status)) {
    throw BusinessRuleError('Ese cambio de estado del pago no está permitido.');
  }

  if (status == PaymentStatus.paid) {
    final (products, payments) = await _fetchAccountData(payment.attentionId);

    if (payment.amount > computeAccount(products, payments).remaining + moneyEpsilon) {
      throw BusinessRuleError('Confirmar este pago superaría el saldo pendiente.');
    }
  }

  return patchPaymentStatus(payment.id, status);
}
