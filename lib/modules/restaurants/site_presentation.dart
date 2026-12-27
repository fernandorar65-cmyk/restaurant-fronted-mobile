import 'dart:math' as math;

import 'package:intl/intl.dart';

import 'types.dart';
import 'widgets/restaurant_map.dart' show MapPoint;

/// Distancia en km entre dos puntos (fórmula de haversine).
double distanceKm(MapPoint from, MapPoint to) {
  double toRad(double deg) => deg * math.pi / 180;
  final dLat = toRad(to.lat - from.lat);
  final dLng = toRad(to.lng - from.lng);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(toRad(from.lat)) * math.cos(toRad(to.lat)) * math.pow(math.sin(dLng / 2), 2);
  return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

final NumberFormat _kmFormat = NumberFormat('#,##0.#', 'es');
final NumberFormat _bigKmFormat = NumberFormat('#,##0', 'es');

String formatDistance(double km) {
  if (km < 1) return '${(km * 1000).round()} m';
  return '${(km < 100 ? _kmFormat : _bigKmFormat).format(km)} km';
}

/// "hace 5 minutos", "hace 2 horas", "ayer"… (equivale a `Intl.RelativeTimeFormat` con numeric: 'auto').
String formatVisitedAt(String iso, {DateTime? now}) {
  final visited = DateTime.tryParse(iso);
  if (visited == null) return '';
  final minutes = (now ?? DateTime.now()).difference(visited).inSeconds / 60;

  String unit(int value, String singular, String plural) => value == 1 ? singular : plural;

  if (minutes.abs() < 60) {
    final value = minutes.round();
    if (value == 0) return 'ahora';
    return 'hace $value ${unit(value, 'minuto', 'minutos')}';
  }

  final hours = (minutes / 60).round();
  if (hours.abs() < 24) {
    return 'hace $hours ${unit(hours, 'hora', 'horas')}';
  }

  final days = (hours / 24).round();
  if (days == 1) return 'ayer';
  if (days == 2) return 'anteayer';
  return 'hace $days días';
}

/// Ciudad de la sede o, si no la tiene, su dirección.
String placeLabel(RestaurantSite site) {
  if (site.city.trim().isNotEmpty) return site.city.trim();
  return site.address.trim();
}

/// "Mesa · Recojo · Delivery".
String fulfillmentLabel(SiteFulfillment fulfillment) {
  return [
    if (fulfillment.dineIn) 'Mesa',
    if (fulfillment.pickup) 'Recojo',
    if (fulfillment.delivery) 'Delivery',
  ].join(' · ');
}

/// "Pide en mesa, recojo y delivery".
String fulfillmentPhrase(SiteFulfillment fulfillment) {
  final parts = [
    if (fulfillment.dineIn) 'mesa',
    if (fulfillment.pickup) 'recojo',
    if (fulfillment.delivery) 'delivery',
  ];
  if (parts.isEmpty) return '';
  if (parts.length == 1) return 'Pide en ${parts.first}';
  if (parts.length == 2) return 'Pide en ${parts.first} y ${parts.last}';
  return 'Pide en ${parts[0]}, ${parts[1]} y ${parts[2]}';
}

bool hasCoordinates(RestaurantSite site) => site.lat != null && site.lng != null;
