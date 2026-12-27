import 'dart:math';

final Random _random = Random.secure();

/// Token de QR de 16 caracteres hexadecimales (equivale a `crypto.randomUUID()` sin guiones, recortado).
String createQrToken() {
  const hex = '0123456789abcdef';
  return List.generate(16, (_) => hex[_random.nextInt(16)]).join();
}
