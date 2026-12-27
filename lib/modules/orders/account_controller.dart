import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../core/utils/money.dart';
import '../../core/utils/time.dart';
import 'account.dart';
import '../payments/api.dart' as payments_api;
import '../payments/types.dart';
import 'account_api.dart' as account_api;
import 'api.dart' as orders_api;
import 'types.dart';

/// 'all' | 'amount' | 'products'
typedef PaymentScope = String;

/// Operaciones del API que usa la cuenta; se reemplazan en las pruebas.
class AccountApi {
  const AccountApi({
    this.fetchPayments = payments_api.fetchPaymentsByAttention,
    this.createPayment = account_api.createPayment,
    this.updatePaymentStatus = account_api.updatePaymentStatus,
    this.closeAttention = orders_api.closeAttention,
    this.cancelAttention = orders_api.cancelAttention,
  });

  final Future<List<Payment>> Function(String attentionId) fetchPayments;
  final Future<Payment> Function(CreatePaymentPayload payload) createPayment;
  final Future<Payment> Function(Payment payment, PaymentStatus status) updatePaymentStatus;
  final Future<Attention> Function(Attention attention, String? staffName) closeAttention;
  final Future<Attention> Function(Attention attention, String? staffName, String reason) cancelAttention;
}

/// Cuenta de una mesa: saldo, borrador del cobro, pagos registrados y cierre o cancelación.
class AccountController extends ChangeNotifier {
  AccountController({
    required this._attention,
    required this._products,
    required this.staffName,
    required this.onAutoClosed,
    this._api = const AccountApi(),
  });

  final String? staffName;

  /// La cuenta quedó saldada y se cerró sola tras un pago.
  final Future<void> Function() onAutoClosed;
  final AccountApi _api;

  Attention _attention;
  List<OrderedProduct> _products;
  List<Payment> _payments = const [];
  bool _disposed = false;

  bool isLoadingPayments = true;
  bool isBusy = false;
  String? error;

  PaymentScope scope = 'all';
  PaymentMethod method = PaymentMethod.card;
  bool isPendingConfirmation = false;
  String amountText = '';
  String payerName = '';
  String externalReference = '';

  /// Texto del monto de cada producto elegido.
  final Map<String, String> _allocations = {};

  /// Se conserva hasta que el cobro se registra: ningún reintento puede cobrar dos veces.
  String _requestId = createId('pay');

  Attention get attention => _attention;

  List<Payment> get payments => _payments;

  AccountSummary get account => computeAccount(_products, _payments);

  List<OrderedProduct> get discardedProducts =>
      _products.where((product) => product.status == OrderedProductStatus.rejected || product.status == OrderedProductStatus.cancelled).toList();

  List<ProductBalance> get payableProducts => account.products.where((item) => item.pending > moneyEpsilon).toList();

  bool get isActive => orders_api.isAttentionActive(_attention);

  bool get isSettled => account.remaining <= moneyEpsilon;

  bool get canRegisterPayment => isActive && !isSettled;

  /// Sin saldo pendiente: no hubo consumo o el cierre automático falló.
  bool get canClose => isActive && isSettled && !isLoadingPayments;

  bool get canCancel => isActive && account.paid == 0;

  bool get needsReference => method != PaymentMethod.cash;

  List<PaymentAllocation> get _paymentAllocations => [
        for (final item in payableProducts)
          if (_allocations[item.product.id] case final text? when parseAmount(text) > 0)
            PaymentAllocation(orderedProductId: item.product.id, amount: parseAmount(text)),
      ];

  double get amountToCharge => switch (scope) {
        'products' => roundMoney(_paymentAllocations.fold<double>(0, (sum, item) => sum + item.amount)),
        'amount' => parseAmount(amountText),
        _ => account.remaining,
      };

  bool get exceedsBalance => amountToCharge > account.remaining + moneyEpsilon;

  double get remainingAfterCharge => roundMoney(account.remaining - amountToCharge);

  bool get canCharge => canRegisterPayment && !isBusy && amountToCharge > 0 && !exceedsBalance;

  /// Monto escrito para un producto; null si no está elegido.
  String? allocationOf(String productId) => _allocations[productId];

  /// Datos nuevos de la lista viva. No notifica: lo llama la vista mientras se reconstruye.
  void update(Attention attention, List<OrderedProduct> products) {
    _attention = attention;
    _products = products;
  }

  Future<void> load() async {
    try {
      _payments = await _api.fetchPayments(_attention.id);
      _resetAmounts();
    } catch (caught) {
      error = errorMessage(caught, 'No se pudieron cargar los pagos.');
      _resetAmounts();
    } finally {
      isLoadingPayments = false;
      notifyListeners();
    }
  }

  void setScope(PaymentScope next) {
    scope = next;
    _resetAmounts();
    notifyListeners();
  }

  void setAmount(String text) {
    amountText = text;
    notifyListeners();
  }

  void splitTotal(int parts) => setAmount(_share(account.remaining, parts));

  void toggleProduct(ProductBalance item) {
    if (_allocations.remove(item.product.id) == null) {
      _allocations[item.product.id] = _amountText(item.pending);
    }
    notifyListeners();
  }

  void setAllocation(String productId, String text) {
    if (!_allocations.containsKey(productId)) return;
    _allocations[productId] = text;
    notifyListeners();
  }

  void splitProduct(ProductBalance item, int parts) => setAllocation(item.product.id, _share(item.pending, parts));

  void setMethod(PaymentMethod next) {
    method = next;
    notifyListeners();
  }

  void setPendingConfirmation(bool value) {
    isPendingConfirmation = value;
    notifyListeners();
  }

  void setPayerName(String value) => payerName = value;

  void setExternalReference(String value) => externalReference = value;

  Future<void> registerPayment() async {
    if (!canCharge) return;
    final payload = _paymentPayload();

    await _run('No se pudo registrar el pago.', () async {
      final payment = await _createOrRecover(payload);
      _replacePayment(payment);
      _resetForm();

      if (_differs(payment, payload)) {
        error = 'Un cobro anterior de ${_amountText(payment.amount)} sí se había registrado y no se cobró de nuevo. '
            'Revisa el historial antes de seguir.';
      }

      await _closeIfSettled();
    });
  }

  Future<void> changePaymentStatus(Payment payment, PaymentStatus status) =>
      _run('No se pudo actualizar el pago.', () async {
        _replacePayment(await _api.updatePaymentStatus(payment, status));
        await _closeIfSettled();
      });

  /// Devuelve true si la atención quedó cerrada.
  Future<bool> close() => _run('No se pudo cerrar la atención.', () async {
        _attention = await _api.closeAttention(_attention, staffName);
      });

  /// Devuelve true si la atención quedó cancelada.
  Future<bool> cancel(String reason) => _run('No se pudo cancelar la atención.', () async {
        _attention = await _api.cancelAttention(_attention, staffName, reason);
      });

  Future<bool> _run(String fallback, Future<void> Function() action) async {
    if (isBusy) return false;

    isBusy = true;
    error = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (caught) {
      error = errorMessage(caught, fallback);
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  CreatePaymentPayload _paymentPayload() => CreatePaymentPayload(
        attentionId: _attention.id,
        allocations: scope == 'products' ? _paymentAllocations : const [],
        amount: amountToCharge,
        method: method,
        status: isPendingConfirmation ? PaymentStatus.pending : PaymentStatus.paid,
        payerName: _textOrNull(payerName),
        processedByEmployeeName: staffName,
        externalReference: needsReference ? _textOrNull(externalReference) : null,
        requestId: _requestId,
      );

  /// Ante un fallo relee los pagos: el cobro pudo registrarse aunque la respuesta no llegara.
  Future<Payment> _createOrRecover(CreatePaymentPayload payload) async {
    try {
      return await _api.createPayment(payload);
    } catch (_) {
      final registered = await _findRegistered(payload.requestId);
      if (registered == null) rethrow;
      return registered;
    }
  }

  Future<Payment?> _findRegistered(String requestId) async {
    try {
      _payments = await _api.fetchPayments(_attention.id);
      return _payments.where((payment) => payment.requestId == requestId).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  bool _differs(Payment payment, CreatePaymentPayload payload) =>
      (payment.amount - payload.amount).abs() > moneyEpsilon ||
      payment.method != payload.method ||
      payment.status != payload.status;

  Future<void> _closeIfSettled() async {
    if (!canClose || account.total == 0) return;

    try {
      _attention = await _api.closeAttention(_attention, staffName);
    } catch (caught) {
      error = 'El pago se registró, pero la cuenta sigue abierta. ${errorMessage(caught, 'Vuelve a intentar cerrarla.')}';
      return;
    }

    await onAutoClosed();
  }

  void _replacePayment(Payment payment) {
    final exists = _payments.any((item) => item.id == payment.id);
    _payments = exists
        ? [for (final item in _payments) item.id == payment.id ? payment : item]
        : [payment, ..._payments];
  }

  void _resetAmounts() {
    _allocations.clear();
    amountText = _amountText(account.remaining);
  }

  void _resetForm() {
    scope = 'all';
    isPendingConfirmation = false;
    payerName = '';
    externalReference = '';
    _requestId = createId('pay');
    _resetAmounts();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Monto escrito por el usuario, con coma o punto decimal. Lo que no es un número vale 0.
double parseAmount(String text) => roundMoney(double.tryParse(text.trim().replaceAll(',', '.')) ?? 0);

String _amountText(double value) => value.toStringAsFixed(2);

String _share(double amount, int parts) => _amountText(roundMoney(amount / parts));

String? _textOrNull(String text) => text.trim().isEmpty ? null : text.trim();
