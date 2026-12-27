import 'package:flutter/painting.dart';

/// Radios de borde de la app.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
}

/// Espaciados de la app.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

/// Sombras de la app.
abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 1)),
  ];

  /// Tarjeta flotante sobre el contenido.
  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x261B1C1D), blurRadius: 24, offset: Offset(0, 8)),
  ];

  /// Maqueta destacada de la portada.
  static const List<BoxShadow> mockup = [
    BoxShadow(color: Color(0x261B1C1D), blurRadius: 32, offset: Offset(0, 12)),
  ];

  /// Botón principal sobre fondo de color.
  static const List<BoxShadow> action = [
    BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6)),
  ];

  /// Tarjeta bancaria del pago.
  static const List<BoxShadow> bankCard = [
    BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 8)),
  ];

  /// Lista desplegada bajo un campo.
  static const List<BoxShadow> dropdown = [
    BoxShadow(color: Color(0x22000000), blurRadius: 20, offset: Offset(0, 8)),
  ];

  /// Barra fija inferior: la sombra va hacia arriba.
  static const List<BoxShadow> bottomBar = [
    BoxShadow(color: Color(0x141B1C1D), blurRadius: 24, offset: Offset(0, -4)),
  ];

  /// Marcador de sede en el mapa.
  static const List<BoxShadow> mapMarker = [
    BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2)),
  ];

  /// Etiqueta en el mapa.
  static const List<BoxShadow> mapLabel = [
    BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1)),
  ];

  /// Punto de ubicación en el mapa.
  static const List<BoxShadow> mapDot = [
    BoxShadow(color: Color(0x33000000), blurRadius: 4),
  ];
}
