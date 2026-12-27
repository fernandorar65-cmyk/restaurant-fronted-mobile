import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import 'api.dart' as auth_api;
import 'types.dart';
import 'validation.dart';

/// Operaciones del API que usa el perfil del personal; se reemplazan en las pruebas.
class StaffProfileApi {
  const StaffProfileApi({
    this.fetchProfile = auth_api.fetchStaffProfile,
    this.updateProfile = auth_api.updateStaffProfile,
    this.changePassword = auth_api.changeStaffPassword,
  });

  final Future<StaffProfile> Function(String userId) fetchProfile;
  final Future<void> Function(String userId, StaffProfileDraft draft) updateProfile;
  final Future<void> Function(String userId, String current, String next) changePassword;
}

/// Perfil del personal: carga, datos de contacto y contraseña.
class StaffProfileController extends ChangeNotifier {
  StaffProfileController({required this._userId, required this._refreshUser, this._api = const StaffProfileApi()});

  final String? Function() _userId;

  /// Relee el usuario de la sesión: su nombre también aparece en el encabezado y el menú lateral.
  final Future<void> Function() _refreshUser;
  final StaffProfileApi _api;

  StaffProfile? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _formError;
  bool _disposed = false;

  StaffProfile? get profile => _profile;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  String? get loadError => _loadError;

  String? get formError => _formError;

  static String? _clean(String? value) => (value ?? '').trim().isEmpty ? null : value!.trim();

  /// true si [draft] cambia algún dato del perfil.
  bool hasChanges(StaffProfileDraft draft) {
    final current = _profile;
    return current != null &&
        (draft.name.trim() != current.name || _clean(draft.phone) != current.phone || _clean(draft.jobTitle) != current.jobTitle);
  }

  Future<void> load() async {
    final userId = _userId();
    if (userId == null) return;

    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      _profile = await _api.fetchProfile(userId);
    } catch (error) {
      _loadError = errorMessage(error, 'No pudimos cargar tu perfil.');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Guarda los datos de contacto. Devuelve true si se guardaron.
  Future<bool> save(StaffProfileDraft draft) async {
    if (_isSaving) return false;

    _formError = validateName(draft.name);
    notifyListeners();

    final userId = _userId();
    if (userId == null || _formError != null) return false;

    _isSaving = true;
    notifyListeners();

    try {
      await _api.updateProfile(userId, draft);
      await _syncAfterSave();
      return true;
    } catch (error) {
      _formError = errorMessage(error, 'No se pudo guardar tu perfil.');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> _syncAfterSave() async {
    try {
      await _refreshUser();
    } catch (_) {
      // Los datos ya se guardaron: el encabezado se actualizará al volver a leer la sesión.
    }

    await load();
  }

  Future<void> changePassword(String current, String next) async {
    if (_userId() case final userId?) await _api.changePassword(userId, current, next);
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
