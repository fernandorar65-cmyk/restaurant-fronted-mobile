import 'dart:ui';

const defaultRestaurantCurrency = 'PEN';

String defaultRestaurantTimezone(Locale locale) => switch (locale.countryCode) {
  'AR' => 'America/Argentina/Buenos_Aires',
  'CL' => 'America/Santiago',
  'CO' => 'America/Bogota',
  'EC' => 'America/Guayaquil',
  'ES' => 'Europe/Madrid',
  'MX' => 'America/Mexico_City',
  'PE' => 'America/Lima',
  'US' => 'America/New_York',
  _ => 'America/Lima',
};
