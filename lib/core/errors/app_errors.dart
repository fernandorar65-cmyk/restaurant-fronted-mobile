import '../http/http_client.dart';

/// Un estado cambió en el servidor desde que se cargó la pantalla (otro empleado se adelantó).
class ConflictError implements Exception {
  ConflictError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Regla de negocio incumplida (mesa en mantenimiento, atención cerrada, etc.).
class BusinessRuleError implements Exception {
  BusinessRuleError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Mensaje para mostrar al usuario; [fallback] si el error no trae uno propio.
String errorMessage(Object? error, String fallback) {
  if (error is ConflictError) return error.message;
  if (error is BusinessRuleError) return error.message;

  if (error is HttpError) {
    // status 0 = sin conexión (en la web llega como TypeError de fetch).
    return error.status == 0 ? 'Sin conexión con el servidor. Revisa tu conexión e inténtalo de nuevo.' : error.message;
  }

  return fallback;
}
