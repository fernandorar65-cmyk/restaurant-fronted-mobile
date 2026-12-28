# Funciones y vistas por usuario

Qué puede hacer cada usuario de RentaSol y en qué vista lo hace.

- [Tipos de usuario](#tipos-de-usuario)
- [Comensal: funciones](#comensal-funciones) y [vistas](#comensal-vistas)
- [Restaurante: qué puede hacer cada rol](#restaurante-qué-puede-hacer-cada-rol)
- [Restaurante: funciones](#restaurante-funciones) y [vistas](#restaurante-vistas)
- [Vistas compartidas](#vistas-compartidas)
- [Funciones ocultas y pendientes](#funciones-ocultas-y-pendientes)

## Tipos de usuario

| Usuario | Subusuario | Quién es | Al entrar ve |
|---|---|---|---|
| Comensal | Invitado | Pide sin crear cuenta | Inicio |
| Comensal | Con cuenta | Tiene además perfil e historial de visitas | Inicio |
| Restaurante | Propietario | Administra toda la cadena | Mis sedes |
| Restaurante | Mesero | Confirma y entrega pedidos | Pedidos de su sede |
| Restaurante | Jefe de cocina | Prepara pedidos y cuida carta e insumos | Pedidos de su sede |
| Restaurante | Cajero | Cobra y cierra el día | Cuentas de su sede |

Los cuatro roles del restaurante son los de los datos demo. El propietario puede cambiarlos o crear otros combinando los [permisos](#permisos). Quien tiene acceso a varias sedes entra por Mis sedes.

**Cuentas demo** (solo con `API_ENV=mock`)

| Usuario | Correo | Contraseña |
|---|---|---|
| Comensal | `cliente@demo.com` | `cliente1234` |
| Propietario | `admin@restaurant.com` | `admin1234` |
| Mesero | `mozo@restaurant.com` | `demo1234` |
| Jefe de cocina | `cocina@restaurant.com` | `demo1234` |
| Cajero | `caja@restaurant.com` | `demo1234` |

## Comensal: funciones

| Función | Invitado | Con cuenta |
|---|:-:|:-:|
| Buscar restaurantes en lista o mapa | ✓ | ✓ |
| Escanear el QR y confirmar su mesa | ✓ | ✓ |
| Ver la carta, buscar platos y ver su detalle | ✓ | ✓ |
| Agregar platos con cantidad y notas para cocina | ✓ | ✓ |
| Pedir en mesa, para recoger o por delivery | ✓ | ✓ |
| Pagar con tarjeta, Yape, Plin o transferencia | ✓ | ✓ |
| Seguir el estado del pedido | ✓ | ✓ |
| Pedir algo más desde la mesa | ✓ | ✓ |
| Ver consumo, pagos y saldo | ✓ | ✓ |
| Solicitar la cuenta | ✓ | ✓ |
| Editar datos personales, preferencias y alergias | | ✓ |
| Elegir si recibe promociones | | ✓ |
| Ver su historial de visitas | | ✓ |
| Cambiar su contraseña | | ✓ |

**Según cómo pide**

| | En mesa con QR | Recojo | Delivery |
|---|---|---|---|
| Datos que da | Confirma la mesa | Nombre, teléfono y hora de llegada | Nombre, teléfono y dirección |
| Cuándo paga | Al final, con el personal | Al hacer el pedido | Al hacer el pedido |
| Solicitar la cuenta | Sí, mientras tenga saldo | No hace falta: ya pagó | No hace falta: ya pagó |

Cada sede decide qué modalidades ofrece.

## Comensal: vistas

| # | Vista | Ruta | Qué se hace ahí |
|--:|---|---|---|
| 1 | Inicio | `/` | Elegir restaurante en lista o mapa |
| 2 | Escanear QR | Se abre desde Inicio | Leer el QR de la mesa |
| 3 | Confirmar mesa | `/table/:mesa` | Confirmar que está en esa mesa |
| 4 | Carta | `/:restaurante/menu` | Buscar, ver el detalle y agregar platos |
| 5 | Carrito | `/cart` | Cambiar cantidades, notas y modalidad |
| 6 | Entrega | `/pedido/entrega` | Completar los datos de mesa, recojo o delivery |
| 7 | Método de pago | `/pago` | Elegir cómo pagar |
| 8 | Pagar | `/pago/:metodo` | Completar el pago |
| 9 | Resultado | `/pago/listo` | Ver el comprobante |
| 10 | Mi pedido | `/orders/:id` | Seguir el estado y pedir algo más |
| 11 | Mi pedido vacío | `/mi-pedido` | Aviso cuando aún no hay pedido |
| 12 | Cuenta | `/orders/:id/cuenta` | Ver consumo y saldo, solicitar la cuenta |
| 13 | Tipo de cuenta | `/acceso` | Elegir entre cliente y dueño |
| 14 | Iniciar sesión | `/customer/auth/login` | Entrar con su cuenta |
| 15 | Crear cuenta | `/customer/auth/register` | Registrarse |
| 16 | Mi perfil | `/perfil` | Editar sus datos y contraseña (con cuenta) |
| 17 | Mis visitas | `/mis-visitas` | Ver visitas anteriores (con cuenta) |

## Restaurante: qué puede hacer cada rol

| Función | Propietario | Mesero | Jefe de cocina | Cajero |
|---|:-:|:-:|:-:|:-:|
| **Pedidos** | | | | |
| Ver, confirmar o rechazar pedidos | ✓ | ✓ | ✓ | |
| Marcar como listo | ✓ | | ✓ | |
| Marcar como entregado | ✓ | ✓ | ✓ | |
| Cancelar un producto | ✓ | ✓ | ✓ | |
| Cancelar una atención | ✓ | ✓ | ✓ | ✓ * |
| **Sala** | | | | |
| Administrar mesas, pisos y QR | ✓ | | | |
| **Dinero** | | | | |
| Cobrar cuentas y registrar gastos | ✓ | | | ✓ |
| Ver métricas y registrar el cierre del día | ✓ | | | ✓ |
| Ver finanzas | ✓ | | | ✓ |
| **Carta y stock** | | | | |
| Administrar menús, categorías y productos | ✓ | | ✓ | |
| Administrar insumos y movimientos | ✓ | | ✓ | |
| **Administración** | | | | |
| Crear y editar sedes | ✓ | | | |
| Administrar empleados | ✓ | | | |
| Administrar usuarios y roles | ✓ | | | |
| Editar los datos de la organización | ✓ | | | |
| **Su cuenta** | | | | |
| Ver su perfil y cambiar su contraseña | ✓ | ✓ | ✓ | ✓ |

\* El cajero cancela desde Cuentas, y solo si la cuenta no tiene pagos.

**Avisos con sonido dentro de una sede**

| Aviso | Quién lo recibe |
|---|---|
| Nuevo pedido | Propietario, mesero y jefe de cocina |
| Nueva comanda en cocina | Propietario y jefe de cocina |
| Listo para servir | Propietario, mesero y jefe de cocina |
| Cuenta solicitada | Propietario y cajero |

### Permisos

Cada rol es una combinación de estos permisos:

| Permiso | Código | Abre | Roles demo |
|---|---|---|---|
| Organización y sedes | `org.manage` | Restaurantes y Configuración | Propietario |
| Usuarios y roles | `users.manage` | Usuarios, Roles y permisos | Propietario |
| Empleados | `staff.manage` | Empleados | Propietario |
| Sala, mesas y QR | `sites.manage` | Mesas | Propietario |
| Gestión de pedidos | `orders.manage` | Pedidos | Propietario, mesero, jefe de cocina |
| Cola de cocina | `kitchen.manage` | Marcar listo en Pedidos | Propietario, jefe de cocina |
| Menú y productos | `menu.manage` | Menú | Propietario, jefe de cocina |
| Cuentas y cobros | `payments.manage` | Cuentas | Propietario, cajero |
| Inventario | `inventory.manage` | Insumos e Inventario general | Propietario, jefe de cocina |
| Métricas y cierre del día | `reports.view` | Métricas, Cierre del día y Finanzas | Propietario, cajero |

Además del rol, a cada usuario se le asignan sedes: una, varias o todas.

## Restaurante: funciones

**Pedidos**
- Ver los pedidos como tablero por estado o como lista.
- Confirmar, marcar listo y marcar entregado.
- Rechazar o cancelar productos, con un motivo.
- Ver el detalle, las notas y el historial de una atención.

**Mesas**
- Ver el plano con las mesas ocupadas y libres.
- Crear, editar, mover de piso y eliminar mesas.
- Administrar los pisos.
- Ver, copiar, activar, desactivar y regenerar el QR de cada mesa.

**Cuentas**
- Ver las cuentas activas, solicitadas y cerradas, y buscar por mesa.
- Cobrar todo, un monto o por productos, y dividir la cuenta.
- Ver el historial de pagos y cambiar su estado.
- Registrar gastos fijos y variables, con sus categorías.

**Menú**
- Crear menús y elegir cuál está activo.
- Crear, ordenar, editar y eliminar categorías y productos.
- Marcar un producto como agotado u ocultarlo.
- Ver la carta como la ve el comensal.

**Insumos**
- Crear y editar insumos, y ver cuáles hay que reponer.
- Registrar entradas, salidas, mermas y conteos.
- Ver el historial de movimientos.

**Métricas, cierre y finanzas**
- Ver tiempos de servicio, ventas y platos más pedidos.
- Registrar el cierre del día, con lo cobrado por método y por empleado.
- Comparar ingresos, gastos y ganancia entre sedes, por día, mes o año.

**Administración**
- Crear y editar sedes.
- Registrar empleados y darlos de baja.
- Asignar a cada usuario su rol, sus sedes y su empleado; activarlo, desactivarlo o bloquearlo.
- Crear, editar y eliminar roles.
- Ajustar el stock de todas las sedes.
- Editar el nombre y el código de la organización.

## Restaurante: vistas

P = propietario · M = mesero · C = jefe de cocina · J = cajero

| # | Vista | Ruta | P | M | C | J |
|--:|---|---|:-:|:-:|:-:|:-:|
| | **Acceso** | | | | | |
| 1 | Iniciar sesión | `/owner/auth/login` | ✓ | ✓ | ✓ | ✓ |
| 2 | Registrar restaurante | `/owner/auth/register` | ✓ | | | |
| | **Generales** | | | | | |
| 3 | Mis sedes | `/owner/home` | ✓ | ✓ * | ✓ * | ✓ * |
| 4 | Finanzas de la cadena | `/owner/finanzas` | ✓ | | | ✓ |
| 5 | Finanzas de una sede | `/owner/finanzas/:id` | ✓ | | | ✓ |
| 6 | Mi perfil | `/owner/cuenta` | ✓ | ✓ | ✓ | ✓ |
| | **De una sede** | | | | | |
| 7 | Pedidos | `/owner/sede/:sede/pedidos` | ✓ | ✓ | ✓ | |
| 8 | Mesas | `/owner/sede/:sede` | ✓ | | | |
| 9 | Cuentas y gastos | `/owner/sede/:sede/cuentas` | ✓ | | | ✓ |
| 10 | Menú | `/owner/sede/:sede/menu` | ✓ | | ✓ | |
| 11 | Insumos | `/owner/sede/:sede/insumos` | ✓ | | ✓ | |
| 12 | Métricas | `/owner/sede/:sede/metricas` | ✓ | | | ✓ |
| 13 | Cierre del día | `/owner/sede/:sede/cierre` | ✓ | | | ✓ |
| | **Administración** | | | | | |
| 14 | Panel | `/owner/admin` | ✓ | | ✓ | |
| 15 | Restaurantes | `/owner/admin/restaurantes` | ✓ | | | |
| 16 | Empleados | `/owner/admin/empleados` | ✓ | | | |
| 17 | Usuarios | `/owner/admin/usuarios` | ✓ | | | |
| 18 | Roles y permisos | `/owner/admin/roles` | ✓ | | | |
| 19 | Inventario general | `/owner/admin/inventario` | ✓ | | ✓ | |
| 20 | Configuración | `/owner/admin/configuracion` | ✓ | | | |

\* Con una sola sede, el menú no la ofrece: el usuario entra directo a su sede.

El jefe de cocina llega al panel de Administración por su permiso de inventario, y ahí solo ve Inventario.

## Vistas compartidas

| Vista | Ruta | Cuándo aparece |
|---|---|---|
| Página para restaurantes | `/para-restaurantes` | Presenta RentaSol a dueños; es pública |
| Pantalla de carga | — | Al abrir la app |
| Sin acceso | `/owner/sin-acceso` | El rol o la sede no permiten entrar |
| Página no encontrada | `/no-encontrado` | La ruta no existe |

## Funciones ocultas y pendientes

**Ocultas** (existen en el código; ver [FUNCIONES-OCULTAS.md](FUNCIONES-OCULTAS.md))
- Pedido manual del personal.
- Cola de cocina, como vista aparte.

**Pendientes**
- Cobro real: el pago del comensal es simulado.
- El restaurante todavía no ve la dirección ni el teléfono en los pedidos de delivery.
- Escribir a mano el código de mesa solo funciona en el modo demo; el backend exige el QR.

## Más detalle

- [USUARIO-CLIENTE.md](USUARIO-CLIENTE.md): pasos y estados del pedido del comensal.
- [USUARIO-RESTAURANTE.md](USUARIO-RESTAURANTE.md): cómo se atiende un pedido.
- [PANTALLAS.md](PANTALLAS.md): avance del diseño de cada vista.
