# Especificación 008 — Funcionalidad operativa por rol

- **Estado:** aprobada por el usuario el 28/11/2026.
- **Sprint:** operación real del frontend por rol, sobre los endpoints vigentes del backend.
- **Fuentes relacionadas:** `specs/007-ui-redesign/spec.md`, `specs/frontend/spec.md`, `specs/pedidos/spec.md`, `specs/caja/spec.md`, `specs/cocina/spec.md`, `specs/autenticacion-usuarios/spec.md`, `specs/menu/spec.md`, `docs/endpoints-api.md`, `docs/DESIGN.md`.
- **Prevalencia:** `specs/009-operacion-por-rol/spec.md` sustituye esta spec donde haya contradicción. `specs/010-limpieza-y-crud-eliminacion/spec.md` prevalece en el borrado físico controlado, la eliminación ADMIN con cuentas protegidas y el texto `Terminado` de cocina.

## 1. Objetivo

Sustituir las vistas de solo lectura y los textos “No disponible” por operaciones reales diferenciadas para `ADMIN`, `CAJA`, `COCINA` y `CLIENTE`, usando los endpoints existentes del backend sin cambiar estados, transiciones, reglas de negocio, autenticación ni esquema de base de datos.

## 2. Alcance permitido

- Modificar repositorios, pantallas, widgets y pruebas bajo `frontend/`.
- Eliminar de la interfaz los elementos sin soporte real: menú del día, búsqueda por texto, QR, avisos, tarjeta guardada, transferencia del cliente, acceso institucional, promociones e IVA.
- Cablear las operaciones de escritura que el backend ya expone.
- Actualizar `specs/007-ui-redesign/spec.md`, `docs/DESIGN.md`, `docs/sprints.md`, `docs/bitacora-desarrollo.md` y `docs/endpoints-api.md` para reflejar el nuevo alcance.

## 3. Fuera de alcance

- Cambiar `backend/`, `database/`, migraciones ni contratos de API.
- Cambiar el catálogo de estados ni agregar saltos entre estados.
- Permitir que `CLIENTE` registre pagos o consulte pedidos ajenos.
- Implementar tarjetas, pasarelas, reembolsos automáticos, menú del día, búsqueda, QR, notificaciones ni avisos reales.
- Añadir dependencias de Flutter o Dart.
- Cambiar el mecanismo JWT ni almacenar el token fuera de memoria.

## 4. Matriz operativa por rol

| Rol | Operaciones habilitadas | Endpoints |
|---|---|---|
| ADMIN | Alta, edición y desactivación de categorías, productos y usuarios; consulta de pedidos; corte; transiciones de cocina | `/api/categorias`, `/api/productos`, `/api/usuarios`, `/api/pedidos`, `/api/caja/corte`, `/api/cocina/pedidos`, `/api/pedidos/{id}/en-preparacion`, `/api/pedidos/{id}/listo`, `/api/pedidos/{id}/entregado` |
| CAJA | Registrar pago, cancelar pedido, consultar corte y marcar entregado | `POST /api/pedidos/{id}/pago`, `POST /api/pedidos/{id}/cancelar`, `GET /api/caja/corte`, `POST /api/pedidos/{id}/entregado`, `GET /api/pedidos` |
| COCINA | Consultar pedidos `PAGADO`, iniciar preparación, marcar listo y marcar entregado | `GET /api/cocina/pedidos`, `GET /api/pedidos`, `POST /api/pedidos/{id}/en-preparacion`, `POST /api/pedidos/{id}/listo`, `POST /api/pedidos/{id}/entregado` |
| CLIENTE | Crear pedido, consultar sus pedidos, seguir estado, cancelar su pedido `PENDIENTE` y repetir pedido | `POST /api/pedidos`, `GET /api/pedidos`, `GET /api/pedidos/{id}`, `POST /api/pedidos/{id}/cancelar` |

## 5. Reglas de negocio

- Los estados vigentes son `PENDIENTE`, `PAGADO`, `EN_PREPARACION`, `LISTO`, `ENTREGADO` y `CANCELADO`; no se permiten saltos.
- La secuencia de cocina es `PAGADO → EN_PREPARACION → LISTO → ENTREGADO`.
- El pago se registra desde `PENDIENTE` con `metodoPago` `EFECTIVO` o `TRANSFERENCIA` y `referencia` opcional; el monto lo calcula el backend desde el total del pedido.
- `CLIENTE` puede cancelar únicamente su pedido `PENDIENTE`; CAJA y ADMIN pueden cancelar en `PENDIENTE` o `PAGADO`.
- El botón “Marcar entregado” solo aparece para pedidos `LISTO` y lo ejecutan COCINA, CAJA o ADMIN.
- La anticipación mínima sigue siendo 15 minutos y la zona horaria `America/Mexico_City`.
- El pedido sigue siendo inmutable después de crearse, salvo las transiciones y cancelaciones aprobadas.

## 6. Datos de entrada y salida

### Categorías

- Crear: `{ "nombre" }`.
- Actualizar: `{ "nombre", "activa" }`.
- Desactivar: sin cuerpo.
- Salida: `RespuestaCategoria { id, nombre, activa }`.

### Productos

- Crear y actualizar: `{ "nombre", "descripcion", "precio", "disponible", "categoriaId" }`.
- Desactivar: sin cuerpo.
- Salida: `RespuestaProducto { id, nombre, descripcion, precio, disponible, categoria }`.

### Usuarios

- Crear: `{ "nombre", "correo", "contrasena", "rol" }`.
- Actualizar: `{ "nombre", "correo", "rol", "activo" }`.
- Salida: `RespuestaUsuario { id, nombre, correo, rol, activo }`.

### Pago y cancelación

- Pago: `{ "metodoPago", "referencia" }`.
- Cancelación: `{ "motivoCancelacion", "requiereReembolso", "reembolsoManualRegistrado", "observacionReembolso" }`.
- Transiciones: sin cuerpo.
- Salida: `RespuestaPedido`.

## 7. Validaciones

- Los formularios deben validar campos obligatorios, longitudes y rangos antes de enviar.
- El precio debe ser numérico, no negativo y con dos decimales como máximo.
- El correo debe tener formato válido y la contraseña al menos 8 caracteres.
- La interfaz debe mostrar `mensaje` y `campos` devueltos por el backend.
- Un 401 cierra la sesión local y vuelve al login; un 403, 404 o 409 muestra el mensaje del backend sin cambiar la pantalla.
- Después de una escritura correcta se recarga la vista afectada.

## 8. Criterios de aceptación

- ADMIN puede crear, editar y desactivar categorías, productos y usuarios desde la app, con datos reales.
- CAJA puede registrar un pago real desde un pedido `PENDIENTE`, cancelar pedidos y consultar el corte del día.
- COCINA puede ejecutar las tres transiciones en orden sin saltos y ve el indicador de pedidos retrasados.
- CLIENTE puede cancelar su pedido `PENDIENTE` y repetir uno entregado.
- Cada rol ve una pantalla de inicio distinta, con accesos a sus operaciones, sin filas “No disponible”.
- No existen botones de pago para CLIENTE, ni acciones de administración para CAJA/COCINA, ni transiciones para CLIENTE.
- Sin dependencias nuevas, sin cambios de backend y sin migraciones.

## 9. Seguridad

- La autorización real permanece en el backend; ocultar acciones en Flutter es solo comodidad.
- Todas las peticiones protegidas envían `Authorization: Bearer <token>` mediante `Sesion.cabeceras`.
- El token JWT permanece solo en memoria.
- No se envían datos de tarjeta ni credenciales innecesarias.

## 10. Pruebas necesarias

- Pruebas de repositorios con constructores `.prueba()` para cada escritura y su error.
- Pruebas de widgets por rol: CRUD de ADMIN, pago/cancelación de CAJA, transiciones de COCINA y cancelación de CLIENTE.
- Pruebas de que las acciones no permitidas no aparecen para el rol.
- Verificación final: `dart format .`, `flutter analyze`, `flutter test`, `flutter build web` y HTTP 200 en `http://localhost:5173`.
