# Funciones ocultas

Funciones que existen en el código, pero no se muestran en la app porque no son parte del flujo actual.

Para activar una, cambia su valor a `true` en `lib/core/config/features.dart` y vuelve a correr la app. Actualiza también esta lista.

| Función | Interruptor | Estado |
|---|---|---|
| Pedido manual | `Features.manualOrder` | Oculta |
| Cola de cocina | `Features.kitchenQueue` | Oculta |

## Pedido manual

El personal carga productos para una mesa y entran directo a cocina, sin pasar por confirmación.

- **Por qué está oculta:** los pedidos los hace el comensal desde la app.
- **Qué no se ve:**
  - "+ Pedido manual" en Gestión de pedidos.
  - "+ Pedido manual" en el detalle de una mesa.
  - "+ Agregar productos" en el detalle de una atención.
- **Código:** `lib/modules/orders/widgets/staff_order_dialog.dart`.
- **Qué se mantiene:** los pedidos manuales ya registrados se siguen viendo en Pedidos, Cuentas y Métricas ("Manual (personal)").

## Cola de cocina

Pantalla para cocina con los productos en preparación, del más antiguo al más reciente.

- **Por qué está oculta:** cocina trabaja desde Gestión de pedidos.
- **Qué no se ve:** la opción "Cocina" del menú de la sede. Su ruta, `/owner/sede/:sede/cocina`, redirige a Gestión de pedidos.
- **Código:** `lib/modules/orders/views/kitchen_queue_view.dart`.
