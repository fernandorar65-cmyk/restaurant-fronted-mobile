import '../../core/config/demo_access.dart';
import '../../core/permissions.dart';
import '../../core/utils/json.dart';
import '../../core/utils/string.dart';

const String organizationId = 'org-1';
const String ownerRoleId = 'role-owner';

/// Comensal de ejemplo: las visitas pasadas de `mock_service.dart` quedan a su nombre.
const String demoCustomerId = 'cus-1';

/// Sedes con carta, servicio y finanzas. La cuarta sede está inactiva y sin movimiento.
const List<String> activeSiteIds = ['sede-1', 'sede-2', 'sede-3'];

Map<String, List<JsonMap>> organizationTables(DateTime now) => {
      'organizations': [
        {'id': organizationId, 'name': 'Grupo Sazón Demo', 'code': 'SAZON-01'},
      ],
      'restaurants': _restaurants(),
      'siteOperations': [
        _siteOperation('sede-1', _mainTables()),
        _siteOperation('sede-2', _simpleTables('sede-2', 8)),
        _siteOperation('sede-3', _simpleTables('sede-3', 6)),
        emptySiteOperation('sede-4', floors: 1),
      ],
      'roles': _roles(),
      'users': _users(now),
      'employees': _employees(),
      'customers': _customers(now),
    };

String _photo(String id) => 'https://images.unsplash.com/photo-$id?w=800&q=70';

List<JsonMap> _restaurants() => [
      _restaurant(
        id: 'sede-1',
        name: 'Sazón del Puerto',
        district: 'Miraflores, Lima',
        address: 'Av. Demo 450, Miraflores',
        cuisine: 'Cevichería y cocina criolla',
        photo: '1517248135467-4c7edcad34c4',
        latitude: -12.1211,
        longitude: -77.0305,
        fulfillment: {'dineIn': true, 'pickup': true, 'delivery': true, 'deliveryRadiusKm': 5, 'deliveryFee': 8, 'minOrder': 40},
      ),
      _restaurant(
        id: 'sede-2',
        name: 'Brasa Norteña',
        district: 'San Isidro, Lima',
        address: 'Calle Ejemplo 218, San Isidro',
        cuisine: 'Pollos a la brasa y parrillas',
        photo: '1555396273-367ea4eb4db5',
        latitude: -12.0972,
        longitude: -77.0365,
        fulfillment: {'dineIn': true, 'pickup': true, 'delivery': false},
      ),
      _restaurant(
        id: 'sede-3',
        name: 'Wok del Barrio',
        district: 'Barranco, Lima',
        address: 'Jr. Muestra 132, Barranco',
        cuisine: 'Chifa y fusión',
        photo: '1414235077428-338989a2e8c0',
        latitude: -12.1492,
        longitude: -77.0219,
        fulfillment: {'dineIn': true, 'pickup': false, 'delivery': false},
      ),
      _restaurant(
        id: 'sede-4',
        name: 'Café Amancay',
        district: 'Surco, Lima',
        address: 'Av. Prueba 905, Surco',
        cuisine: 'Cafetería',
        photo: '1552566626-52f8b828add9',
        latitude: -12.1391,
        longitude: -76.9912,
        fulfillment: {'dineIn': true, 'pickup': false, 'delivery': false},
        status: 'INACTIVE',
      ),
    ];

JsonMap _restaurant({
  required String id,
  required String name,
  required String district,
  required String address,
  required String cuisine,
  required String photo,
  required double latitude,
  required double longitude,
  required JsonMap fulfillment,
  String status = 'ACTIVE',
}) =>
    {
      'id': id,
      'organizationId': organizationId,
      'code': id.toUpperCase(),
      'slug': slugify(name),
      'name': name,
      'city': district,
      'address': address,
      'cuisine': cuisine,
      'categoryLabel': cuisine,
      'imageUrl': _photo(photo),
      'status': status,
      'currencyCode': 'PEN',
      'timezone': 'America/Lima',
      'latitude': latitude,
      'longitude': longitude,
      'fulfillment': fulfillment,
    };

// ── Mesas ───────────────────────────────────────────────────────────────

const String _groundFloor = 'planta-baja';
const String _terrace = 'terraza';

/// Mesas de la sede principal. Las ocupadas coinciden con las atenciones abiertas de `mock_service.dart`.
List<JsonMap> _mainTables() => [
      _table('sede-1', demoTable.number, seats: 2),
      _table('sede-1', '02', seats: 4, occupiedSeats: 3),
      _table('sede-1', '03', seats: 4),
      _table('sede-1', '04', seats: 4, occupiedSeats: 4),
      _table('sede-1', '05', seats: 6, occupiedSeats: 5),
      _table('sede-1', '06', seats: 2, floorStatus: 'cleaning', statusLabel: 'En limpieza'),
      _table('sede-1', '07', seats: 4, floorId: _terrace, occupiedSeats: 2),
      _table('sede-1', '08', seats: 4, floorId: _terrace, floorStatus: 'reserved', statusLabel: 'Reservada'),
      _table('sede-1', '09', seats: 2, floorId: _terrace),
      _table('sede-1', '10', seats: 6, floorId: _terrace, status: 'maintenance', statusLabel: 'En mantenimiento'),
    ];

List<JsonMap> _simpleTables(String siteId, int count) => [
      for (var number = 1; number <= count; number++)
        _table(siteId, '$number'.padLeft(2, '0'), seats: number.isEven ? 4 : 2, occupiedSeats: number == 2 ? 2 : 0),
    ];

JsonMap _table(
  String siteId,
  String number, {
  required int seats,
  int occupiedSeats = 0,
  String floorId = _groundFloor,
  String status = 'active',
  String? floorStatus,
  String? statusLabel,
}) {
  final isOccupied = occupiedSeats > 0;

  return {
    'number': number,
    'floorId': floorId,
    'code': 'M-$number',
    'status': status,
    'seats': seats,
    'occupiedSeats': occupiedSeats,
    'floorStatus': floorStatus ?? (isOccupied ? 'occupied' : 'available'),
    'guests': occupiedSeats,
    'tagLabel': floorId == _terrace ? 'Terraza' : 'Salón',
    'tagTone': 'neutral',
    'location': floorId == _terrace ? 'Terraza' : 'Salón principal',
    'staff': isOccupied ? 'Lucía Ramos' : 'Sin asignar',
    'statusLabel': statusLabel ?? (isOccupied ? 'Ocupada' : 'Libre'),
    'courseLabel': '',
    'dish': '',
    'note': '',
    'qrToken': 'demo-$siteId-$number',
    'qrActive': true,
  };
}

JsonMap _siteOperation(String siteId, List<JsonMap> tables) => {
      ...emptySiteOperation(siteId, floors: 1),
      'id': 'op-$siteId',
      'shiftLabel': 'Turno de hoy · 12:00 – 23:00',
      'floors': [
        {'id': _groundFloor, 'name': 'Planta baja'},
        if (tables.any((table) => table['floorId'] == _terrace)) {'id': _terrace, 'name': 'Terraza'},
      ],
      'tables': tables,
      'staff': [
        {'id': '$siteId-s1', 'name': 'Lucía Ramos', 'role': 'Mesera', 'area': 'floor', 'status': 'on-shift'},
        {'id': '$siteId-s2', 'name': 'Diego Paredes', 'role': 'Jefe de cocina', 'area': 'kitchen', 'status': 'on-shift'},
        {'id': '$siteId-s3', 'name': 'Rosa Huamán', 'role': 'Cajera', 'area': 'support', 'status': 'break'},
      ],
      'brigade': {
        'present': 3,
        'total': 3,
        'kitchen': '1 en cocina',
        'floor': '1 en sala',
        'support': '1 en caja',
        'headChef': 'Diego Paredes',
      },
    };

/// Operación de una sede recién creada: pisos sin mesas ni personal.
JsonMap emptySiteOperation(String siteId, {required int floors}) => {
      'restaurantId': siteId,
      'id': 'op-$siteId',
      'shiftLabel': '',
      'kpis': <String, Object?>{},
      'floors': [
        for (var level = 1; level <= floors; level++)
          {'id': level == 1 ? _groundFloor : 'piso-$level', 'name': level == 1 ? 'Planta baja' : 'Piso $level'},
      ],
      'tables': <JsonMap>[],
      'staff': <JsonMap>[],
      'quality': <String, Object?>{},
      'stations': <JsonMap>[],
      'alerts': <JsonMap>[],
      'cellar': <String, Object?>{},
      'brigade': <String, Object?>{},
    };

// ── Personas ────────────────────────────────────────────────────────────

List<JsonMap> _roles() => [
      _role(ownerRoleId, 'Propietario', 'Acceso completo a todas las sedes.', permissionsList),
      _role('role-waiter', 'Mesero', 'Atiende mesas y toma pedidos.', const [Permissions.ordersManage]),
      _role('role-kitchen', 'Jefe de cocina', 'Prepara los pedidos y cuida la carta y los insumos.', const [
        Permissions.ordersManage,
        Permissions.kitchenManage,
        Permissions.menuManage,
        Permissions.inventoryManage,
      ]),
      _role('role-cashier', 'Cajero', 'Cobra las cuentas y hace el cierre del día.', const [
        Permissions.paymentsManage,
        Permissions.reportsView,
      ]),
    ];

JsonMap _role(String id, String name, String description, List<Permission> permissions) =>
    {'id': id, 'name': name, 'description': description, 'permissions': permissions};

List<JsonMap> _users(DateTime now) {
  final [owner, waiter, kitchen, cashier] = demoStaffAccounts;

  return [
    _user(now, 'user-1', 'Ana Torres', owner, roleId: ownerRoleId, jobTitle: 'Propietaria'),
    _user(now, 'user-2', 'Lucía Ramos', waiter, roleId: 'role-waiter', jobTitle: 'Mesera', employeeId: 'emp-1'),
    _user(now, 'user-3', 'Diego Paredes', kitchen, roleId: 'role-kitchen', jobTitle: 'Jefe de cocina', employeeId: 'emp-2'),
    _user(now, 'user-4', 'Rosa Huamán', cashier, roleId: 'role-cashier', jobTitle: 'Cajera', employeeId: 'emp-3'),
  ];
}

/// El propietario ve todas las sedes; el resto trabaja en la principal.
JsonMap _user(
  DateTime now,
  String id,
  String name,
  DemoAccount account, {
  required String roleId,
  required String jobTitle,
  String? employeeId,
}) =>
    {
      'id': id,
      'organizationId': organizationId,
      'name': name,
      'email': account.email,
      'password': account.password,
      'phone': '+51 900 000 00${id.substring(id.length - 1)}',
      'jobTitle': jobTitle,
      'isActive': true,
      'isBlocked': false,
      'roleId': roleId,
      'restaurantIds': roleId == ownerRoleId ? <String>[] : <String>['sede-1'],
      'employeeId': employeeId,
      'createdAt': now.subtract(const Duration(days: 400)).toIso8601String(),
    };

List<JsonMap> _employees() => [
      _employee('emp-1', 'Lucía Ramos', 'role-waiter', 'Mesero', 'sede-1', 'Sazón del Puerto', 'floor', userId: 'user-2'),
      _employee('emp-2', 'Diego Paredes', 'role-kitchen', 'Jefe de cocina', 'sede-1', 'Sazón del Puerto', 'kitchen', userId: 'user-3'),
      _employee('emp-3', 'Rosa Huamán', 'role-cashier', 'Cajero', 'sede-1', 'Sazón del Puerto', 'support', userId: 'user-4'),
      _employee('emp-4', 'Marco Salas', 'role-kitchen', 'Jefe de cocina', 'sede-2', 'Brasa Norteña', 'kitchen'),
      _employee('emp-5', 'Elena Quispe', 'role-waiter', 'Mesero', 'sede-2', 'Brasa Norteña', 'floor', status: 'on-leave'),
      _employee('emp-6', 'Jorge Lam', 'role-kitchen', 'Jefe de cocina', 'sede-3', 'Wok del Barrio', 'kitchen'),
      _employee('emp-7', 'Carla Núñez', 'role-waiter', 'Mesero', 'sede-3', 'Wok del Barrio', 'floor', status: 'inactive'),
    ];

JsonMap _employee(
  String id,
  String name,
  String roleId,
  String roleName,
  String restaurantId,
  String restaurantName,
  String area, {
  String status = 'active',
  String? userId,
}) =>
    {
      'id': id,
      'name': name,
      'email': '${slugify(name).replaceAll('-', '.')}@example.com',
      'phone': '+51 900 000 1${id.substring(id.length - 1).padLeft(2, '0')}',
      'roleId': roleId,
      'roleName': roleName,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'area': area,
      'status': status,
      'hiredAt': '2025-03-01',
      'userId': userId,
    };

List<JsonMap> _customers(DateTime now) => [
      {
        'id': demoCustomerId,
        'email': demoDinerAccount.email,
        'password': demoDinerAccount.password,
        'firstName': 'Camila',
        'lastName': 'Rojas',
        'phone': '+51 900 000 200',
        'birthDate': '1996-05-14',
        'dietaryPreferences': 'Sin lactosa',
        'allergies': 'Frutos secos',
        'marketingOptIn': true,
        'createdAt': now.subtract(const Duration(days: 120)).toIso8601String(),
      },
    ];
