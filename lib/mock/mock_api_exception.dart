/// Respuesta de error del API simulado, con el mismo formato que la del backend.
class MockApiException implements Exception {
  const MockApiException(this.status, this.errorCode, this.message);

  factory MockApiException.notFound(String what) => MockApiException(404, 'NOT_FOUND', 'No existe $what.');

  final int status;
  final String errorCode;
  final String message;
}
