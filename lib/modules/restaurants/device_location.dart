import 'package:geolocator/geolocator.dart';

import 'widgets/restaurant_map.dart' show MapPoint;

/// La ubicación del teléfono está desactivada.
class LocationServiceDisabled implements Exception {
  const LocationServiceDisabled();
}

/// Ubicación aproximada del teléfono; null si no hay permiso.
/// Con [askPermission] en false solo se usa si el permiso ya estaba concedido.
Future<MapPoint?> findDeviceLocation({required bool askPermission}) async {
  bool isGranted(LocationPermission permission) =>
      permission == LocationPermission.always || permission == LocationPermission.whileInUse;

  if (!askPermission && !isGranted(await Geolocator.checkPermission())) return null;
  if (!await Geolocator.isLocationServiceEnabled()) throw const LocationServiceDisabled();

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied && askPermission) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return null;

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 10)),
  ).timeout(const Duration(seconds: 12));

  return (lat: position.latitude, lng: position.longitude);
}
