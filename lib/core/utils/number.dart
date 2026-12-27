/// Número sin decimales sobrantes: `3.0` → "3", `2.5` → "2.5".
String formatPlainNumber(num value) => value == value.roundToDouble() ? '${value.round()}' : '$value';
