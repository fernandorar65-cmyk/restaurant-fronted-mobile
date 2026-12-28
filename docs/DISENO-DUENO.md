# Diseño de las pantallas del dueño

Prompts para diseñar el portal del restaurante con el mismo estilo que las pantallas del comensal.
El contenido sale de las pantallas que ya existen en la app.

## Cómo usarlo

1. Pega primero el **estilo base** en el mismo proyecto donde está el diseño del comensal.
2. Pega los prompts uno por uno, en orden. Los de operación fijan los componentes que reutilizan los demás.
3. Si una pantalla sale distinta, pide: "usa los mismos componentes que Pedidos".

## Estilo base

```text
Diseña el portal para dueños y personal de restaurantes de la app móvil RentaSol. Usa el mismo sistema de diseño que las pantallas del comensal de este proyecto. Formato móvil vertical, 390 px de ancho, tema claro, textos en español de Perú, precios en soles (S/).

Colores: fondo #F6F8F8, tarjetas blancas, verde #00CA83 solo como relleno del botón principal con texto #0B3549, azul petróleo #0B3549 para bloques destacados y elementos seleccionados, títulos #155983, texto #0F2430, texto secundario #4A5C67, texto verde #007A52, éxito #1B6B3A, advertencia #8A5300, error #BA1A1A.
Tipografía Poppins. Tarjetas con radio de 16 px, borde suave y sombra mínima. Botones, chips y filtros en forma de píldora. Áreas táctiles de 44 px como mínimo.
Los estados llevan siempre ícono y texto, nunca solo color.

Barra superior: logo de RentaSol, debajo el nombre de la sede "La Mar · Miraflores" en una píldora con la opción "Cambiar", y a la derecha el avatar con iniciales.
Barra inferior: Pedidos, Mesas, Cuentas, Menú y Más. Pedidos y Cuentas pueden llevar un contador.

Es una herramienta de trabajo que se usa de pie y con prisa: lo pendiente va primero, hay una sola acción principal por pantalla y los números se leen de un vistazo.
```

## 1. Operación diaria

### 1.1 Pedidos

```text
Pantalla "Gestión de pedidos". Barra inferior: Pedidos activo.
Arriba, título y botón secundario "+ Pedido manual".
Sección "Por confirmar" con una tarjeta destacada: "Mesa 4 · Ronda 1", "Pedido por QR", "hace 2 min", los platos "1× Ceviche Clásico (Nota: poco picante, ají aparte)" y "1× Lomo Saltado al Wok", cada uno con la opción "Rechazar", y el botón principal "Confirmar ronda (2)".
Debajo, selector "Tablero / Lista" y pestañas con contador: Nuevos 1, En preparación 3, Listos 2, Entregados 5. Pestaña activa: En preparación.
Muestra tres comandas compactas con mesa, ronda, platos, minutos transcurridos y el botón "Marcar listo". Una está demorada (18 min) y lleva ícono y texto de advertencia.
```

### 1.2 Detalle de la atención

```text
Hoja inferior "Mesa 4", sobre la pantalla de pedidos atenuada. Subtítulo "Abierta a las 1:05 p. m." y estado "Abierta".
Productos agrupados por ronda. "Ronda 1 · 1:08 p. m. · Pedido por QR": Ceviche Clásico S/ 42.00 (Listo), Lomo Saltado al Wok S/ 48.00 (En preparación). "Ronda 2 · 1:20 p. m. · Cargado por Ana": Chicha Morada S/ 12.00 (Entregado).
Cada producto en curso muestra su siguiente paso como botón y la opción "Cancelar".
Abajo "Total cobrable S/ 102.00", enlace "Ver historial", botón principal "+ Agregar productos" y, separada y discreta, la acción de peligro "Cancelar atención".
```

### 1.3 Pedido manual

```text
Hoja inferior "Cargar pedido para una mesa", para comensales que no usan el QR.
Paso 1 "Elige la mesa": selector con "Mesa 7 · atención abierta" y el aviso "Se agregará a la atención abierta de la mesa 7".
Paso 2 "Agrega productos": buscador y lista de platos con precio y botón +; un plato aparece como "Agotado" y no se puede elegir.
Debajo, las líneas elegidas con cantidad (− 2 +) y campo de nota para cocina.
Pie fijo con "Total S/ 90.00", "Cancelar" y el botón principal "Enviar pedido".
```

### 1.4 Mesas

```text
Pantalla "Gestión de mesas". Barra inferior: Mesas activo.
Cuatro indicadores en cuadrícula de 2×2: Mesas ocupadas 3 de 8, Cubiertos 9, Atenciones abiertas 3, Por cobrar S/ 266.00.
Acciones secundarias: "Pisos" y "QR de mesas". Acción principal: "+ Mesa".
Chips de piso: Todos 8, Planta baja 5, Terraza 3. Chips de estado: Todas, Ocupada, Libre, Reservada, Limpieza.
Plano de sala agrupado por piso: cada mesa es un bloque redondeado con su número y puntos alrededor que representan las sillas, llenos los ocupados. Estados distinguibles por ícono y texto. La mesa 4 está seleccionada.
```

### 1.5 Detalle de la mesa

```text
Hoja inferior "Mesa 4 · M-4", con estado "Activa" y botones "Editar" y "Eliminar".
Bloque "Atención activa": abierta a la 1:05 p. m., 3 productos, S/ 102.00, con "Ver detalle" y "+ Pedido manual".
Selector "Piso: Planta baja".
Bloque "QR de la mesa": código QR, estado "QR activo", y acciones "Copiar enlace", "Regenerar QR" y "Desactivar QR".
```

### 1.6 Cuentas

```text
Pantalla "Cuentas y cobros". Barra inferior: Cuentas activo.
Selector superior "Cobros / Gastos", con Cobros activo.
Bloque azul petróleo: "Pendiente por cobrar S/ 266.00".
Buscador "Buscar mesa" y chips: Activas, Pidieron la cuenta, Cerradas y canceladas, Todas.
Tarjetas, primero las que pidieron la cuenta: "Mesa 4 · Pidió hace 6 min" (Total 102.00, Pagado 0.00, Pendiente 102.00) con botón principal "Cobrar"; "Mesa 7 · Abierta hace 45 min" (Total 180.00, Pagado 80.00, Pendiente 100.00); "Mesa 2 · Abierta hace 20 min" (Total 64.00, Pagado 0.00, Pendiente 64.00). Las dos últimas con botón secundario "Ver cuenta".
```

### 1.7 Cobrar la cuenta

```text
Hoja inferior "Cuenta de mesa · Mesa 7". Resumen: Total S/ 180.00, Pagado S/ 80.00, Pendiente S/ 100.00, con barra de avance.
"1. ¿Cuánto paga?": selector Todo, Un monto, Por productos. Activo "Un monto", con campo S/ 50.00 y la opción "Dividir entre 2".
"2. ¿Cómo paga?": seis opciones en filas de tres con ícono: Efectivo, Tarjeta, Yape, Plin, Transferencia, Otro. Activa: Yape. Debajo, "N.º de operación (opcional)".
Texto de ayuda: "Quedarán S/ 50.00 pendientes".
Historial de pagos: "Tarjeta · S/ 80.00 · Pagado".
Botón principal fijo: "Cobrar S/ 50.00 · Yape".
```

## 2. Sede

### 2.1 Menú

```text
Pantalla "Gestión de menú". Barra inferior: Menú activo.
Selector de menú "Carta principal (Activo)" y enlace "Vista previa".
Chips de categorías con contador: Todas 12, Ceviches 4, Fondos 5, Bebidas 3. Botones "+ Categoría" (secundario) y "+ Producto" (principal).
Lista de productos con foto, nombre, categoría, precio y dos interruptores: "Activo" y "Disponible". Ejemplos: Ceviche Clásico S/ 42.00; Causa Limeña de Pollo S/ 28.00 con etiqueta "Agotado"; Lomo Saltado al Wok S/ 48.00; Chicha Morada S/ 12.00 con etiqueta "Oculto".
Cada producto tiene un menú con Editar, Subir, Bajar y Eliminar.
```

### 2.2 Editar producto

```text
Pantalla completa "Editar producto" con botón de volver. Formulario agrupado en tarjetas:
"Lo básico": foto, nombre, precio, categoría y descripción.
"Alérgenos y etiquetas": chips que se agregan y quitan (Pescado, Apio; Recomendado del chef).
"Detalle del plato": porción, tiempo de preparación en minutos, ingredientes y presentación.
"Visibilidad": interruptores "Activo" y "Disponible", cada uno con una línea que explica la diferencia.
Pie fijo con "Cancelar" y el botón principal "Guardar".
Muestra un error de validación bajo el campo Precio.
```

### 2.3 Insumos

```text
Pantalla "Inventario de insumos". Barra inferior: Más activo.
Indicadores en cuadrícula de 2×2: Insumos activos 42, Por reponer 3 (advertencia), Valor del inventario S/ 6,480, Compras del mes S/ 3,120.
Pestañas "Stock / Movimientos", con Stock activa. Buscador, filtro de categoría y chips: Todos, Por reponer (3), Inactivos. Botón principal "+ Nuevo insumo".
Lista: "Pescado del día · 2.5 kg · mínimo 5 kg" (Bajo el mínimo), "Limón · 12 kg · mínimo 6 kg" (En stock), "Ají limo · 0 kg · mínimo 1 kg" (Agotado). Cada uno con barra de nivel, botón "+ Entrada" y menú con más acciones.
```

### 2.4 Registrar movimiento de insumo

```text
Hoja inferior "Pescado del día", subtítulo "Stock actual: 2.5 kg · mínimo 5 kg".
Selector de tipo: Entrada, Salida, Merma, Conteo. Activo: Entrada.
Campos: cantidad 8 kg, costo por kg S/ 24.00, proveedor "Terminal Pesquero", nota opcional.
Resumen: "Stock 2.5 → 10.5 kg" y "Total S/ 192.00". Interruptor "Registrar también como gasto".
Botón principal "Registrar entrada".
```

### 2.5 Gastos de la sede

```text
Pantalla "Gastos de la sede", dentro de Cuentas con el selector "Cobros / Gastos" en Gastos.
Navegador de mes: "‹ Diciembre 2026 ›".
Indicadores: Total del mes S/ 13,250, Gastos fijos S/ 8,900, Gastos variables S/ 4,350, Registros 14.
Botón principal "+ Registrar gasto"; secundarios "Categorías" y "Copiar fijos del mes anterior".
Desglose por categoría con barras horizontales: Sueldos 6,400; Insumos 3,120; Alquiler 2,500; Servicios 1,230.
Lista de gastos con ícono, descripción, fecha, método de pago e importe, con filtro Todos, Fijos, Variables.
```

## 3. Reportes

### 3.1 Cierre del día

```text
Pantalla "Cierre del día". Barra inferior: Más activo. Selector de fecha "Hoy, 27 dic".
Aviso de advertencia: "Quedan 2 atenciones abiertas de este día", con las mesas 2 y 7.
Bloque azul petróleo: "Cobrado S/ 2,840.00". Debajo: Cerradas 31, Abiertas 2, Canceladas 1.
"Por método de pago", con barras: Tarjeta 1,420; Yape 860; Efectivo 320; Plin 240.
"Por empleado que cobró": Ana 1,640; Luis 1,200.
"Cierres registrados": lista de días anteriores con importe y responsable.
Botón principal fijo "Registrar cierre".
```

### 3.2 Métricas

```text
Pantalla "Métricas operativas". Barra inferior: Más activo. Chips de período: Hoy, Últimos 7 días (activo), Todo.
"Tiempos promedio" como recorrido de tres pasos: Pedido a confirmación 2 min, Confirmación a listo 14 min, Listo a entregado 3 min. Total 19 min.
"Ventas y mesas": Ventas cobradas S/ 18,420, Ticket promedio S/ 85.70, Duración de una atención 52 min, Rotación 3.1 por mesa.
"Más pedidos": barras horizontales con cinco platos y sus unidades.
"Origen de los pedidos": barra dividida, 72 % por QR y 28 % manual.
```

### 3.3 Finanzas de la cadena

```text
Pantalla "Finanzas" para el dueño con varias sedes. Barra superior sin sede: "Portal del restaurante".
Selector de período Semana, Mes, Año y navegador "‹ Diciembre 2026 ›". Chips de local: Todos, Miraflores, Barranco.
Bloque azul petróleo: "Ganancia S/ 14,460", con "Margen 30 %" y "▲ 6 % frente a noviembre". Debajo: Ingresos S/ 48,200 y Costos S/ 33,740.
"Ganancia por local": barras. Miraflores 9,260; Barranco 5,200.
"Evolución": gráfico de líneas, una por local, con selector Ganancia / Ingresos y leyenda.
"Detalle por local": una tarjeta por sede con ingresos, insumos, personal, operación y margen. Se toca para ver la sede.
```

### 3.4 Finanzas de una sede

```text
Pantalla de detalle "La Mar — Miraflores" con botón de volver a Finanzas y el mismo selector de período.
Indicadores: Ingresos S/ 30,200, Ganancia neta S/ 9,260 (margen 30.7 %), Pedidos 390, Ticket promedio S/ 77.44.
"De ingresos a ganancia": cascada horizontal. Ingresos 30,200; Insumos −9,700; Personal −7,500; Operación −3,740; Ganancia 9,260.
"Ingresos, gastos y ganancia": gráfico de barras por semana.
"Ingresos por método de pago": barra apilada y lista. Tarjeta 45 %, Yape 30 %, Plin 10 %, Efectivo 10 %, Transferencia 5 %.
```

## 4. Sedes, accesos y administración

### 4.1 Directorio de sedes

```text
Pantalla de entrada del dueño, "Directorio de sedes operativas". Barra superior "Portal del restaurante", sin barra inferior.
Buscador "Filtrar por nombre, ciudad o código" y chips de categoría. Botón "+ Nueva sede".
Tarjeta grande por sede con foto, código, estado "Activa", nombre y tipo de cocina sobre la foto; debajo dirección, y tres datos: Facturación hoy, Estado de stock y Aforo con barra. Botón principal "Entrar a sala de mando".
Dos sedes: La Mar — Miraflores (S/ 2,840, 3 por reponer, 38 % de aforo) e Isolina — Barranco (S/ 1,960, todo en orden, 55 %).
```

### 4.2 Más

```text
Pantalla "Más", última pestaña de la barra inferior. Lista agrupada con ícono y una línea de descripción:
"Sede": Insumos (3 por reponer).
"Reportes": Métricas, Cierre del día, Finanzas.
"Organización": Restaurantes, Empleados, Usuarios, Roles y permisos, Inventario, Configuración.
"Mi cuenta": Mi perfil, Tema, Cerrar sesión.
```

### 4.3 Empleados y usuarios

```text
Pantalla "Personal" con pestañas "Empleados / Cuentas de acceso". Buscador, filtro por sede y botón principal "+ Empleado".
Empleados: avatar con iniciales, nombre, puesto y área, sede, estado (Activo, De baja) y si tiene cuenta del sistema.
Muestra también, como segunda variante, la pestaña Cuentas de acceso: correo, rol, sedes permitidas, estado (Activo, Bloqueado) y acciones "Acceso" y "Bloquear".
```

### 4.4 Roles y permisos

```text
Pantalla "Roles y permisos" con botón "+ Rol". Tarjetas de rol: Propietario ("Rol del sistema: no se puede editar ni eliminar"), Camarero, Cocina y Caja, con número de usuarios y chips de permisos.
Muestra también la hoja inferior "Editar rol: Caja", con nombre, descripción e interruptores por permiso: Sala, mesas y QR; Pedidos; Menú y productos; Cuentas y cobros; Inventario; Métricas y cierre del día; Empleados; Usuarios y roles; Organización y sedes.
```

### 4.5 Acceso y registro

```text
Dos pantallas sin barras, con foto de un restaurante arriba y formulario sobre tarjeta blanca.
"Bienvenido de nuevo": correo, contraseña, "Mantener sesión en este dispositivo", botón principal "Ingresar" y enlace para registrar un restaurante.
"Registra tu restaurante": nombre, correo, contraseña (mínimo 8 caracteres), nombre de la organización y botón principal "Crear cuenta".
```

## Estados que faltan en cualquier pantalla

```text
Diseña tres variantes de la pantalla Pedidos: cargando (bloques grises con la forma del contenido), vacía ("Todo confirmado. Cuando una mesa envíe un pedido aparecerá aquí, con aviso sonoro") y error de conexión con botón "Reintentar".
```
