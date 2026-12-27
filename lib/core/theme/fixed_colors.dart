import 'package:flutter/painting.dart';

/// Colores que no cambian entre el tema claro y el oscuro.
/// Para todo lo demás se usa `context.colors`.

/// Textos, velos e insignias sobre fotos: el fondo siempre es oscuro.
abstract final class PhotoColors {
  static const Color placeholder = Color(0xFF0F172A);

  static const Color scrimStrong = Color(0xB3000000);
  static const Color scrimMedium = Color(0x99000000);
  static const Color scrimSoft = Color(0x33000000);

  static const Color onPhoto = Color(0xFFFFFFFF);
  static const Color eyebrow = Color(0xFFFCD34D);

  static const Color badgeAmber = Color(0xFFF59E0B);
  static const Color onBadgeAmber = Color(0xFF020617);
  static const Color badgeWine = Color(0xFFB45309);

  static const Color statusBackground = Color(0xCC022C22);
  static const Color statusDot = Color(0xFF34D399);
  static const Color statusText = Color(0xFF6EE7B7);
}

/// Tarjeta bancaria dibujada en el pago con tarjeta.
abstract final class BankCardColors {
  static const List<Color> background = [Color(0xFF1E3A8A), Color(0xFF1E40AF), Color(0xFF0F172A)];
  static const List<Color> chip = [Color(0xFFFDE68A), Color(0xFFFBBF24)];
  static const Color circleTop = Color(0x1AFFFFFF);
  static const Color circleBottom = Color(0x0DFFFFFF);
  static const Color text = Color(0xFFFFFFFF);
  static const Color caption = Color(0x99FFFFFF);
}

/// Colores de marca de las billeteras.
abstract final class WalletBrandColors {
  static const Color yape = Color(0xFF742284);
  static const Color plin = Color(0xFF00A19B);
}
