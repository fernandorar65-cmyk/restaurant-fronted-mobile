import 'package:flutter/foundation.dart';

import '../../stores/cart_store.dart';
import '../../stores/checkout_store.dart';
import '../../stores/diner_store.dart';
import '../restaurants/types.dart';
import 'checkout.dart';
import 'checkout_controller.dart';
import 'delivery_location.dart';

/// Paso 1 del checkout: modalidad, datos de entrega y ubicación del comensal.
/// Los totales y la validación los calcula [CheckoutController].
class FulfillmentController extends ChangeNotifier {
  FulfillmentController({
    required this._diner,
    required this._cart,
    required this._store,
    this._readLocation = readDeviceLocation,
  }) {
    _checkout.addListener(_onCheckoutChanged);
  }

  final DinerStore _diner;
  final CartStore _cart;
  final CheckoutStore _store;
  final Future<GeoPoint> Function() _readLocation;
  late final CheckoutController _checkout = CheckoutController(diner: _diner, cart: _cart, checkout: _store);

  String? _modesKey;
  bool _showErrors = false;
  bool _disposed = false;

  bool isLocating = false;
  String? locationError;

  bool get isLoading => _checkout.isLoading;

  bool get isCartEmpty => _cart.items.isEmpty;

  /// Opciones de entrega de la sede; null si no se pudieron cargar.
  SiteFulfillment? get options => _checkout.loadError ? null : _checkout.site?.fulfillment;

  List<FulfillmentMode> get availableModes => _checkout.availableModes;

  FulfillmentMode? get mode => _store.mode;

  CheckoutContact get contact => _store.contact;

  PickupDetails get pickup => _store.pickup;

  DeliveryDetails get delivery => _store.delivery;

  String get tableCode => _diner.tableCode ?? '';

  String get currency => _diner.currency;

  int get itemCount => _cart.itemCount;

  double get subtotal => _checkout.subtotal;

  double get deliveryFee => _checkout.deliveryFee;

  double get total => _checkout.total;

  int get prepMinutes => _checkout.prepMinutes;

  List<String> get arrivalSlots => _checkout.arrivalSlots;

  double? get distanceKm => _checkout.deliveryDistanceKm;

  /// Lo que falta para ir al pago; aparece recién al intentar continuar.
  String? get visibleError => _showErrors ? _checkout.fulfillmentError : null;

  Future<void> reload() => _checkout.reload();

  void selectMode(FulfillmentMode mode) => _store.setMode(mode);

  /// El código de mesa se guarda mientras se escribe.
  void setTableCode(String value) {
    final restaurantId = _diner.restaurantId;
    if (restaurantId == null) return;

    if (value.trim().isEmpty) {
      _diner.clearTableCode();
    } else {
      _diner.setTableCode(restaurantId, value);
    }
  }

  void setName(String value) => _edit(() => contact.name = value);

  void setPhone(String value) => _edit(() => contact.phone = value);

  void setAddress(String value) => _edit(() => delivery.address = value);

  void setReference(String value) => _edit(() => delivery.reference = value);

  void setEatIn(bool value) => _edit(() => pickup.eatIn = value);

  void setArrivalTime(String value) => _edit(() => pickup.arrivalTime = value);

  /// Guarda la ubicación del dispositivo para comprobar la zona de entrega.
  Future<void> shareLocation() async {
    if (isLocating) return;

    isLocating = true;
    locationError = null;
    notifyListeners();

    try {
      final point = await _readLocation();
      _edit(() {
        delivery.lat = point.lat;
        delivery.lng = point.lng;
      });
    } catch (_) {
      locationError = 'No pudimos obtener tu ubicación.';
    } finally {
      isLocating = false;
      notifyListeners();
    }
  }

  /// Indica si se puede ir al pago; si no, [visibleError] explica qué falta.
  bool validate() {
    _showErrors = true;
    notifyListeners();
    return _checkout.fulfillmentError == null;
  }

  void _edit(VoidCallback change) {
    change();
    _store.save();
  }

  void _onCheckoutChanged() {
    _preselectMode();
    notifyListeners();
  }

  /// Si la modalidad guardada no sirve en esta sede: con código de mesa, "En mesa";
  /// si la sede ofrece una sola, esa. Espera a conocer la sede para no borrar la elegida.
  void _preselectMode() {
    if (_checkout.site == null) return;

    final modes = availableModes;
    final key = modes.join(',');
    if (key == _modesKey) return;

    _modesKey = key;
    if (modes.contains(mode)) return;

    final usesTable = _diner.tableCode != null && modes.contains(FulfillmentMode.dineIn);
    _store.setMode(usesTable ? FulfillmentMode.dineIn : (modes.length == 1 ? modes.first : null));
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _checkout.removeListener(_onCheckoutChanged);
    _checkout.dispose();
    super.dispose();
  }
}
