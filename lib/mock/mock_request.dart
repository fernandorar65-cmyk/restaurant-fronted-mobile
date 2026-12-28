import '../core/utils/json.dart';
import 'mock_api_exception.dart';

/// Petición ya interpretada que reciben las rutas simuladas.
class MockRequest {
  const MockRequest({required this.method, required this.path, required this.query, required this.body, this.token});

  final String method;
  final List<String> path;
  final Map<String, String> query;
  final JsonMap body;
  final String? token;

  MockApiException get notSupported =>
      MockApiException(404, 'NOT_FOUND', 'El modo demo no tiene la ruta $method /${path.join('/')}.');
}
