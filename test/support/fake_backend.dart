import 'dart:convert';

import 'package:http/http.dart' as http_pkg;
import 'package:http/testing.dart';

/// Respuestas JSON por ruta para probar pantallas completas; null = 404.
Object? Function(http_pkg.Request request) respond = (_) => null;

/// Ejecuta [body] con el cliente HTTP de la app apuntando a [respond].
Future<void> withFakeBackend(Future<void> Function() body) => http_pkg.runWithClient(
      body,
      () => MockClient((request) async {
        final payload = respond(request);
        return http_pkg.Response(
          jsonEncode(payload ?? {'message': 'No encontrado'}),
          payload == null ? 404 : 200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
