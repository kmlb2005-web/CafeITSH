# Diseño visual — Cafetería ITSH

Este documento complementa `specs/007-ui-redesign/spec.md` y `specs/008-funcionalidad-por-rol/spec.md`, pero **`specs/009-operacion-por-rol/spec.md` prevalece donde contradiga a ambos**. Define el sistema visual y la operación por rol del frontend Flutter. Decisión vigente del 29/11/2026: **ADMIN solo administra**; no cobra, no cancela y no ejecuta transiciones ni entregas, con eliminación física permitida por la spec 010 y botón de cocina `Terminado` hacia `LISTO`.

## 1. Paleta

| Uso | Color | Valor |
|---|---|---|
| Encabezados, navegación, textos principales | Azul marino | `#0B1F44` |
| Botones y acciones principales | Naranja | `#FF7A1A` |
| Tarjetas y formularios | Blanco | `#FFFFFF` |
| Fondos | Gris claro | `#F6F8FC` |
| Textos secundarios | Gris azulado | `#7A859A` |
| Elementos destacados | Naranja suave | `#FDF0E5` |

Los estados semánticos que no pertenecen a la paleta se derivan con tonos sobrios y se centralizan en el tema; nunca se usan colores literales dispersos en las pantallas.

**Identidad por módulo (spec 015):** el módulo **Caja** usa su propio azul profundo `#123A66` (`TemaCafeteria.azulCaja`) en el encabezado, con título blanco e indicador de pestaña naranja; el resto de los módulos conserva el encabezado claro. `#E9EFF7` (`azulCajaSuave`) se reserva para fondos de íconos neutros dentro de Caja.

## 2. Tipografía

Se conserva la tipografía Material 3 del SDK. Jerarquía recomendada:

- Títulos de pantalla: 24–28, peso 700, azul marino.
- Títulos de tarjeta: 16–18, peso 700, azul marino.
- Cuerpo: 14–16, peso 400–500, azul marino o gris azulado según jerarquía.
- Etiquetas secundarias: 12–13, gris azulado.
- Botones: 16, peso 700.

## 3. Componentes

### Tarjetas

- Fondo blanco.
- Radio de 20 a 24.
- Borde muy tenue o sin borde.
- Sombras discretas.
- Padding generoso, sin información cortada.

### Botones

- Primario: fondo naranja, texto blanco, altura mínima 52, radio 14.
- Secundario: contorno azul marino o naranja suave.
- Deshabilitado: opacidad reducida y bloqueo real de interacción.

### Campos de entrada

- Fondo blanco, radio 14, borde gris claro.
- Foco en azul marino.
- Mensajes de error en rojo semántico centralizado.

### Iconos

- Usar `Icons` de Material.
- Un mismo concepto conserva el mismo icono en todas las vistas.
- Las acciones sin soporte real no se muestran; no se usan textos “No disponible en esta versión”.

### Chips y badges

- Categorías activas y etiqueta `Especial`: naranja suave con texto naranja.
- `No disponible` y estados: azul marino, naranja o gris azulado; nunca colores arbitrarios.
- Radio alto y texto breve.
- En la sección Capturar de Caja (spec 015) no se usan chips: el filtro de categoría es un selector neutro y los productos se listan en tarjetas compactas con borde sutil; las insignias informativas son blancas con borde, sin fondo naranja.

### Módulo Caja (spec 016)

- **Capturar:** dos paneles en escritorio (catálogo + panel *Pedido actual* de ~360 px) y una columna con barra inferior fija en anchos menores; el total y la acción principal nunca se pierden al desplazarse.
- **Productos:** cuadrícula de 1–3 columnas con tarjetas uniformes; la selección se comunica con tinte `#E9EFF7`, borde `#123A66` y conteo, y el precio usa el azul de Caja como acento.
- **Pedido actual:** superficie blanca con sombra discreta, líneas con cantidad y subtotal, total destacado y botón principal a ancho completo.
- **Cobrar:** agrupado por estado (*Por cobrar*, *Pagados*), con insignia de estado, folio y total jerarquizados; acción primaria `Cobrar` y secundaria `Cancelar`.
- **Corte:** tarjeta azul de resumen (total en grande y métricas) y desglose por método en filas.
- **Sombras:** `TemaCafeteria.sombraTarjeta` para superficies elevadas y `TemaCafeteria.sombraBarra` para barras fijas; no se usan sombras literales en las pantallas.

## 4. Navegación

Decisión del 01/12/2026 (spec `011-disposicion-interfaz-por-rol`): la disposición del **shell** depende del **rol**, no solo del ancho de ventana (salvo la pantalla de bienvenida antes de iniciar sesión).

- **CLIENTE:** siempre modo **móvil** — `NavigationBar` inferior, contenido principal en una columna. Cuando la ventana sea ancha, el contenido del cliente se centra en una columna de ancho máximo aproximado de **480 px** (apariencia de app móvil en el navegador). Las pantallas empujadas del flujo de cliente (`detalle`, `carrito`, `pago`, `estado`, `pedido listo`) también usan este marco.
- **ADMIN, CAJA, COCINA:** siempre modo **escritorio** — `NavigationRail` lateral y varias columnas cuando exista espacio, sin cambiar a barra inferior aunque la ventana sea estrecha (pueden aparecer desbordes menores que el contenido adapta por sí solo).
- **Bienvenida/login (sin sesión):** sigue siendo responsiva por ancho (**900 px**) para cubrir tanto cliente en móvil como personal en escritorio al entrar.

En todas las vistas: botones táctiles amplios, acciones secundarias agrupadas al final cuando aplique, y tablas adaptables donde las haya (tabla en escritorio, tarjetas en móvil). Ancho útil recomendado para contenido interno: **1200 px**.

## 5. Matriz por rol (spec 009, con regla 011)

| Rol | Navegación (modo fijo) | Operaciones visibles | Restricciones visuales |
|---|---|---|---|
| ADMIN | Inicio, Administrar, Menú del día, Pedidos, Perfil — **escritorio** (rail) | Resumen con conteos; CRUD de categorías/productos; alta, edición y desactivación de usuarios CAJA/COCINA; crear y publicar menú del día; agregar/editar productos del día; pedidos archivados | Sin flujo de cliente, sin crear pedidos, sin cobro, sin cancelación, sin transiciones ni entregas |
| CAJA | Inicio, Caja, Entregas, Perfil — **escritorio** (rail) | `Caja`: búsqueda/filtro, captura de mostrador, cobro en efectivo en un paso, reintento, cancelación y corte con `SIMULADO`; `Entregas`: pedidos `LISTO` y `Marcar entregado` | Sin administración, sin tablero de cocina y sin “Seguir pedido” de cliente |
| COCINA | Tablero, Perfil — **escritorio** (rail) | Pedidos `PAGADO` anticipados y de mostrador con folio, tipo, cliente, horas, transcurrido, productos, retraso y orden por recolección; `Iniciar preparación`, `Marcar como listo`, `Marcar entregado` | Sin cobro, cancelación, administración ni “Seguir pedido” de cliente |
| CLIENTE | Inicio, Pedidos, Avisos, Perfil — **móvil** (barra inferior; contenido centrado en columna máx. 480 px si la ventana es ancha) | Menú del día publicado o catálogo general, búsqueda por nombre, filtro por categoría, carrito, pago simulado, seguimiento, historial, avisos locales y perfil | Sin administración, caja, cocina ni acciones sobre pedidos ajenos |

## 6. Flujo del cliente: diez pantallas

1. **Bienvenida:** registro e inicio de sesión.
2. **Inicio:** menú del día publicado si existe; si no, catálogo general; búsqueda y filtro; etiquetas `Especial` y `No disponible`.
3. **Detalle del producto:** descripción, precio y bloqueo real si no está disponible.
4. **Carrito:** cantidades, eliminación, subtotal y total sin IVA.
5. **Pago y recogida:** selección de hora con mínimo de **10 minutos**; tarjeta de pago simulado con `Pagar y confirmar`.
6. **Estado:** progreso, historial de estados, folio `#{id}` y sondeo.
7. **Pedido listo:** folio y confirmación.
8. **Mis pedidos:** en curso e historial; cancelación solo del propio `PENDIENTE` y repetir pedido entregado.
9. **Avisos:** avisos locales generados al pasar a `LISTO`.
10. **Perfil:** datos del usuario y cierre de sesión.

`EFECTIVO_EN_CAJA` es solo la intención enviada al crear el pedido. El pago simulado es un endpoint separado: crea `Pago SIMULADO`, pasa `PENDIENTE → PAGADO` y hace el pedido visible en cocina y en el corte. No se capturan tarjetas ni datos bancarios.

## 7. Avisos y actualización local

- El cliente sondea `GET /api/pedidos/{id}` cada **10 segundos** mientras ve el seguimiento; al pasar a `LISTO` registra un aviso local visible en `Avisos`.
- Los avisos viven solo en memoria durante la sesión: no hay correo, push, SMTP ni WebSocket.
- COCINA refresca su tablero cada 30 segundos con `RefreshIndicator`, muestra `Actualizado: HH:mm:ss` y ofrece aviso de conexión con botón `Reintentar` si falla la actualización.
- La autorización real está en el backend: ocultar pantallas en Flutter es solo complementario.

## 8. Restricciones

- Cada rol ejecuta solo las operaciones de la matriz; ADMIN no participa en caja ni cocina.
- No cambiar estados ni transiciones: `PAGADO → EN_PREPARACION → LISTO → ENTREGADO`, sin saltos.
- La búsqueda por nombre y el filtro por categoría sí están habilitados; no lo están pagos con tarjeta, QR, notificaciones externas ni acciones no soportadas.
- Sin dependencias nuevas, sin secretos y sin textos “No disponible”.
- El token JWT permanece solo en memoria.
