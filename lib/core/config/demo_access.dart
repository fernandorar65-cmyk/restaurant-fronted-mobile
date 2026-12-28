/// Accesos de ejemplo. Existen en los datos del modo demo (`API_ENV=mock`, ver lib/mock/).
typedef DemoAccount = ({String role, String hint, String email, String password});

const List<DemoAccount> demoStaffAccounts = [
  (role: 'Propietario', hint: 'Todo el sistema', email: 'admin@restaurant.com', password: 'admin1234'),
  (role: 'Camarero', hint: 'Pedidos y entregas', email: 'mozo@restaurant.com', password: 'demo1234'),
  (role: 'Cocina', hint: 'Cola de cocina', email: 'cocina@restaurant.com', password: 'demo1234'),
  (role: 'Caja', hint: 'Cuentas y cierre', email: 'caja@restaurant.com', password: 'demo1234'),
];

const DemoAccount demoDinerAccount = (
  role: 'Comensal',
  hint: 'Perfil y visitas',
  email: 'cliente@demo.com',
  password: 'cliente1234',
);

/// Mesa libre a la que entra el comensal sin escanear un QR.
const ({String restaurantId, String number, String qrToken}) demoTable = (
  restaurantId: 'sede-1',
  number: '01',
  qrToken: 'demo-sede-1-01',
);
