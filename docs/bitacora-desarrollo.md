# Bitácora de desarrollo

Registro de los avances del proyecto. Cada módulo se cierra con sus pruebas
ejecutadas y queda pendiente de autorización para continuar.

Estado general: **Sprints 0 a 6 completados y verificados** · Ampliación 009 implementada y verificada con **ADMIN solo administra** y ampliación 010 (30/11/2026) implementada y verificada con limpieza física controlada, eliminación ADMIN y `Terminado` en cocina: backend 170 pruebas en verde y `mvnw.cmd package` BUILD SUCCESS; frontend 44 pruebas, `flutter analyze` sin issues y `flutter build web` OK. HTTP 200 en `:5173`, E2E 009 con 56 chequeos y E2E 010 con 20 chequeos, sin fallos. MySQL limpio (4 usuarios protegidos, resto 0); pendientes de revisión visual y commit autorizado.

---

## Sprint 0 — Base transversal: Flyway, seguridad JWT y autenticación (17/11/2026)

### Objetivo

Integrar Flyway, establecer la estructura de paquetes del backend, implementar
la autenticación con JWT y la gestión de usuarios administrados por rol ADMIN.

### Spec asociada

`specs/autenticacion-usuarios/spec.md` (creada en este sprint)

### Archivos creados

| Archivo | Contenido |
|---|---|
| `specs/autenticacion-usuarios/spec.md` | Especificación del módulo |
| `backend/src/main/resources/db/migraciones/V1__crear_tabla_usuarios.sql` | Migración inicial (tabla `usuarios`) |
| `backend/.../entity/Rol.java`, `entity/Usuario.java` | Entidad y catálogo de roles |
| `backend/.../repository/UsuarioRepository.java` | Acceso a datos |
| `backend/.../dto/` (7 archivos) | SolicitudRegistro, SolicitudLogin, SolicitudCreacionUsuario, SolicitudActualizacionUsuario, RespuestaUsuario, RespuestaLogin, RespuestaError |
| `backend/.../security/ServicioJwt.java` | Generación/validación de tokens (jjwt 0.13.0) |
| `backend/.../security/ServicioDetallesUsuario.java` | UserDetailsService con roles y cuenta desactivada |
| `backend/.../security/FiltroJwt.java` | Filtro Bearer por petición |
| `backend/.../config/ConfiguracionSeguridad.java` | SecurityFilterChain, CORS dev, BCrypt |
| `backend/.../config/InicializadorBaseDatos.java` | Crea el primer ADMIN si la tabla está vacía |
| `backend/.../service/ServicioAutenticacion.java` | Registro (solo CLIENTE) e inicio de sesión |
| `backend/.../service/ServicioUsuario.java` | CRUD de usuarios con reglas de negocio |
| `backend/.../controller/ControladorAutenticacion.java` | `/api/auth/registro`, `/login`, `/me` |
| `backend/.../controller/ControladorUsuario.java` | `/api/usuarios` (ADMIN) |
| `backend/.../exception/ExcepcionNegocio.java`, `ManejadorErrores.java` | Errores centralizados en español |
| `backend/src/test/.../security/ServicioJwtTests.java` | 6 pruebas unitarias de JWT |
| `backend/src/test/.../controller/ControladorAutenticacionTests.java` | 9 pruebas de integración MockMvc |

### Archivos modificados

- `backend/pom.xml`: `spring-boot-starter-security`, `spring-boot-starter-flyway`,
  `flyway-mysql`, `jjwt-api/impl/jackson 0.13.0` (justificación comentada en el pom).
- `backend/src/main/resources/application.yaml`: Flyway (`classpath:db/migraciones`),
  `jwt.secreto` (${JWT_SECRET}), `jwt.expiracion-minutos: 480`.

### Endpoints agregados

| Método | Ruta | Acceso |
|---|---|---|
| POST | `/api/auth/registro` | público (rol CLIENTE) |
| POST | `/api/auth/login` | público |
| GET | `/api/auth/me` | autenticado |
| GET | `/api/usuarios` | ADMIN |
| POST | `/api/usuarios` | ADMIN |
| PUT | `/api/usuarios/{id}` | ADMIN |

### Pruebas ejecutadas

```cmd
cd backend
set DB_PASSWORD=...   (de database/.env)
set JWT_SECRET=...    (>=32 caracteres)
mvnw.cmd test      → Tests run: 16, Failures: 0, Errors: 0, Skipped: 0  BUILD SUCCESS
mvnw.cmd package   → BUILD SUCCESS (jar backend-0.0.1-SNAPSHOT.jar)
```

La migración `V1` se aplicó en la BD real (`flyway_schema_history.success = 1`).

### Decisiones tomadas

1. **Flyway desde el inicio** (aprobado por el equipo): migraciones en
   `src/main/resources/db/migraciones/`, nunca editar una migración ya aplicada.
2. **JWT con jjwt 0.13.0** (aprobado): secreto solo por variable de entorno
   `JWT_SECRET`, expiración 480 minutos.
3. **Primer admin** por `InicializadorBaseDatos`: solo si la tabla está vacía y
   existe `ADMIN_PASSWORD` (opcional `ADMIN_CORREO`, por defecto
   `admin@cafeitsh.mx`). Sin contraseña por defecto en el repositorio.
4. **Sin borrado físico de usuarios**: desactivación (`activo=false`); un ADMIN
   no puede desactivar su propia cuenta.
5. **Jackson**: Spring Boot 4 autoconfigura Jackson 3 (`tools.jackson`); en los
   tests se instancia Jackson 2 directamente (llega con `jjwt-jackson`).
6. **Registro público solo CLIENTE** → decisión **cerrada y aprobada** por el
   equipo: se mantiene el registro público de clientes (spec §4).

### Pendientes / notas para el siguiente sprint

- ~~Definir si se mantiene el registro público de clientes~~ → cerrado: se mantiene.
- CORS solo permite orígenes de desarrollo (`localhost:3000/5173/8080/8081`);
  restringir antes de producción.
- Los tests de integración crean usuarios de prueba con sufijo único; corren
  contra la BD real `cafeitsh_db` (no hay BD de pruebas separada ni Testcontainers).

---

## Sprint 1 — Menú: categorías y productos (19/11/2026)

### Objetivo

Exponer el menú público (categorías y productos visibles) y el CRUD
administrativo de categorías y productos, con reglas de disponibilidad y
sin borrado físico.

### Spec asociada

`specs/menu/spec.md` (creada y aprobada en este sprint; §5 se actualizó
durante la implementación para documentar los GET de administración).

### Archivos creados

| Archivo | Contenido |
|---|---|
| `specs/menu/spec.md` | Especificación del módulo |
| `backend/.../resources/db/migraciones/V2__crear_tablas_menu.sql` | Tablas `categorias` y `productos` |
| `backend/.../entity/Categoria.java`, `entity/Producto.java` | Entidades (`activa`, `disponible`) |
| `backend/.../repository/CategoriaRepository.java`, `ProductoRepository.java` | Acceso a datos y consultas JPQL del menú público |
| `backend/.../dto/` (7 archivos) | SolicitudCategoria, SolicitudActualizacionCategoria, SolicitudProducto, SolicitudActualizacionProducto, RespuestaCategoria, RespuestaCategoriaResumen, RespuestaProducto |
| `backend/.../service/ServicioMenu.java` | Menú público (solo lo visible) |
| `backend/.../service/ServicioCategoria.java` | CRUD de categorías con reglas |
| `backend/.../service/ServicioProducto.java` | CRUD de productos con reglas |
| `backend/.../controller/ControladorMenu.java` | Endpoints públicos `/api/menu/**` |
| `backend/.../controller/ControladorCategoria.java` | `/api/categorias` (ADMIN) |
| `backend/.../controller/ControladorProducto.java` | `/api/productos` (ADMIN) |
| `backend/src/test/.../service/ServicioCategoriaTests.java` | 8 pruebas unitarias |
| `backend/src/test/.../service/ServicioProductoTests.java` | 8 pruebas unitarias |
| `backend/src/test/.../controller/ControladorMenuTests.java` | 13 pruebas de integración MockMvc |

### Archivos modificados

- `backend/.../config/ConfiguracionSeguridad.java`: `GET /api/menu/**`
  público; `/api/categorias/**` y `/api/productos/**` requieren rol ADMIN.
- `backend/.../exception/ExcepcionNegocio.java`: mapa opcional `campos`
  para 400 con detalle (spec §6).
- `backend/.../exception/ManejadorErrores.java`: manejo de
  `MethodArgumentTypeMismatchException` (400 con `campos.<param>`) y de
  `NoResourceFoundException` (404; antes el handler genérico devolvía 500
  en rutas inexistentes).

### Endpoints agregados

| Método | Ruta | Acceso |
|---|---|---|
| GET | `/api/menu/categorias` | público (solo `activa=true`) |
| GET | `/api/menu/productos` | público (solo `disponible=true` en categorías activas) |
| GET | `/api/menu/productos?categoria=id` | público; categoría inexistente/inactiva → 404 |
| GET | `/api/categorias` | ADMIN (lista completa, incluye inactivas) |
| POST | `/api/categorias` | ADMIN → 201 |
| PUT | `/api/categorias/{id}` | ADMIN (incluye reactivación con `activa:true`) |
| PUT | `/api/categorias/{id}/desactivar` | ADMIN |
| GET | `/api/productos` | ADMIN (lista completa, incluye no disponibles) |
| POST | `/api/productos` | ADMIN → 201 |
| PUT | `/api/productos/{id}` | ADMIN (incluye reactivación con `disponible:true`) |
| PUT | `/api/productos/{id}/desactivar` | ADMIN |

No hay endpoints DELETE: la desactivación es borrado lógico por bandera.

### Pruebas ejecutadas

```cmd
cd backend
set DB_PASSWORD=...   (de database/.env)
set JWT_SECRET=...    (>=32 caracteres)
mvnw.cmd test      → Tests run: 45, Failures: 0, Errors: 0, Skipped: 0  BUILD SUCCESS
mvnw.cmd package   → BUILD SUCCESS (jar backend-0.0.1-SNAPSHOT.jar)
```

Desglose: 16 de Sprint 0 + 16 unitarias (servicios) + 13 de integración
de menú. La migración `V2` quedó aplicada (Flyway reporta versión 2).

### Decisiones tomadas

1. **Banderas de estado**: producto `disponible`, categoría `activa`.
   "Desactivar" = poner la bandera en `false`; nunca `DELETE`.
2. **Categoría con productos disponibles no se puede desactivar** → 400
   (hay que desactivarlos o moverlos primero).
3. **GET de administración** (`GET /api/categorias`, `GET /api/productos`):
   implícitos en el requisito de "CRUD" y documentados en la spec §5 —
   el panel admin debe ver también los registros desactivados.
4. **El menú público no expone `activa`**: DTO nuevo
   `RespuestaCategoriaResumen(id, nombre)`; los endpoints de admin sí
   usan `RespuestaCategoria(id, nombre, activa)`.
5. **Errores de negocio con detalle**: `ExcepcionNegocio` con mapa
   `campos` (ej. `categoriaId` inválido → 400 con el detalle, spec §6).
6. **`?categoria=abc` → 400** con `campos.categoria` vía handler de
   `MethodArgumentTypeMismatchException`.
7. **Rutas inexistentes → 404**: nuevo handler de
   `NoResourceFoundException` (descubierto con las pruebas: el handler
   genérico las devolvía como 500 "Error interno del servidor").
8. **Reactivación** por `PUT` general con `activa:true` /
   `disponible:true`: la spec §5 no define endpoints `/activar`.
9. **Duplicados de nombre** con collation `utf8mb4_unicode_ci`
   (insensible a mayúsculas, sensible a acentos): verificado contra la
   BD real → 409.

### Pendientes / notas para el siguiente sprint

- Imágenes de producto: fuera del Sprint 1. Si se requieren, migración
  `V3` con `imagen_url` nullable (enfoque por URL, ya decidido).
- CORS sigue restringido a orígenes de desarrollo; restringir antes de
  producción.
- El menú público consulta las tablas en cada petición (sin caché): si el
  rendimiento lo pide, evaluar caché en un sprint futuro.

---

## Sprint 2 — Pedidos: creación y consulta (20/11/2026)

### Objetivo

Implementar el registro de pedidos anticipados por el cliente (estado inicial
`PENDIENTE`) con validación de la ventana de entrega dentro del horario de
servicio y captura del precio vigente, y la consulta de pedidos por rol. Las
transiciones de estado (pago, cancelación, preparación, listo, entregado) se
difieren a los Sprints 3 y 4 según el plan.

### Spec asociada

`specs/pedidos/spec.md` (ajustada a la regla de ventana/horario aprobada con la patrocinadora).

### Decisiones de negocio aplicadas (aprobadas/ajustadas)

1. **Ventana de entrega y horario de servicio:** el cliente elige `fechaHoraEntrega`, **mismo día**,
   zona `America/Mexico_City`. El pedido se realiza dentro del horario de servicio
   (`horaApertura <= ahora < horaCierre`) y la entrega debe cumplir
   `entrega >= ahora + tiempoPreparacionMinutos` (lead), `entrega <= horaCierre - margenCierreMinutos`
   y estar dentro del horario de servicio. Si `ahora + tiempoPreparacionMinutos` es anterior a la
   apertura del mismo día, el mínimo efectivo es `horaApertura`. La hora **no** exige alineación a
   una grilla/franja exacta (p. ej. múltiplos de 10 minutos).
2. **Configuración:** `cafeitsh.horario-apertura` (`08:00`), `cafeitsh.horario-cierre` (`20:00`),
   `cafeitsh.tiempo-preparacion-minutos` (`15`), `cafeitsh.margen-cierre-minutos` (`15`) en
   `application.yaml` (horario único diario).
3. **Inmutabilidad:** pedido confirmado = creado en `PENDIENTE`; no se
   editan ítems, cantidades, hora ni total tras la creación.
4. **Sin límites de sistema:** no hay tope de ítems/monto en backend
   (capacidad sujeta a operación/cocina).
5. **Precio vigente:** `precioUnitario` y `subtotal` por ítem y `total`
   del pedido se capturan al crear y no se recalculan.
6. **Método de pago preferido:** intención opcional `EFECTIVO_EN_CAJA`
   (sin datos de tarjeta). No equivale a pago confirmado; el cobro real
   lo registra CAJA en Sprint 3 (`PENDIENTE -> PAGADO`).
7. **Estados y flujo:** catálogo fijo sin cambios. Creación en
   `PENDIENTE`; preparación solo con pedido `PAGADO` (COCINA pasa a
   `EN_PREPARACION` cuando hay capacidad, Sprint 4). No se exponen
   endpoints de transición en este sprint.
8. **Cancelación (regla definida):** solo antes de pagar/preparar
   (`PENDIENTE`), por CLIENTE dueño y/o CAJA/ADMIN; no cancelable en
   `EN_PREPARACION`, `LISTO`, `ENTREGADO`. Endpoint/transición diferidos
   a Sprint 3 (salvo autorización explícita posterior).
9. **Visibilidad:** CLIENTE solo sus pedidos; CAJA, COCINA y ADMIN
   consultan todos.

### Archivos creados

| Archivo | Contenido |
|---|---|
| `specs/pedidos/spec.md` | Especificación del módulo de pedidos |
| `backend/.../resources/db/migraciones/V3__crear_tablas_pedidos.sql` | Tablas `pedidos` y `pedido_items` |
| `backend/.../entity/EstadoPedido.java`, `MetodoPagoPreferido.java`, `Pedido.java`, `PedidoItem.java` | Entidades y catálogos |
| `backend/.../repository/PedidoRepository.java`, `PedidoItemRepository.java` | Acceso a datos y consultas con detalle |
| `backend/.../dto/SolicitudItemPedido.java`, `SolicitudCreacionPedido.java` | DTOs de entrada |
| `backend/.../dto/RespuestaClientePedido.java`, `RespuestaItemPedido.java`, `RespuestaPedido.java` | DTOs de salida |
| `backend/.../service/ServicioPedido.java` | Reglas de ventana/horario, disponibilidad, precio vigente, visibilidad |
| `backend/.../controller/ControladorPedido.java` | Endpoints de creación y consulta |
| `backend/src/test/.../service/ServicioPedidoTests.java` | 17 pruebas unitarias de reglas de ventana y servicio |
| `backend/src/test/.../controller/ControladorPedidoTests.java` | 9 pruebas de integración MockMvc |

### Archivos modificados

- `backend/src/main/resources/application.yaml`: propiedades `cafeitsh.horario-apertura`,
  `cafeitsh.horario-cierre`, `cafeitsh.tiempo-preparacion-minutos`, `cafeitsh.margen-cierre-minutos`.
- `backend/.../config/ConfiguracionSeguridad.java`: `POST /api/pedidos`
  solo CLIENTE; `GET /api/pedidos` y `GET /api/pedidos/**` autenticados
  (la propiedad/rol se valida en servicio).
- `backend/.../exception/ManejadorErrores.java`: manejo de
  `HttpMessageNotReadableException` → 400 en español (cuerpos/tipos
  inválidos).

### Endpoints agregados

| Método | Ruta | Acceso |
|---|---|---|
| POST | `/api/pedidos` | CLIENTE (crea en `PENDIENTE`, 201) |
| GET | `/api/pedidos` | autenticado (CLIENTE: propios; CAJA/COCINA/ADMIN: todos) |
| GET | `/api/pedidos/{id}` | autenticado (CLIENTE solo dueño; 403 si ajeno; 404 si no existe) |

No se agregan endpoints DELETE ni de edición/transición de estado.

### Pruebas ejecutadas

**Implementación inicial (regla anterior 10–20 min, verificada):**
`mvnw.cmd test` → Tests run: 70, Failures: 0, Errors: 0, Skipped: 0 (BUILD SUCCESS);
`mvnw.cmd package` → BUILD SUCCESS, con `V3` aplicada en MySQL real (puerto 3307).

**Ajuste de regla (apertura/cierre/lead/margen configurables, sin alineación a grilla):**
spec, servicio, configuración, pruebas y documentación actualizados y re-verificados en esta sesión:
```cmd
cd backend
set DB_PASSWORD=<valor de database/.env>
set JWT_SECRET=<secreto >= 32 caracteres>
mvnw.cmd test      → Tests run: 71, Failures: 0, Errors: 0, Skipped: 0  BUILD SUCCESS
mvnw.cmd package   → BUILD SUCCESS (jar backend-0.0.1-SNAPSHOT.jar)
```
Pruebas contra MySQL real en Docker (puerto 3307) con `V3` aplicada. Se ajustó una aserción unitaria de texto (`"mismo"`) por codificación de salida en consola Windows; la regla validada se mantiene.

### Decisiones técnicas tomadas

1. **V3 nueva, sin tocar V1/V2:** `pedidos` y `pedido_items` con FKs a
   `usuarios` y `productos`, checks de cantidades/precios e índices de
   consulta; sin tabla `pagos` (Sprint 3).
2. **Validación de ventana en servicio:** cálculo con
   `America/Mexico_City` y parámetros configurables (apertura, cierre, lead, margen);
   método de validación de paquete para pruebas unitarias deterministas.
3. **Precio histórico:** se copia `precio` del producto a
   `precio_unitario`/`subtotal` al crear (no se recalcula).
4. **Consultas con fetch join + DISTINCT** para cargar usuario, ítems y
   productos sin N+1 y sin duplicados por colección.
5. **Integración de pedidos con horario de prueba amplio** (`00:00`–`23:59`, lead/margen 15)
   para disponer de ventana válida al ejecutar en cualquier hora del día, manteniendo la regla
   de negocio en el servicio.

### Pendientes / notas para el siguiente sprint

- Ejecutar `mvnw.cmd test` y `mvnw.cmd package` del ajuste de regla y registrar resultados.
- Ratificar con la patrocinadora las decisiones vigentes (horario/lead/margen configurables,
  sin exigir grilla exacta, cancelación solo en `PENDIENTE` diferida a Sprint 3, método
  `EFECTIVO_EN_CAJA` como intención).
- Sprint 3 (Caja): transición `PENDIENTE -> PAGADO`, cancelación según
  reglas aprobadas, corte básico y tabla `pagos` si aplica; definir
  manejo de pedidos `PAGADO` que cocina no pueda preparar.
- Sprint 4 (Cocina): transiciones `PAGADO -> EN_PREPARACION -> LISTO`
  y definición de quién marca `ENTREGADO`.
- CORS sigue restringido a orígenes de desarrollo.

---

## Sprint 3 — Caja: pago, cancelación y corte básico (23/11/2026)

### Objetivo

Implementar el flujo de caja: registro de pago PENDIENTE -> PAGADO por CAJA/ADMIN, cancelación controlada por rol/estado con auditoría, y corte básico diario en zona America/Mexico_City.

### Spec asociada

specs/caja/spec.md (aprobada).

### Archivos creados

| Archivo | Contenido |
|---|---|
| specs/caja/spec.md | Especificación del módulo de caja |
| ackend/.../db/migraciones/V4__crear_tabla_pagos_y_auditoria_cancelacion.sql | Tabla pagos y campos de auditoría de cancelación/reembolso en pedidos |
| ackend/.../entity/MetodoPago.java, Pago.java | Catálogo de pago real y entidad de pago |
| ackend/.../repository/PagoRepository.java | Consultas de pagos y rango por fecha |
| ackend/.../dto/SolicitudRegistroPago.java, SolicitudCancelacionPedido.java | DTOs de entrada |
| ackend/.../dto/RespuestaPago.java, RespuestaCancelacionPedido.java, RespuestaDesglosePago.java, RespuestaCanceladosCorte.java, RespuestaCorteCaja.java | DTOs de salida |
| ackend/.../service/ServicioCaja.java | Reglas de pago, cancelación, reembolso manual y corte |
| ackend/.../controller/ControladorCaja.java | Endpoints de pago, cancelación y corte |
| ackend/src/test/.../service/ServicioCajaTests.java | Pruebas unitarias |
| ackend/src/test/.../controller/ControladorCajaTests.java | Pruebas de integración MockMvc |

### Archivos modificados

- ackend/.../entity/MetodoPagoPreferido.java: agrega TRANSFERENCIA.
- ackend/.../entity/Pedido.java: campos de cancelación/reembolso manual y relación con pagos.
- ackend/.../dto/RespuestaPedido.java, service/ServicioPedido.java: incluyen pago y cancelacion cuando aplica.
- ackend/.../repository/PedidoRepository.java: consulta de cancelados por rango.
- ackend/.../config/ConfiguracionSeguridad.java: reglas para /api/pedidos/*/pago, /api/pedidos/*/cancelar, /api/caja/**.
- ackend/src/test/.../service/ServicioPedidoTests.java: constructor actualizado con PagoRepository.

### Pruebas ejecutadas

```cmd
cd backend
set DB_PASSWORD=<valor de database/.env>
set JWT_SECRET=<secreto >= 32 caracteres>
mvnw.cmd test      → Tests run: 83, Failures: 0, Errors: 0, Skipped: 0  BUILD SUCCESS
mvnw.cmd package   → BUILD SUCCESS (jar backend-0.0.1-SNAPSHOT.jar)
```

### Decisiones tomadas

- Métodos aceptados: EFECTIVO y TRANSFERENCIA; sin datos de tarjeta ni integración bancaria.
- Intención metodoPagoPreferido ampliada a EFECTIVO_EN_CAJA y TRANSFERENCIA; pago real en tabla pagos.
- Cancelación: CLIENTE solo PENDIENTE propio; CAJA/ADMIN PENDIENTE o PAGADO antes de EN_PREPARACION; no cancelable en estados posteriores. Motivo/actor/fecha obligatorios.
- Sin reembolsos automáticos ni ajustes de monto; se registra constancia manual de reembolso cuando aplica.
- Corte básico diario por fecha de pago en America/Mexico_City: solo pagados del día, desglose por método y contador informativo de cancelados sin sumar al ingreso neto; sin rangos.

---

## Sprint 4 — Cocina: vista de pendientes y transiciones (24–25/11/2026)

### Estado

**Completado y verificado el 25/11/2026.** Suite completa y `mvnw.cmd package`
ejecutados contra MySQL real en Docker (puerto 3307) con 99 pruebas en verde.
Código integrado en `main`; solo queda Sprint 5.

### Objetivo

Exponer los pedidos pagados pendientes de preparación e implementar las
transiciones `PAGADO -> EN_PREPARACION -> LISTO -> ENTREGADO`, sin saltos de
estado, con autorización verificada en backend.

### Spec asociada

`specs/cocina/spec.md` (creada y aprobada en este sprint con las decisiones
resueltas con la patrocinadora).

### Archivos creados

| Archivo | Contenido |
|---|---|
| `specs/cocina/spec.md` | Especificación del módulo de cocina |
| `backend/.../service/ServicioCocina.java` | Vista de pendientes y reglas de transición por rol/estado |
| `backend/.../controller/ControladorCocina.java` | Endpoints de vista y transiciones |
| `backend/src/test/.../service/ServicioCocinaTests.java` | 9 pruebas unitarias |
| `backend/src/test/.../controller/ControladorCocinaTests.java` | 5 pruebas de integración MockMvc |

### Archivos modificados

- `backend/.../repository/PedidoRepository.java`: consulta
  `buscarPendientesPreparacion()` con estados `PAGADO` ordenados por
  `fechaHoraEntrega` y `id`; además `findByIdParaActualizar` con
  `@Lock(LockModeType.PESSIMISTIC_WRITE)` para pago, cancelación y transiciones.
- `backend/.../config/ConfiguracionSeguridad.java`: `GET /api/cocina/**` para
  COCINA/ADMIN; `POST /api/pedidos/*/en-preparacion` y `/listo` para
  COCINA/ADMIN; `POST /api/pedidos/*/entregado` para COCINA/CAJA/ADMIN. Las
  respuestas 401/403 usan `RespuestaError.simple` serializado con Jackson 3.
- `backend/.../service/ServicioCaja.java`: usa el bloqueo al pagar/cancelar y
  excluye del corte los pagos cuyo pedido fue cancelado.
- `backend/.../service/ServicioCocina.java`: usa el bloqueo en `transicionar`.
- `backend/.../dto/RespuestaError.java`: `@JsonInclude(NON_NULL)` para no exponer
  `campos` vacío.
- `backend/src/test/...`: stubs/verificaciones del repositorio con bloqueo,
  cobertura de ADMIN en cocina, corte con pago cancelado y protección de fechas
  cercanas al cierre (`assumeTrue`).
- `docs/sprints.md`, `AGENTS.md`, `docs/guia-colaborador.md`, `README.md`: estado y endpoints.

### Endpoints agregados

| Método | Ruta | Acceso |
|---|---|---|
| GET | `/api/cocina/pedidos` | COCINA/ADMIN (pedidos `PAGADO`) |
| POST | `/api/pedidos/{id}/en-preparacion` | COCINA/ADMIN (`PAGADO -> EN_PREPARACION`) |
| POST | `/api/pedidos/{id}/listo` | COCINA/ADMIN (`EN_PREPARACION -> LISTO`) |
| POST | `/api/pedidos/{id}/entregado` | COCINA/CAJA/ADMIN (`LISTO -> ENTREGADO`) |

### Pruebas ejecutadas

```cmd
cd backend
set DB_PASSWORD=<valor de database/.env>
set JWT_SECRET=<secreto >= 32 caracteres>
mvnw.cmd test      → Tests run: 99, Failures: 0, Errors: 0, Skipped: 0  BUILD SUCCESS
mvnw.cmd package   → Tests run: 99, Failures: 0, Errors: 0, Skipped: 0  BUILD SUCCESS
```

`mvnw.cmd package` generó `backend\target\backend-0.0.1-SNAPSHOT.jar`. Ejecutado
contra MySQL real en Docker (`cafeitsh-mysql`, host `3307`) y Flyway `V1`–`V4`
aplicadas. Durante la verificación se corrigió el import de `ObjectMapper` en
`ConfiguracionSeguridad`: Spring Boot 4 usa Jackson 3 (`tools.jackson.databind`),
mientras los tests instancian Jackson 2 directamente. El ADMIN inicial se validó
en una BD temporal limpia (`cafeitsh_init_test`, eliminada después); la BD
principal conserva los datos generados por las suites y no se borraron filas.

### Decisiones tomadas

1. **Puerta de cocina:** solo pedidos `PAGADO` pueden pasar a `EN_PREPARACION`.
2. **Sin saltos:** `PAGADO -> EN_PREPARACION -> LISTO -> ENTREGADO`; otro origen
   o destino devuelve 409 y no modifica el pedido.
3. **Roles:** COCINA y ADMIN gestionan preparación/listo; COCINA, CAJA y ADMIN
   registran la entrega.
4. **Vista:** `GET /api/cocina/pedidos` devuelve solo pedidos `PAGADO`, ordenados
   por hora de entrega; sin notificaciones automáticas en este sprint.
5. **Sin migración nueva:** se reutiliza `pedidos.actualizadoEn`; no se añadió
   auditoría específica de cocina.
6. **Cancelación sin cambios:** un pedido `PAGADO` que cocina no pueda preparar
   se cancela desde caja antes de iniciar preparación, según `specs/caja/spec.md`.
7. **Concurrencia:** pago, cancelación y transiciones usan `findByIdParaActualizar`
   con bloqueo pesimista para evitar dos operaciones simultáneas sobre el mismo pedido.
8. **Corte:** un pago perteneciente a un pedido cancelado se contabiliza solo en
   `cancelados`; no suma al total ni a `cantidadPagos` del corte.
9. **Errores uniformes:** 401 y 403 devuelven `{mensaje, timestamp}` a través de
   `RespuestaError.simple`, sin el campo `campos`.
10. **Pruebas de integración:** se protegió el helper de fechas con `assumeTrue`
    cuando la ventana de cierre es menor a 15 minutos; en la ejecución real no
    hubo omitidos.

### Pendientes / notas

- Sprint 5: crear `docs/endpoints-api.md` con los contratos para el frontend y
  revisar la configuración de CORS para producción; no se hicieron cambios de
  CORS en este sprint.
- El frontend sigue sin proyecto Flutter.
- Los datos generados por las suites permanecen en `cafeitsh_db`; no se borraron.
- `database/.env.example` conserva valores de ejemplo, nunca credenciales reales.

---

## Auditoría documental (25/11/2026)

Se revisó el repositorio completo contra la documentación y las especificaciones. El backend queda verificado hasta el Sprint 4 inclusive: 27 endpoints, 4 migraciones Flyway (`V1`–`V4`) y 99 pruebas en verde con `mvnw.cmd test` y `mvnw.cmd package`. El backend arrancó correctamente y respondieron `GET /api/prueba` y `GET /api/menu/categorias`.

Correcciones aplicadas (solo documentación, sin cambios de código, migraciones, CORS, base de datos ni secretos):

- `docs/sprints.md`: nombre real de `V1`, catálogo de intención de pago ampliado, decisiones del Sprint 3 registradas y regla de arranque del Sprint 5.
- `README.md`: aclaración de alcance del Sprint 2 y del plan de frontend.
- `docs/bitacora-desarrollo.md`: bloque de comandos corregido y conteo de `ServicioCocinaTests` ajustado a 9.
- `specs/pedidos/spec.md`: `TRANSFERENCIA` añadida al catálogo de intención de pago.
- `specs/autenticacion-usuarios/spec.md`: campo `activo` documentado en las respuestas de usuario.
- `specs/caja/spec.md`: autorización descrita como `requestMatchers` + reglas de servicio.
- `specs/menu/spec.md`: regla de desactivación de categorías unificada.
- `docs/AGENTS.md`: paquete `exception/` añadido al árbol de la arquitectura.

Pendiente fuera del Sprint 4: Sprint 5 (sin spec aprobada), `docs/endpoints-api.md`, CORS de producción y proyecto Flutter. `.specify/memory/contitution.md` se conserva sin cambios.

Estado Git antes de esta corrección: `main` = `origin/main` @ `77ec8ae23bd0699606818d3fc6ee6aa62dd55883`, árbol limpio; `database/.env` ignorado y `backend/target/` ignorado.

---

## Sprint 5 — Cierre del backend (27/11/2026)

- **Objetivo:** documentar la API para el frontend y hacer configurable el CORS.
- **Spec asociada:** `specs/cierre/spec.md`.
- **Archivos creados:** `specs/cierre/spec.md`, `docs/endpoints-api.md`, `backend/src/test/java/com/cafeitsh/backend/config/ConfiguracionCorsTests.java`.
- **Archivos modificados:** `ConfiguracionSeguridad.java` (orígenes CORS leídos de propiedad), `application.yaml` (`cafeitsh.cors.origenes-permitidos`), `docs/sprints.md`.
- **Endpoints agregados:** ninguno.
- **Migraciones:** ninguna.
- **Decisiones:** el frontend aún no tiene dominio, así que la lista por defecto conserva `localhost` (3000, 5173, 8080, 8081); se sustituirá por configuración al desplegar. Nunca `*`. Sin `PATCH`. Sin estadísticas ni reportes extra.
- **Pruebas ejecutadas:** pendiente. No se pudo ejecutar `mvnw.cmd test` ni `mvnw.cmd package` porque Docker Desktop no estaba disponible y MySQL no escuchaba en el puerto 3307. `database/.env` sí existe en este equipo; su contenido no se leyó ni se registró.
- **Pendientes:** ejecutar la verificación completa con MySQL arriba y registrar el resultado aquí.

---

## Sprint 6 — Frontend móvil (27/11/2026)

- **Objetivo:** crear la app Flutter con las diez pantallas de la guía móvil compartida, consumiendo la API real del backend.
- **Spec asociada:** `specs/frontend/spec.md` (aprobada el 27/11/2026).
- **Rama de trabajo:** `sprint-6-frontend`, creada desde `sprint-5-cierre`; sin commit todavía.
- **Archivos creados:** proyecto en `frontend/`; `specs/frontend/spec.md`; configuración, red, modelos, estado, repositorios, tema, widgets, pantallas y pruebas bajo `frontend/lib/` y `frontend/test/`.
- **Archivos modificados:** `docs/sprints.md`, `frontend/pubspec.yaml`, `frontend/web/index.html`, `frontend/analysis_options.yaml`; `frontend/lib/main.dart` y `frontend/test/widget_test.dart` reemplazados por código propio.
- **Endpoints agregados:** ninguno. El frontend consume los 27 endpoints documentados en `docs/endpoints-api.md` (bienvenida, menú, pedidos, perfil y caja).
- **Migraciones:** ninguna.
- **Decisiones:** JWT propio sin Keycloak; pago en efectivo en caja sin tarjeta; token guardado solo en memoria; sin dependencias nuevas (HTTP con `dart:io`/`dart:html` según plataforma); búsqueda, calificaciones, tiempos estimados, tamaños, extras, favoritos, promociones, IVA, notificaciones push, QR, avisos, carrera, métodos de pago y contadores de perfil deshabilitados en la interfaz.
- **Pruebas ejecutadas:**
  - `flutter pub get` → dependencias resueltas.
  - `dart format .` → 41 archivos formateados, sin cambios pendientes.
  - `flutter analyze` → `No issues found!`.
  - `flutter test` → 10 pruebas en verde (carrito, validación de entrega, bienvenida/JWT, inicio/menú, carrito sin IVA, avisos, barra inferior).
  - `flutter run -d chrome --web-port 5173` → aplicación arrancada en Chrome y conectada al debug service; el proceso se terminó por el tiempo límite de la sesión.
- **Pendientes:** verificar flujos contra el backend con MySQL arriba; corregir la contradicción de `docs/AGENTS.md` y `AGENTS.md`, que todavía afirman que `frontend/` está vacío; ejecutar la verificación de Sprint 5 (`mvnw.cmd test` y `mvnw.cmd package`) cuando Docker esté disponible.
- **Notas:** Docker Desktop no estaba corriendo y el puerto 3307 no tenía MySQL escuchando, así que no fue posible arrancar el backend en esta sesión. No se borraron datos ni volúmenes y no se modificó `database/.env`.

---

## Integración frontend-backend y usuarios de prueba (28/11/2026)

- **Objetivo:** corregir el registro/login desde Flutter, uniformar el color azul de la primera pantalla y dejar usuarios funcionales por rol.
- **Archivos modificados:** `frontend/lib/core/red/cliente_api.dart`, `frontend/lib/ui/pantallas/pantalla_bienvenida.dart`, `backend/src/main/java/com/cafeitsh/backend/exception/ManejadorErrores.java`, `docs/sprints.md`.
- **Archivos creados:** `frontend/test/modelos/cliente_api_test.dart`.
- **Cambios:** `cabecerasParaCuerpo` agrega `Content-Type: application/json` cuando hay cuerpo; el manejador global devuelve 415 con mensaje en español para `HttpMediaTypeNotSupportedException`; Bienvenida usa `Scaffold.backgroundColor`, `SafeArea` y diseño adaptable con panel blanco.
- **Usuarios creados:** `admin@cafeitsh.mx / Admin123!` (ADMIN), `caja@cafeitsh.mx / Caja123!` (CAJA), `cocina@cafeitsh.mx / Cocina123!` (COCINA), `cliente@cafeitsh.mx / Cliente123!` (CLIENTE).
- **Pruebas ejecutadas:**
  - `dart format .` → 42 archivos, sin cambios pendientes.
  - `flutter analyze` → `No issues found!`.
  - `flutter test` → 13 pruebas en verde.
  - `mvnw.cmd test` → 102 pruebas, 0 fallos y 0 errores.
  - `mvnw.cmd package` → `BUILD SUCCESS`.
  - `POST /api/auth/login` → 200 para los cuatro usuarios creados.
- **Notas:** MySQL ya estaba arriba en `3307`; la BD contenía usuarios generados por pruebas anteriores, por lo que no se creó el administrador inicial automático y se usó un ADMIN de pruebas para crear los definitivos. No se borraron datos ni volúmenes. Backend arriba en PID `12416`. Sin commit.

---

## Rediseño visual del frontend (28/11/2026)

- **Objetivo:** aplicar la identidad visual indicada por el usuario a todo el frontend Flutter, manteniendo intactos backend, API, base de datos, modelos de negocio, controladores, servicios, repositorios y reglas de pedidos.
- **Spec asociada:** `specs/007-ui-redesign/spec.md` (aprobada el 28/11/2026). Sistema visual documentado en `docs/DESIGN.md`.
- **Rama de trabajo:** `sprint-6-frontend`; sin commit ni push.
- **Archivos creados:** `specs/007-ui-redesign/spec.md`, `docs/DESIGN.md`, `frontend/lib/ui/navegacion/destino_navegacion.dart`, `frontend/lib/ui/navegacion/experiencias_por_rol.dart`, `frontend/lib/ui/widgets/iconos_cafeteria.dart`, `frontend/lib/ui/widgets/tarjeta_cafeteria.dart`, `frontend/lib/ui/widgets/navegacion_lateral.dart`, `frontend/lib/ui/pantallas/pantalla_experiencia_rol.dart`, `frontend/test/ui/rediseno_test.dart`.
- **Archivos modificados:** `frontend/lib/ui/tema.dart`, `barra_inferior.dart`, `tarjeta_producto.dart`, `panel_estado.dart`, `fila_deshabilitada.dart`, `control_cantidad.dart`, `navegacion_principal.dart` y las diez pantallas del flujo del cliente. También se actualizaron `docs/sprints.md` y esta bitácora.
- **Cambios:** paleta obligatoria (`#0B1F44`, `#FF7A1A`, `#FFFFFF`, `#F6F8FC`, `#7A859A`, `#FDF0E5`), tarjetas y botones coherentes, iconos de Material unificados, navegación inferior en móvil y lateral desde 900 px, experiencias visuales diferenciadas por rol y bloque de pago simulado dentro del flujo de confirmación del cliente.
- **Decisiones respetadas:** pago simulado solo visual; backend sigue recibiendo `EFECTIVO_EN_CAJA`; anticipación mínima de 15 minutos; autorización real en backend; token JWT en memoria; búsqueda, avisos, QR, notificaciones y acciones no soportadas permanecen deshabilitadas; sin dependencias nuevas.
- **Endpoints agregados:** ninguno. Los paneles de roles solo consumen `GET /api/menu/productos` y `GET /api/pedidos`, ya documentados.
- **Migraciones:** ninguna.
- **Pruebas ejecutadas:**
  - `dart format .` → 49 archivos, sin cambios pendientes.
  - `flutter analyze` → `No issues found!`.
  - `flutter test` → 17 pruebas en verde (incluye paleta, destinos por rol, panel de administración y tablero de cocina responsivo).
  - `flutter build web` → `√ Built build/web`.
  - `flutter run -d chrome --web-port 5173` → HTTP 200 en `http://localhost:5173`, PID `4248`.
- **Pendientes:** revisión visual humana contra la imagen proporcionada, que no pudo ser leída por el modelo; verificación manual de los paneles de roles contra el backend con MySQL arriba; commit y push no autorizados.

## Paneles de roles en modo lectura (28/11/2026)

- **Objetivo:** sustituir los paneles visuales de ADMIN, CAJA y COCINA por vistas que muestren datos reales sin habilitar escrituras, pagos, cancelaciones ni transiciones de estado.
- **Spec asociada:** ampliación aprobada de `specs/007-ui-redesign/spec.md`; decisiones visuales en `docs/DESIGN.md`.
- **Rama de trabajo:** `sprint-6-frontend`; sin commit ni push.
- **Archivos creados:** `frontend/lib/modelos/categoria_admin.dart`, `frontend/lib/modelos/producto_admin.dart`, `frontend/lib/modelos/corte_caja.dart`, `frontend/lib/repositorios/repositorio_administracion.dart`, `frontend/lib/repositorios/repositorio_caja.dart`, `frontend/lib/repositorios/repositorio_cocina.dart`, `frontend/lib/ui/widgets/encabezado_rol.dart`, `frontend/lib/ui/pantallas/pantalla_administracion.dart`, `frontend/lib/ui/pantallas/pantalla_caja.dart`, `frontend/lib/ui/pantallas/pantalla_entregas.dart`, `frontend/lib/ui/pantallas/pantalla_cocina.dart`, `frontend/test/ui/panes_lectura_test.dart`.
- **Archivos modificados:** `frontend/lib/main.dart`, `frontend/lib/ui/pantallas/navegacion_principal.dart`, `frontend/lib/ui/pantallas/pantalla_mis_pedidos.dart`, `frontend/test/ui/rediseno_test.dart`, `docs/sprints.md`, `docs/endpoints-api.md` y esta bitácora.
- **Cambios:** ADMIN lista categorías, productos y usuarios reales con “Menú del día” deshabilitado; CAJA muestra corte real y entregas `LISTO`/`ENTREGADO`; COCINA muestra pedidos `PAGADO` con retraso visual cuando `DateTime.now()` supera `fechaHoraEntrega`. El cerrar sesión desde cualquier encabezado llama a `Sesion.cerrar()`; “Repetir pedido” solo aparece para `CLIENTE`.
- **Endpoints consumidos:** `GET /api/categorias`, `GET /api/productos`, `GET /api/usuarios`, `GET /api/caja/corte`, `GET /api/pedidos` y `GET /api/cocina/pedidos`. No se agregaron endpoints ni se cablearon `POST`/`PUT`.
- **Migraciones:** ninguna. Backend, DB y reglas de negocio sin cambios en esta tarea.
- **Documentación API:** se corrigieron en `docs/endpoints-api.md` los códigos reales de desactivación de categoría (400), categoría inexistente en productos (400 con `campos.categoriaId`), cancelación de cliente en estado inválido (403) y `Content-Type` no soportado (415).
- **Pruebas ejecutadas:**
  - `dart format .` → 61 archivos, 4 cambiados en la pasada final.
  - `flutter analyze` → `No issues found!`.
  - `flutter test` → 23 pruebas en verde.
  - `flutter build web` → `√ Built build/web`.
  - `flutter run -d chrome --web-port 5173` → HTTP 200 en `http://localhost:5173` tras reiniciar el servidor de desarrollo.
- **Pendientes:** revisión visual humana contra la imagen original; probar los seis `GET` manualmente con los cuatro usuarios contra MySQL; commit y push no autorizados.

---

## Funcionalidad operativa por rol (28/11/2026)

- **Objetivo:** sustituir las vistas de solo lectura y los textos “No disponible” por operaciones reales y diferenciadas para ADMIN, CAJA, COCINA y CLIENTE.
- **Spec asociada:** `specs/008-funcionalidad-por-rol/spec.md` (aprobada el 28/11/2026). Actualiza `specs/007-ui-redesign/spec.md`, `docs/DESIGN.md`, `docs/sprints.md`, `docs/endpoints-api.md` y esta bitácora.
- **Rama de trabajo:** `sprint-6-frontend`; sin commit ni push.
- **Archivos creados:** `frontend/lib/core/red/operaciones.dart`, `frontend/lib/ui/widgets/formularios_operativos.dart`.
- **Archivos modificados:** `frontend/lib/repositorios/repositorio_administracion.dart`, `repositorio_caja.dart`, `repositorio_cocina.dart`, `repositorio_pedidos.dart`; `frontend/lib/ui/pantallas/pantalla_administracion.dart`, `pantalla_caja.dart`, `pantalla_cocina.dart`, `pantalla_entregas.dart`, `pantalla_mis_pedidos.dart`, `pantalla_inicio.dart`, `pantalla_bienvenida.dart`, `pantalla_carrito.dart`, `pantalla_detalle_producto.dart`, `pantalla_estado_pedido.dart`, `pantalla_pago_recogida.dart`, `pantalla_pedido_listo.dart`, `pantalla_perfil.dart`, `pantalla_avisos.dart`, `pantalla_experiencia_rol.dart`, `navegacion_principal.dart`; `frontend/lib/ui/navegacion/experiencias_por_rol.dart`; `frontend/test/ui/panes_lectura_test.dart`, `frontend/test/ui/rediseno_test.dart`, `frontend/test/widget_test.dart`.
- **Cambios principales:** ADMIN gestiona categorías, productos y usuarios con formularios validados; CAJA registra pagos con `EFECTIVO`/`TRANSFERENCIA`, cancela con motivo/reembolso y consulta corte real; COCINA encadena `PAGADO → EN_PREPARACION → LISTO → ENTREGADO` y fusiona `GET /api/cocina/pedidos` con `GET /api/pedidos`; entregas permite `LISTO → ENTREGADO`; CLIENTE cancela su pedido `PENDIENTE` con motivo y mantiene repetir pedido entregado.
- **Limpieza de UI:** se retiraron de la interfaz menú del día, buscador, QR, avisos de la navegación, tarjeta guardada, transferencia del cliente, acceso institucional, promociones, IVA, calificación/tamaño/extras favoritos, ayuda no disponible y filas de perfil sin soporte. El widget `FilaDeshabilitada` quedó sin usos.
- **Endpoints consumidos:** `GET`/`POST`/`PUT` de `/api/categorias`, `/api/productos` y `/api/usuarios`; `GET /api/pedidos`; `GET /api/pedidos/{id}`; `POST /api/pedidos`; `POST /api/pedidos/{id}/pago`; `POST /api/pedidos/{id}/cancelar`; `GET /api/caja/corte`; `POST /api/pedidos/{id}/entregado`; `GET /api/cocina/pedidos`; `POST /api/pedidos/{id}/en-preparacion`; `POST /api/pedidos/{id}/listo`.
- **Migraciones:** ninguna. No se modificaron `backend/`, `database/`, estados, transiciones, autorización por rol ni JWT.
- **Decisiones respetadas:** pago solo desde CAJA, sin tarjetas ni pasarelas; emisión y reembolso manual solo como auditoría; `CLIENTE` no ve pago ni transiciones; autorización real permanece en backend; token JWT solo en memoria; sin dependencias nuevas; sin comentarios nuevos en el código; todo en español.
- **Pruebas ejecutadas:**
  - `dart format .` → 63 archivos, 11 cambiados en la primera pasada y 1 reajuste posterior.
  - `flutter analyze` → `No issues found!`.
  - `flutter test` → 29 pruebas en verde, incluidas creación/desactivación de categoría, pago y cancelación de caja, transición de cocina, entrega y cancelación de cliente.
  - `flutter build web` → `√ Built build/web`.
  - `http://localhost:5173` → HTTP 200 con el servidor de desarrollo ya activo.
- **Pendientes:** revisión visual humana contra la imagen original, verificación end-to-end manual con MySQL y los cuatro usuarios (`admin`, `caja`, `cocina`, `cliente`), y commit/push no autorizados.

---

## Ampliación 009 — Operación completa por rol (29/11/2026)

- **Objetivo:** completar la operación real por rol, eliminar acciones ajenas al rol, reintroducir avisos locales en el cliente y dejar los datos existentes sin incoherencia mediante borrado lógico.
- **Spec asociada:** `specs/009-operacion-por-rol/spec.md`, aprobada el 28/11/2026. **Decisión del usuario del 29/11/2026:** ADMIN solo administra (catálogos, cuentas CAJA/COCINA, menú del día, resumen y pedidos archivados); no cobra, no cancela y no ejecuta transiciones ni entregas. Esta spec prevalece sobre 007/008 y specs anteriores donde contradiga; `specs/cocina/spec.md` solo recibió la nota de prevalencia en el encabezado.
- **Rama de trabajo:** `sprint-6-frontend`; sin commit ni push.
- **Archivos/áreas modificadas:**
  - `backend/`: controladores, servicios, DTOs, entidades, repositorios, `ConfiguracionSeguridad` y `application.yaml` para búsqueda por nombre, menú del día, pago simulado, pedido de mostrador, resumen/archivo ADMIN, roles corregidos y anticipación de 10 minutos.
  - `backend/src/main/resources/db/migraciones/V5__ampliar_operacion_por_rol.sql`: migración nueva.
  - `frontend/`: diez pantallas del cliente, repositorios/modelos, navegación por rol, avisos locales y pruebas, según la spec 009.
  - `docs/`: `AGENTS.md`, `docs/AGENTS.md`, `docs/endpoints-api.md` (37 endpoints), `docs/DESIGN.md`, `docs/sprints.md`, `docs/bitacora-desarrollo.md` y `docs/guia-colaborador.md`.
- **Migración V5:** columnas `pedidos.tipo`, `pedidos.cliente_nombre_mostrador`, `pedidos.archivado`, `productos.activo`, `productos.especial`; tablas `menu_del_dia` y `menu_del_dia_producto`; borrado lógico de pedidos, productos y categorías. Sin `DELETE`, `DROP` ni `TRUNCATE`. **No se registró copia de seguridad previa**: debe realizarse antes de aplicar la migración en un entorno real; en local Flyway la aplicó durante las pruebas.
- **Cambios funcionales relevantes:** anticipación mínima de 15 a **10 minutos** (08:00–20:00 y margen 15 sin cambios); `EFECTIVO_EN_CAJA` sigue siendo solo la intención al crear y el pago simulado es un endpoint separado que crea `Pago SIMULADO` y pasa `PENDIENTE → PAGADO`, visible en cocina y en el desglose `SIMULADO` del corte; CAJA registra mostrador ya `PAGADO` con `EFECTIVO`, hora inmediata y sin anticipación; búsqueda y menú del día completos; resumen y pedidos archivados solo para ADMIN.
- **Endpoints agregados al contrato:** `POST /api/pedidos/{id}/pago-simulado`, `POST /api/caja/pedidos`, los seis de menú del día (`POST /api/menu/dia`, `/publicar`, `/productos`, `PUT /productos/{productoId}`, `GET /api/menu/dia?fecha=`, `GET /api/menu/dia/{id}/productos`), `GET /api/administracion/resumen` y `GET /api/administracion/pedidos?archivado=true|false`. Parámetros nuevos: `nombre` en `/api/menu/productos` y `/api/productos`, y `archivado` en consultas de pedidos.
- **Pruebas ejecutadas:**
  - Backend (verificado por el agente): `mvnw.cmd test` → **154 pruebas, 0 fallos y 0 errores**; `mvnw.cmd package` → **BUILD SUCCESS** contra MySQL real (Docker, puerto 3307) con `V5` aplicada.
   - Frontend (verificado por el agente): `dart format .`, `flutter analyze` → sin issues, `flutter test` → **41 pruebas en verde**, `flutter build web` → OK y `flutter run -d chrome --web-port 5173` → HTTP 200 en `http://localhost:5173`.
   - E2E (autorizado por el usuario y verificado por el agente): backend real en `:8081` con MySQL local, cuatro usuarios de prueba y **56 chequeos, 0 fallos**. Cubrió login, catálogo, denegaciones de ADMIN en caja/cocina/archivados/resumen, pago simulado del CLIENTE, cobro real de CAJA, cancelaciones por CLIENTE y CAJA, transiciones COCINA/CAJA, mostrador, corte con desglose `EFECTIVO`/`TRANSFERENCIA`/`SIMULADO`, menú del día ADMIN y rechazos de roles operativos. Se crearon pedidos de prueba nuevos; no se borraron datos ni volúmenes y el backend se detuvo al terminar.
- **Sin cambios ajenos:** sin dependencias nuevas, sin secretos y sin commit/push.
- **Corrección final:** `ConfiguracionSeguridad` restringe `GET /api/caja/**` a CAJA y se añadió prueba de que ADMIN recibe 403 en corte y cocina.
- **Pendientes:** revisión visual humana, copia de seguridad documentada antes de aplicar V5 en entorno real y commit/push autorizados.

## Ampliación 010 — Limpieza controlada, eliminación ADMIN y texto `Terminado` (29–30/11/2026)

### Objetivo

Aplicar la spec `specs/010-limpieza-y-crud-eliminacion/spec.md`, aprobada por el
usuario: borrado físico real de datos de prueba, eliminación ADMIN de catálogos
y usuarios con restricciones, y cambio de texto del botón de cocina sin inventar
un estado `TERMINADO`. La spec 010 prevalece sobre 007/008/009 en borrado físico,
eliminación ADMIN y ese texto.

### Decisiones y alcance

- Usuario aprobó el plan con `hazlo`: no se modificaron tecnologías, dependencias,
  estados, transiciones, migraciones Flyway ni el mecanismo JWT; no se borraron
  volúmenes de Docker ni se editó `database/.env`.
- Cuatro cuentas protegidas: `admin@cafeitsh.mx`, `caja@cafeitsh.mx`,
  `cocina@cafeitsh.mx` y `cliente@cafeitsh.mx`. ADMIN no puede borrarse a sí
  mismo ni cambiar el correo de una cuenta protegida.
- `Terminado` es únicamente el texto del botón para `EN_PREPARACION → LISTO`; el
  endpoint sigue siendo `POST /api/pedidos/{id}/listo`. Se conservan cinco
  estados y CAJA entrega desde `LISTO`. El aviso al cliente sigue siendo local
  por sondeo, sin push, correo, WebSocket ni SSE.
- No se creó una migración nueva: la ampliación no cambia el esquema.

### Respaldo y limpieza

- Copia previa creada fuera del repositorio:
  `C:\Users\frida\AppData\Local\Temp\opencode\cafeitsh_db_antes_limpieza_20261129.sql`.
  El primer `mysqldump` falló por falta de privilegio `PROCESS` para
  tablespaces; se repitió con `--no-tablespaces` (`BACKUP_BYTES=582600`).
- Antes de limpiar: usuarios `828`, categorías `464`, productos `448`, pedidos
  `301`, ítems de pedido `301`, pagos `154`, menús del día `15`, relaciones de
  menú `30`, cuentas protegidas `4`.
- Limpieza en transacción, sin `DROP`/`TRUNCATE`: pagos, ítems, pedidos,
  menú del día, relaciones de menú, productos, categorías y usuarios no
  protegidos. Resultado `LIMPIEZA=OK`.
- Verificación posterior: usuarios `4`, protegidas `4`, categorías/productos/
  pedidos/ítems/pagos/menús `0`, `flyway_schema_history` `5`.
- Después de las pruebas y el E2E se repitió la limpieza y la verificación final:
  `LIMPIEZA_FINAL=OK`, misma cuenta de usuarios protegidos y resto en `0`.

### Cambios

- Backend: tres `DELETE` de ADMIN (`/api/categorias/{id}`,
  `/api/productos/{id}`, `/api/usuarios/{id}`) con **204**, 403/404/409 según
  rol, cuenta protegida, autoborrado o dependencias. Se agregaron consultas de
  existencia en repositorios y reglas en servicios; `ConfiguracionSeguridad`
  quedó intacta y cubierta por pruebas. `docs/endpoints-api.md` pasó de 37 a
  **42 endpoints**.
- Frontend: diálogo de confirmación y botones `Eliminar` en administración,
  ocultos para las cuatro cuentas protegidas; texto `Terminado` en cocina.
  `RepositorioAdministracion.prueba` conserva `_sinEliminacion` por defecto para
  no romper los tests existentes. Se añadió el parámetro opcional `referencia`
  a `PantallaPagoRecogida` para fijar el reloj en una prueba dependiente de la
  fecha; no cambia la regla de negocio.
- Documentación: prevalencia 010 en `AGENTS.md`, `docs/AGENTS.md`, specs 009 y
  010 y notas en specs 007/008, menú, autenticación, cocina, cierre, `DESIGN.md`,
  `sprints.md`, `guia-colaborador.md` y este documento.

### Pruebas ejecutadas

- Backend, desde `backend/` con MySQL real, `DB_PASSWORD` y `JWT_SECRET` en el
  entorno: `mvnw.cmd test` → **170 pruebas, 0 fallos y 0 errores**;
  `mvnw.cmd package` → **BUILD SUCCESS**.
- Frontend, desde `frontend/`: `dart format .` → 69 archivos, 0 cambios;
  `flutter analyze` → `No issues found!`; `flutter test` → **44 pruebas en
  verde**; `flutter build web` → OK; `http://localhost:5173` → HTTP 200.
- E2E 010 (autorizado y verificado por el agente): backend real en `:8081` con
  **20 chequeos, 0 fallos**. Cubrió denegaciones 403 para CAJA/COCINA/CLIENTE,
  creación y borrado ADMIN con 204, rechazos 409 por dependencias, cuenta
  protegida y autoborrado con 403, inexistente con 404, mostrador `PAGADO`,
  `Terminado → LISTO` y entrega de CAJA.
- Sin commit ni push. Queda pendiente la revisión visual humana autorizada.



## Ampliaci?n 012 ? Asistente IA ADMIN (04/12/2026) ? implementada y verificada (sin commit)

- **Objetivo:** asistente IA de negocio para ADMIN (resumen anal?tico + chat) sin exponer PII ni permitir escrituras autom?ticas.
- **Spec asociada:** `specs/012-agente-ia-admin/spec.md`.
- **Backend:** endpoints `GET /api/administracion/ia/resumen` y `POST /api/administracion/ia/chat` (solo ADMIN). `ServicioAnaliticaIa` calcula agregados (ventas realizadas, cancelados, pendientes, ticket promedio, top productos, horas pico) incluyendo pedidos archivados; `ServicioAsistenteIaAdmin` arma contexto y delega a `ClienteOpenRouter`. Modelo por defecto `nvidia/nemotron-3.5-lightning:free`, configurable con `OPENROUTER_MODELO`; `OPENROUTER_MAX_TOKENS` por defecto 1500; reintento ?nico para respuesta vac?a no por l?mite y error controlado para `finish_reason=length`/contenido vac?o.
- **Frontend:** widget `AsistenteIaAdmin` reutilizado en Inicio Admin y en pesta?a `Asistente IA` de Administraci?n; repositorio/modelos nuevos; correcciones de UTF-8 y montos formateados con `Formato.dinero`.
- **Verificaci?n ejecutada:** `mvnw.cmd -q test` con MySQL real, `DB_PASSWORD` y `JWT_SECRET` ? **174 pruebas, 0 fallos, 0 errores**. `flutter analyze` ? sin issues. `flutter test -r compact` ? **47 pruebas en verde**.
- **Pendientes:** reiniciar proceso backend para cargar el nuevo cliente OpenRouter; prueba manual en navegador con `OPENROUTER_API_KEY`; no commit/push.
