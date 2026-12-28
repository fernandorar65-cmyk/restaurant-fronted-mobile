import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Lee líneas `CLAVE=valor`. Ignora comentarios, líneas vacías y comillas alrededor del valor.
Map<String, String> parseEnv(String source) {
  final values = <String, String>{};

  for (final rawLine in source.split('\n')) {
    final line = rawLine.trim();
    final separator = line.indexOf('=');
    if (line.startsWith('#') || separator <= 0) continue;

    values[line.substring(0, separator).trim()] =
        line.substring(separator + 1).trim().replaceAll(RegExp('^["\']|["\']\$'), '');
  }

  return values;
}

/// Configuración del entorno. Sale del archivo `.env` (ver `.env.example`); un
/// `--dart-define` con el mismo nombre tiene prioridad.
class AppConfig {
  AppConfig._();

  static const Map<String, String> _defines = {
    'API_ENV': String.fromEnvironment('API_ENV'),
    'API_BASE_URL': String.fromEnvironment('API_BASE_URL'),
    'PUBLIC_WEB_URL': String.fromEnvironment('PUBLIC_WEB_URL'),
  };

  static Map<String, String> _file = const {};

  /// Lee `.env`. Se llama una vez en `main`, antes de la primera petición.
  static Future<void> load() async => _file = parseEnv(await rootBundle.loadString('.env'));

  static String _read(String key, {String fallback = ''}) =>
      [_defines[key], _file[key]].firstWhere((value) => value != null && value.isNotEmpty, orElse: () => fallback)!;

  static String get _apiEnvironment => _read('API_ENV', fallback: 'production');

  /// Modo demo: la app responde sus propias peticiones con los datos de lib/mock/.
  static bool get isMock => _apiEnvironment == 'mock';

  // static const String _productionUrl = 'https://restaurant-api-demo-huf9eucheyg3a9de.westus2-01.azurewebsites.net';
  static const String _productionUrl = 'http://localhost:3000';

  /// En modo local, Android emulado usa 10.0.2.2 y las demás plataformas usan localhost.
  static String get apiBaseUrl {
    if (isMock) {
      return 'http://mock.invalid';
    }

    final baseUrl = _read('API_BASE_URL');

    if (baseUrl.isNotEmpty) {
      return baseUrl.replaceFirst(RegExp(r'/+$'), '');
    }

    return switch (_apiEnvironment) {
      'production' => _productionUrl,
      'local' when !kIsWeb && defaultTargetPlatform == TargetPlatform.android => 'http://10.0.2.2:3000',
      'local' => 'http://localhost:3000',
      final other => throw ArgumentError.value(other, 'API_ENV', 'Usa mock, local o production'),
    };
  }

  /// Origen público del front web: con él se arman los enlaces de los QR de mesa.
  static String get publicWebUrl => _read('PUBLIC_WEB_URL', fallback: 'http://localhost:5173');

  static const String appName = 'Restaurant CMR';
}
