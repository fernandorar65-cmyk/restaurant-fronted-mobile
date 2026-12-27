import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../stores/diner_store.dart';
import '../auth/validation.dart';
import 'api.dart' as diners_api;
import 'types.dart';

/// Operaciones del API que usa el perfil del comensal; se reemplazan en las pruebas.
class DinerProfileApi {
  const DinerProfileApi({
    this.fetchProfile = diners_api.fetchCustomerProfile,
    this.fetchVisits = diners_api.fetchCustomerVisits,
    this.updateProfile = diners_api.updateCustomerProfile,
    this.changePassword = diners_api.changeCustomerPassword,
  });

  final Future<CustomerProfile> Function(DinerStore diner) fetchProfile;
  final Future<List<CustomerVisit>> Function(DinerStore diner) fetchVisits;
  final Future<CustomerProfile> Function(DinerStore diner, CustomerProfileDraft draft) updateProfile;
  final Future<void> Function(DinerStore diner, String currentPassword, String nextPassword) changePassword;
}

typedef VisitTotals = ({int count, int sites});

/// Perfil del comensal: carga, borrador de los datos, guardado y contraseña.
class DinerProfileController extends ChangeNotifier {
  DinerProfileController({required this._diner, this._api = const DinerProfileApi()});

  final DinerStore _diner;
  final DinerProfileApi _api;

  CustomerProfile? _profile;
  VisitTotals? _visits;
  String _name = '';
  String _phone = '';
  String? _birthday;
  List<String> _dietary = const [];
  List<String> _allergens = const [];
  bool _marketing = false;
  bool _disposed = false;

  bool isLoading = true;
  bool isSaving = false;
  String? loadError;
  String? formError;

  /// Perfil guardado en el servidor.
  CustomerProfile? get profile => _profile;

  VisitTotals? get visits => _visits;

  /// Borrador del nombre y del teléfono.
  String get name => _name;

  String get phone => _phone;

  /// Fecha YYYY-MM-DD o null.
  String? get birthday => _birthday;

  List<String> get dietary => _dietary;

  List<String> get allergens => _allergens;

  bool get marketing => _marketing;

  /// Hay cambios sin guardar.
  bool get isDirty {
    final saved = _profile;
    if (saved == null) return false;

    return _name.trim() != saved.name ||
        _phone.trim() != (saved.phone ?? '') ||
        _birthday != saved.birthday ||
        _marketing != saved.marketingOptIn ||
        !listEquals(_dietary, saved.dietaryPreferences) ||
        !listEquals(_allergens, saved.allergens);
  }

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    notifyListeners();

    try {
      final visitsRequest = _api.fetchVisits(_diner).catchError((_) => <CustomerVisit>[]);
      final loaded = await _api.fetchProfile(_diner);
      final visits = await visitsRequest;
      _visits = (count: visits.length, sites: visits.map((visit) => visit.restaurantId).toSet().length);
      _fill(loaded);
    } catch (error) {
      loadError = errorMessage(error, 'No pudimos cargar tu perfil.');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setName(String value) => _edit(() => _name = value);

  void setPhone(String value) => _edit(() => _phone = value);

  void setBirthday(String? value) => _edit(() => _birthday = value);

  void setMarketing(bool value) => _edit(() => _marketing = value);

  void toggleDietary(String option) => _edit(() => _dietary = _toggle(_dietary, option, DIETARY_PREFERENCES));

  void toggleAllergen(String option) => _edit(() => _allergens = _toggle(_allergens, option, ALLERGEN_OPTIONS));

  /// Guarda el borrador. Devuelve true si se guardó.
  Future<bool> save() async {
    if (isSaving) return false;

    formError = validateName(_name);
    if (formError != null || _diner.customer == null) {
      notifyListeners();
      return false;
    }

    isSaving = true;
    notifyListeners();

    try {
      final saved = await _api.updateProfile(
        _diner,
        CustomerProfileDraft(
          name: _name,
          phone: _phone,
          birthday: _birthday,
          dietaryPreferences: _dietary,
          allergens: _allergens,
          marketingOptIn: _marketing,
        ),
      );
      _fill(saved);
      _diner.setCustomer(DinerCustomer(id: saved.id, name: saved.name, email: saved.email));
      return true;
    } catch (error) {
      formError = errorMessage(error, 'No se pudo guardar tu perfil.');
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<void> changePassword(String current, String next) => _api.changePassword(_diner, current, next);

  void logout() => _diner.setCustomer(null);

  void _fill(CustomerProfile value) {
    _profile = value;
    _name = value.name;
    _phone = value.phone ?? '';
    _birthday = value.birthday;
    _dietary = value.dietaryPreferences;
    _allergens = value.allergens;
    _marketing = value.marketingOptIn;
  }

  void _edit(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// Agrega o quita una opción en el orden de [options]. Conserva al final los valores
  /// que no están en la lista, para no perder una alergia registrada por otro medio.
  static List<String> _toggle(List<String> selected, String option, List<String> options) {
    final next = {...selected};
    if (!next.remove(option)) next.add(option);
    return [...options.where(next.contains), ...next.where((value) => !options.contains(value))];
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
