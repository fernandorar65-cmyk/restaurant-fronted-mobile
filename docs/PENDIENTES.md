# Pendientes — restaurant-fronted-mobile

Actualizado: 27 de diciembre de 2026. Ordenado por prioridad.

Surge de una revisión del código, sin ejecutar la app ni probar contra el backend.
Documentos relacionados:

- [CHECKLIST-CORRECCIONES.md](CHECKLIST-CORRECCIONES.md): detalle de rendimiento y arquitectura.
- [CORRECCIONES-REGLAS.md](CORRECCIONES-REGLAS.md): cambios para cumplir las reglas de `CLAUDE.md`.
- [COBERTURA-ENDPOINTS.md](COBERTURA-ENDPOINTS.md): qué endpoints de NestJS ya tienen llamada.

## 1. Crítico: cerrar el flujo de mesa (QR → pedido → cuenta)

- [ ] **Corregir la URL de producción.** Apunta a `http://localhost:3000` y la de Azure está comentada.
  - Archivo: [env.dart](../lib/core/config/env.dart).
  - Listo cuando: `flutter run` sin parámetros conecta con la API desplegada, como dice el README.
- [ ] **Migrar la validación del QR a NestJS.** Usa rutas del mock: `/restaurants/:id`, `/siteOperations` y `/attentions`.
  - Archivo: [table_entry_view.dart](../lib/modules/restaurants/views/table_entry_view.dart).
  - Endpoint: `GET /api/v1/tables/qr/{token}` (sede, mesa y atención activa).
  - Listo cuando: escanear un QR válido permite confirmar la mesa y enviar un pedido.
- [ ] **Migrar "Cuenta" del comensal a NestJS.** Lee atención, productos y pagos del mock, pero la atención se crea en NestJS. Incluye la acción "Pedir la cuenta".
  - Endpoints: `GET /api/v1/attentions/:id/bill` y `POST /api/v1/attentions/:id/request-bill`.
  - Archivo: [customer_account_view.dart](../lib/modules/payments/views/customer_account_view.dart).
  - Listo cuando: la cuenta muestra el pedido recién enviado y el personal recibe la solicitud.
- [x] **Evitar pedidos duplicados o incompletos.** El carrito guarda una copia exacta del envío con su `requestId` y el reintento la repite, aunque se cierre la app. Mientras no se confirme, el carrito no se puede editar.
  - Archivos: [cart_controller.dart](../lib/modules/orders/cart_controller.dart), [pending_order.dart](../lib/modules/orders/pending_order.dart).
- [ ] **Backend: revisar el `requestId` antes de validar la carta en `POST /api/v1/attentions`.** Hoy valida primero: si el primer envío llegó sin que la app recibiera respuesta y un plato se agotó antes del reintento, responde error aunque el pedido exista. `POST /attentions/:id/orders` ya lo hace en el orden correcto.

## 2. Crítico: recojo, delivery y pagos

- [ ] **Ocultar recojo y delivery mientras el pago sea simulado.** Hoy se muestra un pedido confirmado que el restaurante nunca recibe.
  - Archivos: [cart_view.dart](../lib/modules/orders/views/cart_view.dart), [payment_method_view.dart](../lib/modules/payments/views/payment_method_view.dart).
- [ ] **Registrar en el backend los pedidos de recojo y delivery.**
- [ ] **Backend: agregar el radio de entrega de la sede.** Hoy no existe, así que la app no puede comprobar si la dirección está dentro de la zona de reparto.
- [ ] **Integrar el pago real.** Necesita: elegir la pasarela y definir los métodos disponibles.
- [ ] **Volver a mostrar recojo y delivery** cuando los dos puntos anteriores estén listos.

## 3. Correcciones rápidas

- [ ] **Texto del pedido listo:** aparece "Tu pedido está listo" junto a "En preparación".
  - Archivo: [order_status_controller.dart](../lib/modules/orders/order_status_controller.dart), `summary`.
- [x] **`guestToken`:** no es un error. El backend reutiliza el token del invitado en sus siguientes atenciones, así que debe conservarse al cambiar de mesa.
- [ ] **Quitar la ubicación compartida:** en la entrega, una vez compartida no se puede retirar aunque el comensal escriba otra dirección.
- [ ] **Arranque lento con mala red:** el splash espera la lista de sedes, 20 s o más. Limitar la espera o cargarla después de abrir.
  - Archivo: [main.dart](../lib/main.dart).
- [x] **Commit de los cambios actuales:** agregar `lib/modules/orders/customer_api.dart`, que está sin seguimiento, y revisar los archivos con cambios dentro y fuera del staging.

## 4. Seguridad: obligatorio antes de publicar

- [ ] **Quitar las cuentas demo con contraseña**, incluida la de propietario, y desactivarlas o cambiar sus claves si existen en el backend desplegado.
  - Archivo: [login_view.dart](../lib/modules/auth/views/login_view.dart).
- [ ] **Guardar los tokens en almacenamiento seguro** (por ejemplo, `flutter_secure_storage`), tanto del personal como del comensal. Hoy están en `SharedPreferences`.
  - Archivos: [session_store.dart](../lib/stores/session_store.dart), [diner_store.dart](../lib/stores/diner_store.dart).
- [ ] **Desactivar HTTP sin cifrar en release:** `usesCleartextTraffic` en Android y `NSAllowsArbitraryLoads` en iOS.
- [ ] **Firmar Android con una clave propia.** El release usa la de debug.
  - Archivo: [build.gradle.kts](../android/app/build.gradle.kts).

## 5. Migrar el portal del personal a NestJS

El login y el perfil ya están migrados. Orden sugerido para el resto:

- [ ] Sedes y mesas (falta detalle, edición y operación de la sede)
- [ ] Atenciones y pedidos
- [ ] Cuentas y pagos
- [ ] Gestión de la carta
- [ ] Empleados, usuarios y roles
- [ ] Inventario
- [ ] Gastos
- [ ] Finanzas, métricas y cierre del día
- [ ] Al terminar: eliminar `whereQuery` y `waitForJsonServer` de [http_client.dart](../lib/core/http/http_client.dart)

## 6. Tests

Hoy hay 225. Cubren carrito, seguimiento, cuentas, pedidos, entrega, cartas, mesas, finanzas, gastos, insumos y perfiles.

- [x] Carrito: cantidades, cambio de sede y conservación del id de envío
- [ ] Envío del pedido: primera orden, orden adicional y reintento
- [ ] Sesión: renovación de tokens y cierre por token vencido
- [x] Cálculo de la cuenta y los saldos
- [ ] Permisos de las rutas de `/owner`

## 7. Documentación

- [ ] Actualizar [ARQUITECTURA.md](ARQUITECTURA.md): todavía describe json-server en el puerto 3001.
- [ ] Actualizar [COBERTURA-ENDPOINTS.md](COBERTURA-ENDPOINTS.md) con las últimas llamadas migradas.
- [ ] Revisar [CHECKLIST-CORRECCIONES.md](CHECKLIST-CORRECCIONES.md): el punto de autenticación describe el login anterior.

## Respuestas del backend

Tomadas del código y la documentación de `resturant-api`, sin probarlas contra el servidor.

- **QR de la mesa:** `GET /api/v1/tables/qr/{token}`. Responde 404 `QR_INVALID` si es desconocido o fue revocado, y 422 si la mesa está inactiva o en mantenimiento.
- **Mismo `requestId` con productos distintos:** devuelve el pedido original e ignora los cambios, sin avisar.
- **`guestToken`:** identifica al invitado y sirve para varias atenciones.
- **Cuenta de un invitado:** `GET /attentions/:id/bill` y `POST /attentions/:id/request-bill`, con `X-Guest-Token`.
