# Correcciones para cumplir las reglas del proyecto

Actualizado: 27 de diciembre de 2026.

Diferencias entre el código y las reglas de [CLAUDE.md](../CLAUDE.md), con la corrección propuesta y un checklist por fases.
Los errores funcionales, la seguridad y la migración a NestJS están en [PENDIENTES.md](PENDIENTES.md); el rendimiento, en [CHECKLIST-CORRECCIONES.md](CHECKLIST-CORRECCIONES.md).

## Cómo trabajar

- Una tarea por commit o PR. No mezclar refactor con funcionalidades nuevas.
- En las fases 2 a 4, escribir los tests de la lógica junto con el controller.
- No cambiar diseño ni comportamiento, salvo que la tarea lo indique.
- Si una pantalla se va a migrar pronto a NestJS, dividirla en ese momento para no trabajarla dos veces.

**Una tarea está terminada cuando:**

1. `flutter analyze` no da avisos y `flutter test` pasa.
2. La pantalla se probó a mano en sus estados de carga, vacío, error y con datos.
3. La vista no llama a `api.dart` ni contiene reglas de negocio.
4. Se marcó aquí y, si corresponde, en `PENDIENTES.md`.

Como guía, no como límite estricto: vistas de menos de 300 líneas y métodos `build` de menos de 80.

## Situación

Medida al terminar la fase 6.

| Medida | Inicio | Ahora | Objetivo |
| --- | --- | --- | --- |
| Archivos de más de 500 líneas | 20 | 3 | Ninguna vista ni diálogo |
| Métodos de más de 100 líneas | 55 | 31 | 0 en los archivos ya corregidos |
| Vistas que importan `api.dart` | 32 de 37 | 17 de 37 | 0 |
| Controllers de pantalla | 1 | 20 | Uno por pantalla con lógica |
| Colores `Color(0x…)` fuera del tema | 74 | 0 | Solo casos justificados |
| Tipos `typedef X = String` | 40 | 32 | Los que queden al migrar a NestJS |
| Ciclos entre módulos | 3 | 0 | 0 |
| Tests | 5 | 236 | Carrito, cobros, mesas y finanzas |

| Fase | Hechas | Faltan |
| --- | --- | --- |
| 1. Base compartida | 14 | 0 (más una regla permanente) |
| 2. Carrito | 7 | 0 |
| 3. Cuenta de mesa | 6 | 0 |
| 4. Mesas y finanzas | 8 | 0 |
| 5. Resto de pantallas | 18 | 0 |
| 6. Arquitectura y tipos | 11 | 1 (depende de la migración a NestJS) |

---

## Fase 1. Base compartida

Cambios pequeños que facilitan las demás fases.

### 1.1 Mover los errores a `core/`

**Problema:** 8 archivos importan `orders/api.dart` solo para usar `errorMessage`.
**Corrección:** mover `errorMessage`, `BusinessRuleError` y `ConflictError` a `lib/core/errors/app_errors.dart`.

- [x] Crear `core/errors/app_errors.dart` y actualizar `orders/api.dart` y `payments/api.dart`
- [x] Cambiar el import en `diner_visits_view`, `diner_auth_view` y `diner_profile_view`
- [x] Cambiar el import en `staff_profile_view` y `change_password_form`
- [x] Cambiar el import en `expense_categories_dialog`, `expenses_panel` y `site_supplies_view`

### 1.2 Unificar el formateo de números

**Problema:** la misma expresión está repetida en 9 archivos.
**Corrección:** una sola función en `lib/core/utils/number.dart`.

```dart
String formatPlainNumber(num value) =>
    value == value.roundToDouble() ? '${value.round()}' : '$value';
```

- [x] Crear la función con su test
- [x] Reemplazar en `checkout_controller`, `checkout_ui`, `supply_dialog` y `movement_dialog`
- [x] Reemplazar en `inventory/api`, `menu_product_dialog`, `inventory_item_dialog` y `ranked_bars`
- [x] Revisar aparte `site_metrics_view`: usa un decimal y coma, así que conserva su propia variante, de uso único

### 1.3 Centralizar medidas y sombras

**Problema:** hay 298 radios y 697 tamaños de letra escritos a mano. No hay constantes de espaciado, radios ni sombras.
**Corrección:** crear `lib/core/theme/app_dimens.dart` a partir de los valores más usados.

```dart
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
}
```

- [x] Crear `AppRadius`, `AppSpacing` y `AppShadows`
- [x] Definir la escala de letra en `AppFonts` (los tamaños más usados son 14, 12, 13, 18 y 16)
- [x] Reemplazar la sombra de tarjeta `Color(0x0D000000)`, repetida en 10 archivos
- [ ] Permanente: usar estas constantes en todo código nuevo, y en el existente solo al modificarlo

### 1.4 Unificar componentes duplicados

- [x] Usar `AuthTextField` en `diner_auth_view` en lugar de su `_AuthTextField`
- [x] Usar `ChangePasswordForm` en `diner_profile_view`, recibiendo por parámetro la acción de guardar
- [x] Comparar los `_Notice` de `site_menu_view` y `site_supplies_view` y, si equivalen, crear uno en `lib/widgets/feedback/`

---

## Fase 2. Carrito

Archivo: [cart_view.dart](../lib/modules/orders/views/cart_view.dart) (antes 850 líneas, ahora 249).

**Problema:** la vista carga la carta, valida productos, envía el pedido y dibuja. Además repite las modalidades de entrega que ya calcula `CheckoutController`.
**Corrección:**

| Archivo | Responsabilidad |
| --- | --- |
| `orders/cart_controller.dart` | Carga, validación, envío y estados |
| `orders/views/cart_view.dart` | Composición de la pantalla |
| `orders/pending_order.dart` | Copia del envío sin confirmar |
| `orders/widgets/cart_item_card.dart` | Producto del carrito |
| `orders/widgets/cart_issues_box.dart` | Productos agotados o con otro precio |
| `orders/widgets/fulfillment_mode_selector.dart` | En mesa, recojo o delivery |
| `orders/widgets/cart_sent_view.dart` | Confirmación del envío |
| `orders/widgets/cart_total_bar.dart` | Total, error y acción principal |
| `orders/widgets/cart_unconfirmed_notice.dart` | Aviso de envío sin confirmar |

- [x] Crear `CartController` siguiendo [checkout_controller.dart](../lib/modules/payments/checkout_controller.dart)
- [x] Dejar una sola función para las modalidades disponibles, usada por ambos controllers
- [x] Extraer los componentes
- [x] Resolver aquí los pedidos duplicados (sección 1 de `PENDIENTES.md`)
- [x] Test: producto agotado o con otro precio impide el envío
- [x] Test: un reintento conserva el id de envío
- [x] Test: un envío correcto vacía el carrito y guarda la atención

---

## Fase 3. Cuenta de mesa

Archivo: [account_dialog.dart](../lib/modules/orders/widgets/account_dialog.dart) (antes 842 líneas, ahora 222).

**Problema:** el diálogo calcula montos, registra pagos y cierra la atención. Maneja dinero y no tiene tests.
**Corrección:** pasar cálculos y acciones a `AccountController`, y dividir la interfaz.

- [x] Crear `AccountController`: pagos, monto a cobrar, división, cierre y cancelación
- [x] Extraer detalle de la cuenta, formulario de pago, historial de pagos y cancelación
- [x] Test: cobro total, por monto y por productos
- [x] Test: división entre personas y redondeo de céntimos
- [x] Test: un reintento conserva el `requestId` y no duplica el cobro
- [x] Test: la cuenta solo se cierra cuando el saldo llega a cero

Errores corregidos en esta fase:

- Si el pago se registraba pero fallaba el cierre, se mostraba "No se pudo registrar el pago" y la cuenta saldada no se podía cerrar. Ahora lo explica y ofrece "Cerrar cuenta".
- Si se perdía la respuesta de un cobro, ahora se releen los pagos para comprobar si se registró. Si el registrado no coincide con el nuevo intento, se avisa.
- Un producto rechazado mientras se cobra ya no se suma al monto.

---

## Fase 4. Mesas y finanzas

### 4.1 Mesas

Archivo: [site_dashboard_view.dart](../lib/modules/tables/views/site_dashboard_view.dart) (antes 926 líneas, ahora 327).

- [x] Crear `SiteTablesController`: carga, mesas, pisos y códigos QR
- [x] Extraer selector de pisos, plano de mesas y detalle de la mesa
- [x] Test: no se puede renumerar ni eliminar una mesa con atención abierta
- [x] Test: una mesa con atención activa figura como ocupada

### 4.2 Finanzas

Archivos: [finance_site_view.dart](../lib/modules/finance/views/finance_site_view.dart) (antes 622 líneas, ahora 184) y [finance_view.dart](../lib/modules/finance/views/finance_view.dart) (antes 442, ahora 193).

- [x] Mover los indicadores y variaciones a una clase de resumen, fuera del `build`
- [x] Compartir ese cálculo entre ambas vistas
- [x] Extraer indicadores, gastos por categoría y cascada de ganancia
- [x] Test: totales, variación contra el periodo anterior y periodo sin datos

Cambios de comportamiento de esta fase:

- Al renumerar una mesa con atención abierta, el formulario queda abierto con el motivo. Antes se cerraba como si hubiera guardado.
- Antes de eliminar una mesa se comprueba otra vez, tras la confirmación, que no tenga una atención abierta.
- Si se cambia de sede mientras se guarda, la respuesta ya no reemplaza las mesas de la nueva.
- Si falla la carga de locales en Finanzas, se muestra el error y al recargar se vuelven a pedir. Antes se veían cifras en cero.
- Si falla un período que ya no se está viendo, no aparece un error en el actual.

---

## Fase 5. Resto de pantallas

Se aplicó el mismo patrón de las fases anteriores. Entre paréntesis, las líneas antes y después.

**Comensal**
- [x] `restaurant_select_view` (1028 → 231)
- [x] `menu_view` (673 → 263)
- [x] `order_status_view` (616 → 222)
- [x] `diner_profile_view` (486 → 186)
- [x] `fulfillment_view` (588 → 126)
- [x] `customer_account_view` (390 → 202)

**Personal**
- [x] `site_supplies_view` (705 → 196)
- [x] `site_menu_view` (670 → 223)
- [x] `expenses_panel` (630 → 205)
- [x] `site_orders_view` (585 → 300)
- [x] `dashboard_view` (577 → 197)
- [x] `site_accounts_view` (518 → 269)
- [x] `staff_profile_view` (515 → 107)
- [x] Unificar `InlineAlert` (`service_ui.dart`) con `InlineNotice`: hacían lo mismo con distinto radio
- [x] `order_ticket_dialog` (446 → 145)
- [x] `expense_categories_dialog` (402 → 122)
- [x] `restaurant_site_card` (249): eliminado, ninguna pantalla lo usaba

**Informativa, menor prioridad**
- [x] `restaurant_landing_view` (879 → 85)

Errores corregidos en esta fase:

- **Respuestas tardías:** en carta, seguimiento, cuentas, pedidos, insumos, gastos y sedes, una respuesta vieja podía reemplazar los datos de la sede, el pedido o el mes visibles.
- **Entrega:** al entrar se borraba la modalidad que el comensal ya había elegido.
- **Cuenta del comensal:** al cambiar de pedido podían verse los importes y la moneda del anterior.
- **Perfil del comensal:** con la sesión vencida decía "Contraseña actualizada" sin cambiarla, y al marcar una alergia se borraban las que no están en la lista de la app.
- **Perfil del personal:** decía que no se pudo guardar cuando los datos sí se habían guardado.
- **Comanda:** si fallaba el historial se perdía el aviso de alérgenos. Si falta la carta, ahora se avisa que no se pudieron comprobar.
- **Avisos de error:** en pedidos, cuentas y gestión de la carta seguían visibles después de recuperarse.
- **Gastos:** la copia de gastos fijos decía "copiados" aunque faltara alguno, y podía escribir en otra sede si se cambiaba a mitad.
- **Categorías de gasto:** si no cargaba el conteo, se podía eliminar una categoría y dejar sus gastos sin categoría.
- **Gestión de la carta:** al cambiar de menú seguía el filtro anterior y la lista salía vacía.

---

## Fase 6. Arquitectura y tipos

### 6.1 Dependencias

**Problema:** `core/` importaba `modules/` y `stores/`, y había módulos que dependían entre sí en ambos sentidos.

- [x] Quitar de `http_client.dart` el import de `auth/storage.dart`: `AuthTokens` está en `core/http/auth_tokens.dart`
- [x] Mover `site_context.dart` fuera de `core/`, a `modules/restaurants/`
- [x] Quitar de `page_header.dart` el import de `restaurants/types.dart`: recibe `siteName`
- [x] Romper el ciclo `orders` ↔ `payments`: la cuenta y sus reglas de cobro están en `orders/`; `payments/api.dart` solo hace las llamadas
- [x] Romper el ciclo `orders` ↔ `restaurants`: la gestión de mesas y la entrada por QR están en el módulo nuevo `tables/`
- [x] Romper el ciclo `auth` ↔ `administration`: los permisos están en `core/permissions.dart`

### 6.2 Tipos

**Problema:** 40 tipos eran `typedef X = String`. Un estado mal escrito no lo detecta el compilador.
**Corrección:** usar `enum` con conversión desde y hacia la API, empezando por los más usados.

```dart
enum AttentionStatus with JsonEnum {
  open('open', apiValue: 'OPEN'),
  accountRequested('account-requested', apiValue: 'BILL_REQUESTED'),
  …
}

asEnumOrNull(AttentionStatus.values, json['status']) ?? AttentionStatus.open;
```

- [x] `AttentionStatus` y `OrderedProductStatus`
- [x] `PaymentMethod`, `PaymentStatus` y `FulfillmentMode`. `CheckoutMethod` se eliminó: era el mismo tipo que `PaymentMethod`
- [x] Estados de mesas y sedes: `TableStatus`, `TableFloorStatus` y `RestaurantOperationalStatus`
- [ ] El resto (32), al migrar cada módulo a NestJS: los valores cambian con la API nueva y hacerlo antes sería trabajarlos dos veces

### 6.3 Colores

- [x] Llevar al tema los colores de `finance_formats` (`AppColors.series`) y `directory_site_card` (`PhotoColors`)
- [x] Revisar los demás archivos. Los colores fijos (sobre fotos, tarjeta bancaria, Yape y Plin) tienen nombre en `core/theme/fixed_colors.dart`, y las sombras están en `AppShadows`

---

## Avance

- [x] Fase 1. Base compartida
- [x] Fase 2. Carrito
- [x] Fase 3. Cuenta de mesa
- [x] Fase 4. Mesas y finanzas
- [x] Fase 5. Resto de pantallas
- [x] Fase 6. Arquitectura y tipos: los tipos restantes se convierten al migrar cada módulo a NestJS
