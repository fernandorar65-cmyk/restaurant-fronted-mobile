import 'types.dart';

const Map<TableFloorStatus, String> floorStatusLabel = {
  TableFloorStatus.occupied: 'Ocupada',
  TableFloorStatus.available: 'Libre',
  TableFloorStatus.reserved: 'Reservada',
  TableFloorStatus.cleaning: 'Limpieza',
};

const Map<StaffArea, String> staffAreaLabel = {
  'kitchen': 'Cocina',
  'floor': 'Sala',
  'support': 'Soporte',
};

const Map<StaffShiftStatus, String> staffStatusLabel = {
  'on-shift': 'En turno',
  'break': 'Descanso',
  'absent': 'Ausente',
};

const Map<TableStatus, String> tableStatusLabel = {
  TableStatus.active: 'Activa',
  TableStatus.inactive: 'Inactiva',
  TableStatus.maintenance: 'Mantenimiento',
};

const Map<RestaurantOperationalStatus, String> restaurantStatusLabel = {
  RestaurantOperationalStatus.active: 'Activa',
  RestaurantOperationalStatus.inactive: 'Inactiva',
  RestaurantOperationalStatus.suspended: 'Suspendida',
};

// ignore: constant_identifier_names
const List<String> CURRENCY_OPTIONS = ['EUR', 'PEN', 'USD', 'MXN', 'COP', 'CLP', 'ARS'];

// ignore: constant_identifier_names
const List<String> TIMEZONE_OPTIONS = [
  'Europe/Madrid',
  'America/Lima',
  'America/Bogota',
  'America/Mexico_City',
  'America/Santiago',
  'America/Argentina/Buenos_Aires',
  'America/New_York',
];
