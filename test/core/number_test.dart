import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/utils/number.dart';

void main() {
  test('formatPlainNumber quita solo los decimales sobrantes', () {
    expect(formatPlainNumber(3), '3');
    expect(formatPlainNumber(3.0), '3');
    expect(formatPlainNumber(2.5), '2.5');
    expect(formatPlainNumber(0), '0');
    expect(formatPlainNumber(-4.0), '-4');
  });
}
