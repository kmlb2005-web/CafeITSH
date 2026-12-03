# Especificación 009 — Operación completa por rol y coherencia de datos

- **Estado:** aprobada por el usuario (28/11/2026); decisión posterior (29/11/2026): ADMIN solo administra, no cobra, cancela ni ejecuta transiciones.
- **Sprint:** ampliación funcional del frontend y ajustes controlados del backend.
- **Prevalencia:** esta spec sustituye a `specs/007-ui-redesign/spec.md` y `specs/008-funcionalidad-por-rol/spec.md` en todo lo que contradiga. Lo que no se mencione aquí se rige por las specs anteriores. `specs/010-limpieza-y-crud-eliminacion/spec.md` prevalece aquí en borrado físico controlado, eliminación ADMIN y texto `Terminado` de cocina (decisión del 29/11/2026); el borrado lógico de esta spec se mantiene para pedidos.
- **Fuentes relacionadas:** `.specify/memory/contitution.md`, `AGENTS.md`, `docs/AGENTS.md`, `specs/autenticacion-usuarios/spec.md`, `specs/menu/spec.md`, `specs/pedidos/spec.md`, `specs/caja/spec.md`, `specs/cocina/spec.md`, `specs/frontend/spec.md`, `specs/007-ui-redesign/spec.md`, `specs/008-funcionalidad-por-rol/spec.md`, `docs/DESIGN.md`, `docs/endpoints-api.md`.

## 1. Objetivo

Completar la operación real por rol, eliminar de cada interfaz toda acción que no pertenezca al rol y dejar los datos existentes sin incoherencia usando borrado lógico. Se aceptan cambios de backend, contrato de API y migración porque las funciones solicitadas no existen en el contrato actual.

## 2. Decisiones aprobadas por el usuario

- La anticipación mínima de pedidos anticipados pasa de **15 a 10 minutos**.
- El cliente dispone de un **adaptador de pago simulado**: al usarlo, el pedido pasa de `PENDIENTE` a `PAGADO` y se crea un registro de pago con método `SIMULADO`.
- El menú del día se implementa completo: fecha, publicación, productos, precio por día, especiales y disponibilidad.
- CAJA puede registrar pedidos de mostrador y cobrarlos en efectivo en un solo paso, con hora de entrega inmediata y sin aplicar anticipación.
- La búsqueda de platillos por nombre se implementa en el backend.
- Los pedidos y el catálogo existentes se ocultan con borrado lógico: los pedidos quedan archivados y visibles solo para ADMIN; productos y categorías quedan desactivados.
- Las notificaciones son **solo en la aplicación**, generadas por sondeo local del estado del pedido. No hay correo, push, SMTP ni dependencias nuevas.

## 3. Alcance permitido

- Modificar `backend/`, `frontend/`, `docs/`, `specs/` y una nueva migración `V5`.
- Agregar métodos de pago, campos, entidades, DTOs, repositorios, servicios, controladores y reglas de seguridad necesarios.
- Modificar pantallas, repositorios, modelos, navegación y pruebas de Flutter.
- Reintroducir la pantalla de `Avisos` del cliente como avisos locales reales.
- Actualizar `application.yaml`, `docs/endpoints-api.md`, `docs/DESIGN.md`, `docs/AGENTS.md`, `AGENTS.md`, `docs/sprints.md` y `docs/bitacora-desarrollo.md`.

## 4. Fuera de alcance

- Borrado físico de filas, `DROP`, `TRUNCATE`, borrado de volúmenes de Docker ni modificación de `database/.env`.
- Datos de tarjeta, pasarelas externas, integración bancaria, reembolsos automáticos ni pagos reales desde el cliente.
- Correo electrónico, notificaciones push, WebSocket/SSE ni nuevas dependencias de backend, Flutter o Dart.
- Nuevos estados de pedido, saltos de estado ni edición de pedidos ya creados.
- Cambiar el mecanismo JWT; el token sigue solo en memoria.
- Commits o pushes.

## 5. Matriz operativa por rol

| Rol | Operaciones habilitadas | Restricciones de interfaz |
|---|---|---|
| ADMIN | Resumen con conteos; CRUD de categorías y productos; alta/edición/desactivación de cuentas `CAJA` y `COCINA`; crear/publicar menú del día; agregar productos a una fecha; modificar precio, especial y disponibilidad del menú; consultar platillos del día; consultar pedidos archivados | No ve flujo de cliente, no crea pedidos, no cobra, no cancela, no ejecuta transiciones de cocina |
| CAJA | Catálogo con búsqueda y filtro; captura de pedido de mostrador; cantidades y resumen; cobro en efectivo en un paso; folio; reintento de cobro; cancelación; corte; consulta de pedidos listos con folio/cliente/hora/productos; confirmar y marcar entregado; contador de pendientes de entrega | No ve administración, no ve tablero de cocina, no ve “Seguir pedido” de cliente |
| COCINA | Consultar pedidos `PAGADO` anticipados y de mostrador; folio, tipo, cliente, productos/cantidades, hora de registro, hora de recolección, tiempo transcurrido, orden por recolección, retrasado, última actualización; transiciones `EN_PREPARACION`, `LISTO`, `ENTREGADO`; aviso y reintento de conexión | No ve cobro, cancelación, administración ni “Seguir pedido” de cliente |
| CLIENTE | Registro/login; menú del día; búsqueda y filtro; detalle, especiales y no disponibles; carrito; cantidades; subtotal/total; hora de recogida; confirmar con 10 minutos mínimos; pago simulado; confirmación y folio; estado e historial; pedidos anteriores; avisos en app; perfil; cerrar sesión | No ve administración, caja, cocina ni acciones sobre pedidos ajenos |

## 6. Reglas de negocio

### 6.1 Pedidos anticipados

- Zona horaria: `America/Mexico_City`.
- Horario de servicio: apertura `08:00`, cierre `20:00`, margen de cierre `15` minutos.
- Anticipación mínima: `10` minutos (`cafeitsh.tiempo-preparacion-minutos: 10`).
- La hora de entrega no exige alineación a cuadrícula; el selector puede ofrecer sugerencias.
- El pedido anticipado nace en `PENDIENTE` y es inmutable.
- Folio visible: `#{id}`; no se crea una secuencia nueva.

### 6.2 Pedidos de mostrador

- `tipo = MOSTRADOR`; los pedidos creados por clientes son `ANTICIPADO`.
- `fechaHoraEntrega = DateTime.now()` en zona operativa; no aplica anticipación.
- El cuerpo puede incluir `clienteNombre` opcional; si no se envía, se muestra `Mostrador`.
- Se crean ya en estado `PAGADO` con un pago `EFECTIVO` registrado por el usuario CAJA actuante.
- La transacción crea pedido, ítems y pago, o no crea nada.
- El backend calcula subtotales y total con el precio vigente y no acepta montos manuales.

### 6.3 Pago simulado del cliente

- Endpoint exclusivo para el dueño del pedido con rol `CLIENTE`.
- Solo aplica a pedidos `PENDIENTE` propios, de tipo `ANTICIPADO`.
- Crea un `Pago` con `metodo_pago = SIMULADO`, `monto = total`, `referencia = SIMULADO-{pedidoId}` y `registrado_por_usuario_id = cliente`.
- Transiciona `PENDIENTE → PAGADO`; cocina lo ve de inmediato y el corte lo contabiliza en un desglose `SIMULADO`.
- No captura tarjetas, cuentas bancarias ni datos sensibles.
- Si falla la red, la interfaz permite reintentar el mismo endpoint; no existe estado `PAGO_FALLIDO`.

### 6.4 Estados y transiciones

- Catálogo fijo: `PENDIENTE`, `PAGADO`, `EN_PREPARACION`, `LISTO`, `ENTREGADO`, `CANCELADO`.
- Secuencia: `PENDIENTE → PAGADO → EN_PREPARACION → LISTO → ENTREGADO`.
- Cancelación: CLIENTE dueño solo en `PENDIENTE`; CAJA en `PENDIENTE` o `PAGADO` antes de `EN_PREPARACION`. ADMIN no cancela.
- `Marcar entregado` solo desde `LISTO`, ejecutado por COCINA o CAJA en la interfaz; ADMIN no ejecuta entregas.
- No se permiten saltos; el backend rechaza transiciones inválidas con 409.

### 6.5 Menú del día

- Un `menu_del_dia` por fecha; la fecha es única y se interpreta en `America/Mexico_City`.
- `publicado` controla si el cliente puede consultarlo; sin menú publicado, el cliente ve el catálogo general.
- Cada producto del menú tiene `precio`, `especial` y `disponible` propios para esa fecha.
- El precio del menú no modifica el precio global del producto.
- Los pedidos capturan el precio vigente del menú cuando aplica; si no hay menú, usan el precio global.
- ADMIN puede modificar precio, especial y disponibilidad del producto dentro del menú.

### 6.6 Búsqueda y visibilidad

- `GET /api/menu/productos` acepta `categoria` y `nombre`; la búsqueda es case-insensitive y coincide por prefijo o substring del nombre.
- `GET /api/productos` acepta el mismo parámetro `nombre` para ADMIN.
- PRODUCTO `activo = false`, `disponible = false`, categoría inactiva o producto no incluido/disponible en el menú publicado no se muestra al cliente ni a CAJA.
- `activo` y `disponible` son conceptos distintos: `activo` controla existencia operativa; `disponible` controla venta temporal.

### 6.7 Archivado lógico

- `pedidos.archivado = false` por defecto.
- CLIENTE, CAJA y COCINA solo ven pedidos no archivados.
- ADMIN consulta pedidos archivados y no archivados mediante `?archivado=true|false`.
- No existe botón para desarchivar en esta entrega.
- Productos y categorías existentes se desactivan en la migración; ADMIN puede reactivar o crear nuevos.
- Antes de ejecutar la migración de datos se realiza una copia de seguridad documentada en la bitácora; no se eliminan filas.

### 6.8 Avisos en la aplicación

- El cliente sondea `GET /api/pedidos/{id}` cada 10 segundos mientras ve el seguimiento.
- Cuando un pedido pasa a `LISTO`, se registra un aviso local y se muestra en `Avisos`.
- Los avisos viven solo en memoria durante la sesión; no se envían correos ni notificaciones push.

## 7. Cambios de backend y contrato

Los nombres exactos de rutas se confirman en la implementación; el contrato mínimo es:

### Administración

- `GET /api/administracion/resumen` → `{ usuarios, productos, menuDelDia, pedidosArchivados }`.
- `GET /api/administracion/pedidos?archivado=true|false` → pedidos con filtro de archivado.
- CRUD vigente de categorías, productos y usuarios, ampliado con `activo`, `especial` y `disponible` donde corresponda.
- Alta y edición de usuarios solo con roles `CAJA` o `COCINA` desde el panel ADMIN; el backend conserva la validación de roles existente.

### Menú del día

- `POST /api/menu/dia` → crear fecha; cuerpo `{ fecha }`.
- `POST /api/menu/dia/{id}/publicar` → publicar.
- `POST /api/menu/dia/{id}/productos` → `{ productoId, precio, especial, disponible }`.
- `PUT /api/menu/dia/{id}/productos/{productoId}` → modificar precio/especial/disponibilidad.
- `GET /api/menu/dia?fecha=YYYY-MM-DD` → menú publicado para cliente/roles autenticados.
- `GET /api/menu/dia/{id}/productos` → listado ADMIN, incluye no disponibles.

### Pedidos, pago y caja

- `POST /api/pedidos/{id}/pago-simulado` → `CLIENTE` dueño, sin cuerpo.
- `POST /api/caja/pedidos` → `CAJA`; cuerpo `{ clienteNombre?, items }`.
- `GET /api/caja/corte?fecha=` → desglose con `EFECTIVO`, `TRANSFERENCIA` y `SIMULADO`.
- `GET /api/cocina/pedidos` → incluye `tipo`, `clienteNombre`, `creadoEn`, `actualizadoEn`, `fechaHoraEntrega` y productos.
- `GET /api/pedidos` y `GET /api/pedidos/{id}` → excluyen archivados salvo ADMIN con parámetro explícito.
- `GET /api/menu/productos?categoria=&nombre=` y `GET /api/productos?nombre=`.

## 8. Migración V5

Nueva migración `V5__ampliar_operacion_por_rol.sql`; nunca editar V1–V4.

- `productos`: agregar `activo BOOLEAN NOT NULL DEFAULT TRUE` y `especial BOOLEAN NOT NULL DEFAULT FALSE`.
- `pedidos`: agregar `tipo VARCHAR(20) NOT NULL DEFAULT 'ANTICIPADO'`, `cliente_nombre_mostrador VARCHAR(100) NULL` y `archivado BOOLEAN NOT NULL DEFAULT FALSE`.
- Crear `menu_del_dia` con `id`, `fecha DATE UNIQUE`, `publicado BOOLEAN`, `creado_en`, `actualizado_en`.
- Crear `menu_del_dia_producto` con `id`, `menu_del_dia_id`, `producto_id`, `precio DECIMAL(10,2)`, `especial BOOLEAN`, `disponible BOOLEAN`, única por `(menu_del_dia_id, producto_id)`.
- Actualización controlada de datos: `pedidos.archivado = TRUE`, `productos.activo = FALSE`, `productos.disponible = FALSE`, `productos.especial = FALSE`, `categorias.activa = FALSE`.
- `pagos.metodo_pago` sigue siendo `VARCHAR(30)`; se amplía el catálogo de aplicación a `SIMULADO`.
- La migración no elimina filas ni tablas.

## 9. Frontend por rol

### ADMIN

- Navegación: `Inicio`, `Administrar`, `Menú del día`, `Pedidos`, `Perfil`.
- `Inicio`: conteos reales del resumen, sin accesos de cliente.
- `Administrar`: pestañas `Categorías`, `Productos`, `Usuarios`; formularios con `activo`, `disponible` y `especial`; roles de usuario limitados a `CAJA` y `COCINA`.
- `Menú del día`: seleccionar fecha, publicar, agregar productos, editar precio/especial/disponible y listar incluidos.
- `Pedidos`: solo archivo consultable; sin `Seguir pedido`, `Cancelar pedido`, pago ni transiciones.
- `Perfil`: datos y cerrar sesión.

### CAJA

- Navegación: `Inicio`, `Caja`, `Entregas`, `Perfil`.
- `Caja`: pestañas `Capturar`, `Cobrar`, `Corte`.
- `Capturar`: catálogo con búsqueda y filtro por categoría, selección de cantidades, resumen, total y botón `Registrar y cobrar`; al registrar muestra folio y permite reintentar si falla la comunicación.
- `Cobrar`: cobro de pedidos anticipados `PENDIENTE`, cancelación y folio.
- `Entregas`: pedidos `LISTO`, folio, cliente, hora, productos, contador de pendientes y botón `Marcar entregado`.
- Sin `Pedidos` genérico ni acciones de administración/cocina/cliente.

### COCINA

- Navegación: `Tablero`, `Perfil`.
- Tablero: pedidos `PAGADO` de ambos tipos con folio, tipo, cliente, hora de registro, hora de recolección, transcurrido, productos/cantidades, indicador `Retrasado` y orden por recolección.
- Refresco automático cada 30 segundos con `RefreshIndicator`; mostrar `Actualizado: HH:mm:ss`.
- Si falla la actualización, mostrar aviso de conexión y botón `Reintentar`.
- Botones `Iniciar preparación`, `Marcar como listo` y `Marcar entregado` solo en el estado correspondiente.
- Sin cancelación, pago ni administración.

### CLIENTE

- Navegación: `Inicio`, `Pedidos`, `Avisos`, `Perfil`.
- Flujo: Bienvenida → Inicio → Detalle → Carrito → Pago y recogida → Estado → Pedido listo → Mis pedidos → Avisos → Perfil.
- `Inicio`: menú del día publicado si existe; si no, catálogo general; búsqueda por nombre y filtro por categoría; etiquetas `Especial` y `No disponible`.
- `Detalle`: descripción, precio y bloqueo real para productos no disponibles.
- `Carrito`: cantidades, eliminación, subtotal y total sin IVA.
- `Pago y recogida`: selección de hora con mínimo de 10 minutos y tarjeta de pago simulado con botón `Pagar y confirmar`.
- `Estado`: progreso, historial de estados, folio y sondeo.
- `Avisos`: avisos locales generados al pasar a `LISTO`.
- `Perfil`: datos del usuario y cerrar sesión.

## 10. Validaciones

- Formularios: campos obligatorios, longitudes, rangos y mensajes del backend.
- Precio numérico `>= 0` con hasta dos decimales.
- Correo válido; contraseña de al menos 8 caracteres.
- Fecha de menú no duplicada; producto de menú debe existir; precio de menú obligatorio.
- Pedido de mostrador: al menos un ítem, cantidades `>= 1`, productos activos/disponibles.
- Pago simulado: solo pedido propio `PENDIENTE` de tipo `ANTICIPADO`; 409 si cambió de estado.
- 401 cierra sesión; 403/404/409 muestran mensaje sin cambiar de pantalla.
- Después de una escritura correcta se recarga la vista afectada.

## 11. Seguridad

- Autorización real en backend: ADMIN para administración/menú; CAJA para mostrador, pago real, cancelación y entregas; CLIENTE dueño para pago simulado y cancelación de `PENDIENTE`; COCINA para transiciones de preparación y entregas. ADMIN no cobra, cancela ni ejecuta transiciones.
- `CLIENTE` nunca puede pagar pedidos ajenos ni acceder a pedidos archivados.
- El token JWT permanece solo en memoria y se envía como `Bearer`.
- No se envían tarjetas, credenciales innecesarias ni secretos.
- Los archivados no se exponen a roles operativos ni al cliente.

## 12. Pruebas necesarias

### Backend

- Migración V5 contra MySQL real y `ddl-auto: validate`.
- Resumen ADMIN con conteos correctos.
- Búsqueda por nombre, case-insensitive y combinada con categoría.
- Menú del día: duplicado, publicación, precios, especial/disponible y consulta pública.
- Pago simulado: 200/201, estado `PAGADO`, `Pago SIMULADO`, dueño correcto, 403 ajeno, 409 inválido.
- Mostrador: creación pagada en efectivo, tipo `MOSTRADOR`, precio vigente, 400 sin ítems, 403 para CLIENTE/COCINA.
- Archivado: invisibilidad para CLIENTE/CAJA/COCINA y consulta ADMIN.
- Transiciones vigentes y rechazo de saltos.
- `mvnw.cmd test` y `mvnw.cmd package`.

### Frontend

- Navegación exacta por rol y ausencia de acciones ajenas.
- ADMIN: resumen, formularios, menú del día y archivo sin acciones de cliente.
- CAJA: captura con búsqueda/filtro/cantidades, cobro mostrador, reintento, cancelación, corte con `SIMULADO` y entregas.
- COCINA: datos nuevos, orden, retraso, refresco/aviso de conexión y transiciones.
- CLIENTE: menú del día, búsqueda, etiquetas, carrito, mínimo de 10 minutos, pago simulado, avisos, historial y perfil.
- `dart format .`, `flutter analyze`, `flutter test`, `flutter build web` y HTTP 200 en `:5173`.

## 13. Criterios de aceptación

- Cada rol ve únicamente sus operaciones; no hay textos “No disponible” ni acciones deshabilitadas ajenas al rol.
- ADMIN no puede crear pedidos ni cobrar desde su interfaz.
- CAJA no ve administración ni tablero de cocina; COCINA no ve cobro ni cancelación; CLIENTE no ve operaciones internas.
- El cliente puede pagar simuladamente y su pedido pasa a `PAGADO`, visible en cocina y corte.
- El pedido de mostrador se crea y cobra en un solo paso y aparece en cocina como `MOSTRADOR`.
- El menú del día permite fecha, publicación,precio por día, especiales y disponibilidad.
- Los datos existentes quedan archivados/desactivados sin borrado físico.
- Las verificaciones de backend y frontend terminan en verde.
- No se realizan commits ni pushes sin autorización.

## 14. Impacto en documentación

- Declarar esta spec como prevalente en `specs/007`, `specs/008`, `specs/frontend`, `specs/menu`, `specs/pedidos` y `specs/caja`.
- Actualizar `docs/endpoints-api.md` con los nuevos endpoints, parámetros, roles y códigos de error.
- Actualizar `docs/DESIGN.md` con la matriz por rol, diez pantallas del cliente y avisos locales.
- Actualizar `AGENTS.md`, `docs/AGENTS.md`, `docs/sprints.md` y `docs/bitacora-desarrollo.md` con el nuevo estado y la migración V5.
