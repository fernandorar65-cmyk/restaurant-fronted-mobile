import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/errors/app_errors.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';

void main() {
  test('errorMessage muestra el mensaje de los errores conocidos', () {
    expect(errorMessage(BusinessRuleError('Mesa cerrada'), 'otro'), 'Mesa cerrada');
    expect(errorMessage(ConflictError('Ya cambió'), 'otro'), 'Ya cambió');
    expect(errorMessage(HttpError('No autorizado', 401), 'otro'), 'No autorizado');
  });

  test('errorMessage avisa cuando no hay conexión', () {
    expect(errorMessage(HttpError('x', 0), 'otro'), contains('Sin conexión'));
  });

  test('errorMessage oculta los errores inesperados', () {
    expect(errorMessage(StateError('detalle interno'), 'No se pudo guardar.'), 'No se pudo guardar.');
  });
}
