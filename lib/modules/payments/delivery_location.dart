import 'package:geolocator/geolocator.dart';

import 'checkout_controller.dart' show GeoPoint;

/// Una posición más reciente que esto se reutiliza (como `maximumAge: 300000` en la web).
const Duration _maxPositionAge = Duration(minutes: 5);

/// Ubicación del dispositivo. Pide permiso si hace falta y falla si no se concede o no responde.
Future<GeoPoint> readDeviceLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationServiceDisabledException();
  }

  var permission = await Geolocator.checkPermission();

  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    throw const PermissionDeniedException('denied');
  }

  final position = await _recentPosition() ??
      await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 10)));
  return (lat: position.latitude, lng: position.longitude);
}

Future<Position?> _recentPosition() async {
  try {
    final last = await Geolocator.getLastKnownPosition();
    return last != null && DateTime.now().difference(last.timestamp) < _maxPositionAge ? last : null;
  } catch (_) {
    return null;
  }
}
