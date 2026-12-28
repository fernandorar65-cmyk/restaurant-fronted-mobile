import '../core/utils/json.dart';
import 'mock_api_exception.dart';
import 'mock_database.dart';

/// Tipo de cuenta que inicia sesión y la tabla donde vive.
enum MockAccount {
  staff('users'),
  customer('customers');

  const MockAccount(this.table);

  final String table;

  String get _accessPrefix => 'mock-access-$name:';

  String get _refreshPrefix => 'mock-refresh-$name:';

  /// Los tokens llevan el id: una sesión guardada sigue sirviendo al reabrir la app.
  JsonMap tokensFor(String id) => {'accessToken': '$_accessPrefix$id', 'refreshToken': '$_refreshPrefix$id'};

  JsonMap? find(MockDatabase database, String? accessToken) => _find(database, accessToken, _accessPrefix);

  JsonMap require(MockDatabase database, String? accessToken) =>
      find(database, accessToken) ?? (throw const MockApiException(401, 'INVALID_ACCESS_TOKEN', 'Tu sesión venció.'));

  JsonMap refresh(MockDatabase database, Object? refreshToken) {
    final account = _find(database, asStringOrNull(refreshToken), _refreshPrefix);
    if (account == null) throw const MockApiException(401, 'INVALID_REFRESH_TOKEN', 'La sesión ya no es válida.');
    return tokensFor(asId(account['id']));
  }

  JsonMap login(MockDatabase database, JsonMap credentials) {
    final account = database.table(table).where((row) => row['email'] == credentials['email']).firstOrNull;
    if (account == null || account['password'] != credentials['password']) {
      throw const MockApiException(401, 'INVALID_CREDENTIALS', 'Correo o contraseña incorrectos.');
    }
    return account;
  }

  void assertEmailIsFree(MockDatabase database, Object? email) {
    if (database.table(table).any((row) => row['email'] == email)) {
      throw const MockApiException(409, 'DUPLICATE_EMAIL', 'Ya existe una cuenta con ese correo.');
    }
  }

  JsonMap? _find(MockDatabase database, String? token, String prefix) =>
      token != null && token.startsWith(prefix) ? database.findById(table, token.substring(prefix.length)) : null;
}
