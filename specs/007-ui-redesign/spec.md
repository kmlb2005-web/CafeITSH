# Especificación 007 — Rediseño visual del frontend

- **Estado:** aprobada por el usuario el 28/11/2026. Su alcance de paneles en modo lectura fue sustituido el 28/11/2026 por `specs/008-funcionalidad-por-rol/spec.md`.
- **Prevalencia:** `specs/009-operacion-por-rol/spec.md` sustituye esta spec donde haya contradicción. `specs/010-limpieza-y-crud-eliminacion/spec.md` prevalece en los botones `Eliminar` de ADMIN y en el texto `Terminado` de cocina. `specs/011-disposicion-interfaz-por-rol/spec.md` prevalece en la regla de alternancia móvil/escritorio por rol (reemplaza la regla de umbral 900 px para toda la UI).
- **Sprint:** rediseño visual, exclusivamente frontend; la operación real por rol se rige por la spec 008.
- **Fuentes relacionadas:** `specs/frontend/spec.md`, `specs/autenticacion-usuarios/spec.md`, `specs/menu/spec.md`, `specs/pedidos/spec.md`, `specs/caja/spec.md`, `specs/cocina/spec.md`, `docs/AGENTS.md`, `docs/endpoints-api.md`.

## 1. Objetivo

Rediseñar la interfaz Flutter de Cafetería ITSH con una identidad visual moderna, limpia y responsiva, tomando como referencia la imagen proporcionada por el usuario y aplicando la paleta indicada, sin modificar backend, API, base de datos ni reglas del sistema. La funcionalidad operativa posterior se define en `specs/008-funcionalidad-por-rol/spec.md`.

## 2. Alcance permitido

- Modificar archivos bajo `frontend/lib/ui/`, `frontend/lib/modelos/`, `frontend/lib/repositorios/`, `frontend/lib/main.dart`, `frontend/test/`, `frontend/web/` y documentación de proyecto.
- Aplicar la paleta:
  - Azul marino `#0B1F44`: encabezados, navegación y textos principales.
  - Naranja `#FF7A1A`: botones y acciones principales.
  - Blanco `#FFFFFF`: tarjetas y formularios.
  - Gris claro `#F6F8FC`: fondos.
  - Gris azulado `#7A859A`: textos secundarios.
  - Naranja suave `#FDF0E5`: elementos destacados.
- Usar tarjetas con esquinas redondeadas, sombras discretas, iconos coherentes y botones accesibles.
- Rediseñar las nueve pantallas del flujo del cliente; la pantalla de avisos se retira en la spec 008.
- Mostrar experiencias visuales diferenciadas para `CLIENTE`, `ADMIN`, `CAJA` y `COCINA`.
- Adaptar móvil, tablet y escritorio según `specs/011-disposicion-interfaz-por-rol/spec.md` (cliente siempre móvil; internos siempre escritorio; bienvenida responsiva por ancho).
- Mostrar en el flujo del cliente que el cobro se realiza en caja, sin datos de tarjeta ni pasarela.

## 3. Fuera de alcance

- Modificar `backend/`, `database/`, migraciones o contratos de API.
- Llamar endpoints nuevos o de escritura no autorizados desde el frontend.
- Habilitar funciones que el backend no soporta.
- Tarjetas, pasarelas, cobro por parte del cliente y cambios en el mecanismo de pago definido en `specs/caja/spec.md`.
- Notificaciones push, QR funcional o avisos reales.
- Cambiar estados de pedidos ni transiciones.
- Cambiar la anticipación mínima: se conservan **15 minutos**.
- Cambiar el método intención del pedido: se conserva `EFECTIVO_EN_CAJA`.
- Añadir dependencias de Flutter o Dart.

## 4. Decisiones aprobadas

- El rediseño define la identidad visual; las operaciones habilitadas se rigen por `specs/008-funcionalidad-por-rol/spec.md`.
- El cliente confirma el pedido con intención de pago en caja; CAJA registra el pago real según `specs/caja/spec.md`.
- La anticipación mínima se mantiene en 15 minutos porque así lo definen la spec de pedidos, el backend y el validador actual.
- La autorización real permanece en el backend; el frontend solo adapta etiquetas, iconos y navegación al rol.
- El token JWT continúa en memoria.
- Se conservan los repositorios, modelos, carrito y validador actuales.
- La ampliación inicial de paneles de roles en modo lectura quedó sustituida por la spec 008: los paneles ejecutan las operaciones permitidas para cada rol.

## 5. Vistas y experiencias

### 5.1 Cliente

Conservar el flujo visual de las nueve pantallas:

1. Bienvenida.
2. Inicio y menú.
3. Detalle del producto.
4. Carrito.
5. Confirmación y pago en caja.
6. Estado del pedido.
7. Pedido listo.
8. Mis pedidos.
9. Perfil.

La pantalla de inicio del cliente no incluye búsqueda porque no existe soporte en backend.

### 5.2 Administrador

Experiencia con:

- Inicio con accesos rápidos a administración de catálogo y usuarios.
- Consulta de categorías desde `GET /api/categorias`.
- Consulta de platillos desde `GET /api/productos`.
- Consulta de usuarios desde `GET /api/usuarios`.
- Alta, edición y desactivación de categorías, productos y usuarios mediante los endpoints existentes.

No se incluye un menú del día porque no existe contrato en backend.

### 5.3 Cajero

Experiencia con:

- Inicio con accesos rápidos a cobro, cancelación, corte y entregas.
- Corte del día desde `GET /api/caja/corte`: total cobrado, cantidad de pagos, desglose por método y pedidos cancelados.
- Listado de pedidos pendientes y pagados desde `GET /api/pedidos`.
- Registro de pago con `POST /api/pedidos/{id}/pago`.
- Cancelación con `POST /api/pedidos/{id}/cancelar`.
- Marcado de entregas con `POST /api/pedidos/{id}/entregado`.

No se agregan tarjetas ni pasarelas de pago.

### 5.4 Cocinero

Experiencia con:

- Tablero de pedidos en estado `PAGADO` desde `GET /api/cocina/pedidos`.
- Detalle de productos y cantidades.
- Hora de recolección.
- Tiempo transcurrido calculado en el frontend.
- Indicador visual de pedidos retrasados.
- Botones para iniciar preparación, marcar listo y marcar entregado en orden.

No se permiten saltos de estado; las transiciones se validan también en backend.

## 6. Requisitos técnicos

- Usar Material 3 del SDK de Flutter; no añadir paquetes.
- Centralizar colores, sombras, radios y tipografía en `frontend/lib/ui/tema.dart`.
- Reutilizar `TarjetaProducto`, `PanelEstado` y `ControlCantidad`.
- Crear componentes visuales compartidos para tarjetas, iconos y navegación lateral.
- Crear modelos de solo lectura para `RespuestaCategoria`, `RespuestaProducto` administrativo y `RespuestaCorteCaja`; reutilizar `Usuario` y `Pedido`.
- Crear repositorios con constructor `.prueba()` para administración, caja y cocina, usando `Sesion.cabeceras` y el patrón de errores de `RepositorioPedidos`.
- Mantener los nombres, callbacks y claves usados por las pruebas existentes cuando sea posible.
- Evitar desbordamientos con `Wrap`, `FittedBox`, `Flexible`, texto elipsado y `SingleChildScrollView`.
- Seguir la regla de disposición por rol definida en `specs/011-disposicion-interfaz-por-rol/spec.md` (el umbral de 900 px solo aplica a la bienvenida sin sesión).
- Respetar el idioma español en textos y nombres.

## 7. Criterios de aceptación

- Las nueve pantallas del cliente conservan su flujo y conexiones actuales.
- Los cuatro roles muestran navegación y contenido distinto sin permitir acciones no autorizadas.
- ADMIN administra categorías, productos y usuarios reales; CAJA registra pagos, cancelaciones, corte y entregas; COCINA ejecuta las transiciones en orden.
- CLIENTE cancela su pedido `PENDIENTE`; ningún rol ve acciones de otros roles.
- El pago lo registra CAJA desde el pedido `PENDIENTE`; el cliente no tiene botón de pago.
- La anticipación mínima sigue siendo de 15 minutos.
- No se modifica backend, base de datos ni lógica de negocio.
- `dart format .`, `flutter analyze`, `flutter test` y `flutter build web` terminan sin errores.
- La aplicación abre en Chrome mediante `flutter run -d chrome --web-port 5173`.
- No se realizan commits ni pushes sin autorización.
