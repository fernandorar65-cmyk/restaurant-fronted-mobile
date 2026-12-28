# Usuario restaurante (dueño y personal)

Persona que administra o atiende una o varias sedes. Dueño, meseros, cocina y caja usan el mismo portal; cada uno ve las secciones que permite su rol.

## Acceso

Siempre necesita iniciar sesión.

| | |
|---|---|
| Iniciar sesión | `/owner/auth/login` |
| Registrar restaurante | `/owner/auth/register` |

Cuentas demo (solo con `API_ENV=mock`):

| Rol | Correo | Contraseña | Sedes |
|---|---|---|---|
| Propietario | `admin@restaurant.com` | `admin1234` | Todas |
| Mesero | `mozo@restaurant.com` | `demo1234` | Sazón del Puerto |
| Cocina | `cocina@restaurant.com` | `demo1234` | Sazón del Puerto |
| Caja | `caja@restaurant.com` | `demo1234` | Sazón del Puerto |

## Qué ve cada rol

Según los roles de los datos demo. El propietario puede crear otros y elegir sus permisos.

| Sección | Propietario | Mesero | Cocina | Caja |
|---|:-:|:-:|:-:|:-:|
| Pedidos | ✓ | ✓ | ✓ | |
| Mesas | ✓ | | | |
| Cuentas, cobros y gastos | ✓ | | | ✓ |
| Menú | ✓ | | ✓ | |
| Insumos e inventario general | ✓ | | ✓ | |
| Métricas y cierre del día | ✓ | | | ✓ |
| Finanzas | ✓ | | | ✓ |
| Empleados, usuarios y roles | ✓ | | | |
| Restaurantes y configuración | ✓ | | | |

## Cómo atiende un pedido

1. El pedido llega a Gestión de pedidos como "Mesa 04", "Recojo 00012" o "Delivery 00012".
2. Lo confirma y pasa a preparación, o rechaza lo que no puede servir.
3. Lo marca como listo y después como entregado.
4. En Cuentas registra el pago, si falta, y cierra la cuenta.

El personal también puede registrar un pedido a mano: entra directo a cocina.

| Estado del producto | Puede pasar a |
|---|---|
| Enviado | En preparación, Rechazado o Cancelado |
| En preparación | Listo o Cancelado |
| Listo | Entregado o Cancelado |
| Entregado, Rechazado, Cancelado | Ninguno: son finales |

| Estado de la cuenta | Qué significa |
|---|---|
| Abierta | El cliente sigue consumiendo |
| Cuenta solicitada | El cliente quiere pagar |
| Cerrada | Terminó la atención |
| Cancelada | Se anuló, con un motivo |

## Pantallas

**De una sede** (`/owner/sede/:sede/...`)

| Pantalla | Ruta | Para qué sirve |
|---|---|---|
| Mesas | `/owner/sede/:sede` | Ver y administrar las mesas y sus QR |
| Pedidos | `.../pedidos` | Confirmar y avanzar pedidos |
| Cuentas y cobros | `.../cuentas` | Cobrar, cerrar cuentas y registrar gastos |
| Menú | `.../menu` | Administrar categorías y platos |
| Insumos | `.../insumos` | Controlar el stock y sus movimientos |
| Métricas | `.../metricas` | Revisar el rendimiento de la sede |
| Cierre del día | `.../cierre` | Cuadrar y cerrar el día |

**Generales**

| Pantalla | Ruta | Para qué sirve |
|---|---|---|
| Inicio (Mis sedes) | `/owner/home` | Ver las sedes con sus datos del día y entrar a una |
| Finanzas de la cadena | `/owner/finanzas` | Comparar los resultados de las sedes |
| Finanzas de una sede | `/owner/finanzas/:id` | Ver el detalle de una sede |
| Mi perfil | `/owner/cuenta` | Ver sus datos y cambiar la contraseña |

**Administración** (`/owner/admin/...`)

| Pantalla | Ruta | Para qué sirve |
|---|---|---|
| Panel | `/owner/admin` | Entrar a cada sección |
| Restaurantes | `.../restaurantes` | Administrar las sedes |
| Empleados | `.../empleados` | Administrar el personal |
| Usuarios | `.../usuarios` | Administrar los accesos al portal |
| Roles y permisos | `.../roles` | Definir qué puede hacer cada rol |
| Inventario general | `.../inventario` | Ver los insumos de todas las sedes |
| Configuración | `.../configuracion` | Editar los datos de la organización |

## Pendiente

- Mostrar la dirección y el teléfono en los pedidos de delivery.
- La pantalla de Cocina existe, pero está desactivada (`Features.kitchenQueue`); cocina trabaja desde Pedidos.
