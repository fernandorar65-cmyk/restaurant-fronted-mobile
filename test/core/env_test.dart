import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/config/env.dart';

void main() {
  test('parseEnv ignora comentarios y líneas vacías, y conserva los = del valor', () {
    expect(
      parseEnv('# nota\n\nAPI_ENV=mock\r\n API_BASE_URL = "http://10.0.0.2:3000/?a=b" \n# API_ENV=local\nsin separador'),
      {'API_ENV': 'mock', 'API_BASE_URL': 'http://10.0.0.2:3000/?a=b'},
    );
  });
}
