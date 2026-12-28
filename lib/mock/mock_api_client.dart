import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/utils/json.dart';
import 'mock_api_exception.dart';
import 'mock_database.dart';
import 'mock_request.dart';
import 'routes/mock_collection_routes.dart';
import 'routes/mock_customer_routes.dart';
import 'routes/mock_owner_routes.dart';
import 'routes/mock_public_routes.dart';

/// Cliente HTTP del modo demo: responde las rutas del API sin salir del dispositivo.
/// Se activa con `API_ENV=mock` en el archivo `.env`.
class MockApiClient extends http.BaseClient {
  MockApiClient({MockDatabase? database, this.latency = const Duration(milliseconds: 150)})
      : _database = database ?? MockDatabase.seeded();

  final MockDatabase _database;

  /// Demora simulada, para que se vean los estados de carga.
  final Duration latency;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);

    try {
      return _response(request, 200, _handle(_parse(request)));
    } on MockApiException catch (error) {
      return _response(request, error.status, {'message': error.message, 'errorCode': error.errorCode});
    }
  }

  MockRequest _parse(http.BaseRequest request) {
    final body = request is http.Request && request.body.isNotEmpty ? asMap(jsonDecode(request.body)) : <String, Object?>{};
    final authorization = request.headers['Authorization'] ?? '';

    return MockRequest(
      method: request.method,
      path: request.url.pathSegments,
      query: request.url.queryParameters,
      body: body,
      token: authorization.startsWith('Bearer ') ? authorization.substring('Bearer '.length) : null,
    );
  }

  Object? _handle(MockRequest request) => switch (request.path) {
        ['api', 'v1', 'owner', ...final rest] => handleOwnerRoute(_database, request, rest),
        ['api', 'v1', 'customer', ...final rest] => handleCustomerRoute(_database, request, rest),
        ['api', 'v1', ...final rest] => handlePublicRoute(_database, request, rest),
        _ => handleCollectionRoute(_database, request),
      };

  http.StreamedResponse _response(http.BaseRequest request, int status, Object? payload) => http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(payload))),
        status,
        request: request,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
}
