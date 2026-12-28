import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import 'api.dart' as orders_api;
import 'types.dart';
import '../restaurants/api.dart' as restaurants_api;
import '../restaurants/types.dart';
import 'account.dart';
import '../payments/api.dart' as payments_api;
import '../payments/types.dart';

/// Operaciones del API que usa la cuenta del comensal; se reemplazan en las pruebas.
class CustomerAccountApi {
  const CustomerAccountApi({
    this.fetchAttention = orders_api.fetchAttentionById,
    this.fetchProducts = orders_api.fetchOrderedProductsByAttention,
    this.fetchPayments = payments_api.fetchPaymentsByAttention,
    this.fetchSite = restaurants_api.fetchRestaurantById,
    this.requestBill = orders_api.requestAccount,
  });

  final Future<Attention?> Function(String attentionId) fetchAttention;
  final Future<List<OrderedProduct>> Function(String attentionId) fetchProducts;
  final Future<List<Payment>> Function(String attentionId) fetchPayments;
  final Future<RestaurantSite?> Function(String restaurantId) fetchSite;
  final Future<Attention> Function(Attention attention) requestBill;
}

/// Cuenta que ve el comensal: saldo, consumo, pagos y solicitud de la cuenta.
class CustomerAccountController extends ChangeNotifier {
  CustomerAccountController({required this._defaultCurrency, this._api = const CustomerAccountApi()});

  /// Moneda mientras no se conoce la de la sede.
  final String _defaultCurrency;
  final CustomerAccountApi _api;

  String? _attentionId;
  Attention? _attention;
  List<OrderedProduct> _products = const [];
  List<Payment> _payments = const [];
  RestaurantSite? _site;
  bool _siteLoaded = false;
  bool _disposed = false;

  /// Solicitudes de cuenta completadas: una consulta anterior ya no refleja el estado.
  int _requests = 0;

  bool isLoading = true;
  bool hasConnectionError = false;
  bool isRequesting = false;
  String? requestError;

  Attention? get attention => _attention;

  List<Payment> get payments => _payments;

  AccountSummary get account => computeAccount(_products, _payments);

  /// Todo lo pedido ya está pagado: no hay cuenta que solicitar.
  bool get isSettled => account.total > 0 && account.remaining <= 0;

  List<OrderedProduct> get discardedProducts =>
      _products.where((product) => product.status == OrderedProductStatus.rejected || product.status == OrderedProductStatus.cancelled).toList();

  String get currency => _site?.currency ?? _defaultCurrency;

  String? get timezone => _site?.timezone;

  /// La atención terminó: ya no hay cambios que consultar.
  bool get isFinished => _attention != null && !orders_api.isAttentionActive(_attention!);

  /// Muestra la cuenta de [attentionId]. No avisa de inmediato: se puede llamar al construir la vista.
  Future<void> open(String attentionId) {
    _attentionId = attentionId;
    _attention = null;
    _products = const [];
    _payments = const [];
    _site = null;
    _siteLoaded = false;
    isLoading = true;
    hasConnectionError = false;
    isRequesting = false;
    requestError = null;
    return load();
  }

  Future<void> load() async {
    final id = _attentionId;
    if (id == null) return;

    final requests = _requests;
    bool isCurrent() => _isCurrent(id) && requests == _requests;

    try {
      final (attention, products, payments) = await _fetchAccount(id);
      if (!isCurrent()) return;

      if (attention != null && !_siteLoaded) {
        final site = await _api.fetchSite(attention.restaurantId);
        if (!isCurrent()) return;
        _site = site;
        _siteLoaded = true;
      }

      _attention = attention;
      _products = products;
      _payments = payments;
      hasConnectionError = false;
    } catch (_) {
      if (isCurrent()) hasConnectionError = _attention == null;
    } finally {
      if (_isCurrent(id)) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Pide la cuenta. Devuelve true si el personal quedó avisado.
  Future<bool> requestBill() async {
    final id = _attentionId;
    final current = _attention;
    if (id == null || current == null || isRequesting) return false;

    isRequesting = true;
    requestError = null;
    notifyListeners();

    try {
      final updated = await _api.requestBill(current);
      if (!_isCurrent(id)) return false;
      _requests++;
      _attention = updated;
      return true;
    } catch (error) {
      if (_isCurrent(id)) requestError = errorMessage(error, 'No se pudo solicitar la cuenta.');
      return false;
    } finally {
      if (_isCurrent(id)) {
        isRequesting = false;
        notifyListeners();
      }
    }
  }

  Future<(Attention?, List<OrderedProduct>, List<Payment>)> _fetchAccount(String id) async {
    final results = await Future.wait<Object?>([_api.fetchAttention(id), _api.fetchProducts(id), _api.fetchPayments(id)]);
    return (results[0] as Attention?, results[1]! as List<OrderedProduct>, results[2]! as List<Payment>);
  }

  bool _isCurrent(String id) => !_disposed && id == _attentionId;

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
