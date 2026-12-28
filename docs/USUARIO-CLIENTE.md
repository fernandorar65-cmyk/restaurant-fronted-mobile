# Usuario cliente (comensal)

Persona que pide comida en un restaurante: en la mesa, para recoger o por delivery.

## Acceso

No necesita cuenta para ver la carta, pedir ni pagar. Con cuenta tiene, además, su perfil y sus visitas.

| | |
|---|---|
| Iniciar sesión | `/customer/auth/login` |
| Crear cuenta | `/customer/auth/register` |
| Cuenta demo | `cliente@demo.com` / `cliente1234` (Camila Rojas) |

La cuenta demo solo existe con `API_ENV=mock`.

## Qué puede hacer

- Buscar un restaurante en la lista o el mapa.
- Escanear el QR de su mesa.
- Ver la carta, buscar platos y agregarlos al carrito con notas.
- Elegir cómo recibe el pedido, entre las opciones que ofrece la sede.
- Pagar con tarjeta, Yape, Plin o transferencia (pago simulado por ahora).
- Seguir el estado de su pedido y pedir algo más si está en la mesa.
- Ver el consumo, los pagos y el saldo, y solicitar la cuenta.

No tiene acceso al portal del restaurante (`/owner/...`).

## Cómo pide

**En la mesa, con QR**

1. Escanea el QR y confirma la mesa.
2. Elige platos y los envía a cocina, sin pagar todavía.
3. Sigue el estado en Mi pedido.
4. Solicita la cuenta y el personal le cobra.

**Recojo o delivery**

1. Elige la sede y los platos.
2. Indica nombre y teléfono, más la hora de llegada (recojo) o la dirección (delivery).
3. Elige el método y paga.
4. Recibe el comprobante y sigue el estado en Mi pedido.

## Estados de su pedido

| Estado | Qué significa |
|---|---|
| Recibido | El restaurante todavía no lo confirma |
| En cocina | Se está preparando |
| Listo | Ya se puede servir, recoger o enviar |
| Entregado | Ya lo recibió |
| Rechazado | El restaurante no puede prepararlo; no se cobra |
| Cancelado | Se anuló; no se cobra |

## Pantallas

| Pantalla | Ruta | Para qué sirve |
|---|---|---|
| Inicio | `/` | Elegir restaurante o escanear el QR |
| Confirmar mesa | `/table/:mesa` | Confirmar que está en esa mesa |
| Carta | `/:restaurante/menu` | Ver platos y agregarlos |
| Carrito | `/cart` | Revisar cantidades, notas y modalidad |
| Entrega | `/pedido/entrega` | Completar los datos de mesa, recojo o delivery |
| Método de pago | `/pago` | Elegir cómo pagar |
| Pagar | `/pago/:metodo` | Completar el pago |
| Resultado | `/pago/listo` | Ver el comprobante |
| Mi pedido | `/mi-pedido`, `/orders/:id` | Seguir el estado |
| Cuenta | `/orders/:id/cuenta` | Ver consumo, pagos y saldo |
| Tipo de cuenta | `/acceso` | Elegir entre cliente y restaurante |
| Mi perfil | `/perfil` | Ver y editar sus datos |
| Mis visitas | `/mis-visitas` | Ver sus visitas anteriores |

## Pendiente

- Cobro real: hoy no hay pasarela de pagos.
- El código de mesa escrito a mano solo funciona en el modo demo; el backend exige el QR.
