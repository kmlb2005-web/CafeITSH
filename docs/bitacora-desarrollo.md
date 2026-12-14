# Bitácora de desarrollo

Registro de los avances del proyecto. Cada módulo se cierra con sus pruebas
ejecutadas y queda pendiente de autorización para continuar.

Estado general: **Sprints 0 a 7 completados y verificados** · Ampliación 009 (ADMIN solo administra), ampliación 010 (30/11/2026: limpieza física controlada, eliminación ADMIN y `Terminado` en cocina), ampliación 012 (04/12/2026: asistente IA de ADMIN), corrección de métodos HTTP (06/12/2026) y **Sprint 7** (06/12/2026, spec 013: interfaces responsivas con la paleta actual e imágenes de producto por carga de archivo) implementados y verificados: backend **195 pruebas** en verde y `mvnw.cmd package` BUILD SUCCESS; frontend **66 pruebas**, `flutter analyze` sin issues y `flutter build web` OK. HTTP 200 en `:5173`, E2E 009 con 56 chequeos, E2E 010 con 20 chequeos y E2E 013 con 13 chequeos, sin fallos. Las 4 cuentas protegidas intactas; el residuo de datos de prueba que acumula `mvnw.cmd test` está documentado en la sección del Sprint 7 (sin limpieza sin autorización). Pendientes de revisión visual y commit autorizado.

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



## Correccion de metodos HTTP no soportados (06/12/2026) - implementada y verificada (sin commit)

- **Objetivo:** que un metodo HTTP no soportado responda su codigo real (405) en lugar de 500 "Error interno del servidor".
- **Sintoma reportado:** `GET http://localhost:8081/api/auth/login` devolvia 500.
- **Causa raiz:** `ManejadorErrores` declaraba `@ExceptionHandler(Exception.class)`, que capturaba `HttpRequestMethodNotSupportedException` antes de que Spring pudiera responder 405. El mismo agujero afectaba a `HttpMediaTypeNotAcceptableException` (406), `MissingServletRequestParameterException` y `ServletRequestBindingException` (400).
- **Backend:** `exception/ManejadorErrores.java` agrega cuatro manejadores especificos antes del generico. No se toco `ConfiguracionSeguridad`, ni estados, ni migraciones, ni autenticacion, ni dependencias.
- **Documentacion:** `docs/endpoints-api.md` suma los codigos 405 y 406 y aclara que login y registro son exclusivos `POST`.
- **Pruebas nuevas:** `controller/ControladorMetodosTests.java` (5 pruebas: 405 en GET/DELETE de login y registro, 401 en PUT /api/prueba, 406 con `Accept: application/xml`).
- **Datos:** se crearon las cuatro cuentas protegidas que faltaban en esta base (234 cuentas de prueba y ninguna oficial), via `POST /api/usuarios` con un ADMIN existente, para que `ControladorOperacionPorRolTests` pudiera resolver `caja@cafeitsh.mx`: `admin@cafeitsh.mx / Admin123!` (ADMIN), `caja@cafeitsh.mx / Caja123!` (CAJA), `cocina@cafeitsh.mx / Cocina123!` (COCINA) y `cliente@cafeitsh.mx / Cliente123!` (CLIENTE). Las cuatro inician sesion con 200. Sin borrados ni cambios de volumen.
- **Verificacion ejecutada:** `mvnw.cmd test` con MySQL real, `DB_PASSWORD` y `JWT_SECRET` -> **179 pruebas, 0 fallos, 0 errores**; `mvnw.cmd package` -> **BUILD SUCCESS**. En vivo: `GET`/`DELETE /api/auth/login` -> 405 y `POST /api/auth/login` -> 200.
- **Pendientes:** sin commit ni push; queda pendiente la revision visual humana.



## Sprint 7 — Rediseño e implementación de interfaces responsivas (06/12/2026) — implementado y verificado (sin commit)

- **Objetivo:** interfaces modernas y responsivas con la identidad existente, más administración de imágenes de productos por carga de archivo (upload).
- **Spec asociada:** `specs/013-rediseño-interfaces-responsivas/spec.md` (aprobada el 06/12/2026). Al cierre, las seis historias **HU-01…HU-06 quedaron *Verificadas*** con sus pruebas ejecutadas; el plan en `docs/sprints.md` pasó a *completado*.
- **Decisiones del usuario (06/12/2026):** solo la paleta/identidad de `docs/DESIGN.md`; los PDFs de pantallas y borradores previos quedan descartados como referencia; imágenes por **carga de archivo** (sustituye al enfoque por URL del Sprint 1); sin dependencias nuevas (selección de archivo en web con `dart:html`; `file_picker` para móvil queda fuera de alcance pendiente de autorización).
- **Backend (HU-03):**
  - Migración `V6__agregar_imagen_productos.sql` (columna `productos.imagen VARCHAR(255) NULL`); Flyway validó **6 migraciones**.
  - `POST /api/productos/{id}/imagen` (ADMIN, multipart campo `archivo`): tipos `image/jpeg|png|webp|gif`, máximo **2 MB**, nombre con `UUID`, reemplazo que borra el archivo anterior; 400 en español por tipo/tamaño, 403 rol, 404 producto.
  - `GET /api/imagenes/productos/{id}` (público): sirve bytes con su `Content-Type`; 404 si no existe o no tiene imagen.
  - `RespuestaProducto` agrega `imagen` (los DTO de alta/edición no lo reciben); `spring.servlet.multipart` 2MB/3MB; directorio configurable `cafeitsh.imagenes.directorio` (por defecto `imagenes/`, ignorado por Git); `GET /api/imagenes/** → permitAll`.
  - Pruebas nuevas de servicio y MockMvc (tipo/tamaño/404/reemplazo, 401/403/200).
- **Frontend (HU-01, HU-02, HU-04, HU-05, HU-06):**
  - `Producto`/`ProductoAdmin` incluyen `imagen`; widget `ImagenProducto` con imagen de red y **fallback** al ícono actual si no hay imagen o falla la carga (tarjeta de menú y detalle).
  - Carga desde administración: selección de archivo por plataforma (`core/plataforma/seleccion_imagen.dart`; web `dart:html`, móvil informa que está disponible en la versión web), vista previa local, validación de tipo/tamaño en cliente, `ClienteApi.enviarArchivo` (multipart condicional por plataforma) y `RepositorioAdministracion.subirImagenProducto`; si la subida falla tras guardar, se avisa sin descartar el producto.
  - Responsividad: `PantallaInicio` pasó de `GridView` de relación fija a lista de altura intrínseca (corrige desborde de 26 px en 360) y `PantallaDetalleProducto` envuelve `ControlCantidad` en `FittedBox` (corrige desborde de 5,5 px en 360); el selector nulo de imagen ahora muestra aviso al usuario. Se conservan claves, callbacks y componentes (`TemaCafeteria`, `TarjetaCafeteria`, `TarjetaProducto`, `PanelEstado`, `ControlCantidad`).
- **Pruebas ejecutadas:**
  - Backend, desde `backend/` con MySQL real, `DB_PASSWORD` y `JWT_SECRET`: `mvnw.cmd test` → **195 pruebas, 0 fallos y 0 errores**; `mvnw.cmd package` → **BUILD SUCCESS**.
  - Frontend, desde `frontend/`: `dart format .` (9 archivos ajustados); `flutter analyze` → `No issues found!`; `flutter test` → **66 pruebas en verde** (47 previas + 19 nuevas de imágenes y responsividad); `flutter build web` → `√ Built build\web`; `http://localhost:5173` → **HTTP 200** con el código actual (se reemplazó el servidor dev antiguo).
- **E2E manual de imágenes (T6.3, autorizado en el plan):** backend real en `:8081` con MySQL, script temporal fuera del repositorio: **13 chequeos, 0 fallos** — login ADMIN; categoría y 2 productos de prueba; subida multipart → 200 con `imagen`; servido público sin token → 200 `image/png` con bytes; producto sin imagen y producto inexistente → 404; archivo `.txt` → 400 en español; sin token → 401; CLIENTE → 403; reemplazo → 200; menú público con `imagen` y con `null`. Limpieza posterior verificada: 0 usuarios/categorías/productos E2E, 0 archivos en `imagenes/`, 4 cuentas protegidas intactas y auto-borrado del ADMIN bloqueado con 403 (spec 010).
- **Documentación:** `docs/endpoints-api.md` pasó de **42 a 44 endpoints** (subida y servido de imagen + campo `imagen`); spec 013 (estados), `docs/sprints.md` (cierre), esta bitácora y `AGENTS.md`/`docs/guia-colaborador.md` al cierre.
- **Observación (preexistente, fuera del alcance):** `mvnw.cmd test` deja datos de prueba en MySQL (hoy: 602 usuarios de los cuales solo 4 son las cuentas oficiales, 329 categorías, 314 productos — 4 con `imagen` pero sin archivo—, 180 pedidos y 88 pagos). Ya estaba documentado el 06/12/2026 ("234 cuentas de prueba"); cada corrida de pruebas lo incrementa. No se borró nada sin autorización; conviene una tarea aparte para que las pruebas limpien sus datos (o una limpieza controlada tipo spec 010).
- **Pendientes:** revisión visual humana de anchos y flujo de imágenes; commit/push no autorizados; `file_picker` para móvil pendiente de autorización.

## Sprint 8 — Corrección y mejora integral de las interfaces (06/12/2026) — implementado y verificado (sin commit)

- **Objetivo:** revisión integral de las 18 pantallas en diseño visual (A), funcionamiento real de botones/formularios/enlaces/búsquedas/mensajes (B), responsividad y PWA (C) y criterio de calidad por pantalla (D), sin funcionalidades nuevas.
- **Spec asociada:** `specs/014-correccion-mejora-integral-interfaces/spec.md` (aprobada el 06/12/2026). HU-01 y HU-03 quedaron *Verificadas*; HU-02/HU-04 en curso con la E2E manual en navegador pendiente. Plan en `docs/sprints.md`.
- **Decisiones (06/12/2026):** Sprint 8 + spec 014 con el Sprint 7 intacto; se conserva la paleta de `docs/DESIGN.md`; PWA sin modo offline; sin dependencias ni cambios de contrato.
- **Auditoría (entregable T2.1):** `docs/auditoria-interfaz-sprint8.md` con la matriz de las 18 pantallas y los hallazgos priorizados (F1–F17 funcionamiento, N1–N5 navegación, D1–D8/D11 diseño, W1–W3 PWA).
- **Correcciones de funcionamiento (B):**
  - `PanelEstado` con `alReintentar` real en inicio, mis pedidos, administración, administración-inicio, entregas y experiencia de rol (antes "Entendido" era inerte).
  - Buscadores de inicio y caja: debounce de 350 ms, guardia de secuencia (descarta respuestas viejas), carga inicial separada (el campo ya no se desmonta por tecla) y la búsqueda solo recarga productos en lugar de los cuatro destinos de caja.
  - Diálogo de cobro de CAJA se cierra tras el pago exitoso (antes quedaba abierto y un reintento daba 409); el registro de mostrador usa un indicador propio (`_registrando`) sin bloquear la pantalla.
  - Mensajes reales del backend (`mensajeDeError`) en los 30 `catch` genéricos de pantallas y formularios, incluidos los de red ("No se pudo conectar con el servidor.").
  - Expiración de sesión (401): `Sesion.cerrarPorExpiracion()` notifica a `main.dart`, que limpia carrito/avisos, cierra rutas apiladas y regresa a la bienvenida (antes la app quedaba "logueada" con sesión muerta).
  - Avisos: "Ver pedido" abre el pedido del aviso (`GET /api/pedidos/{id}`) con respaldo a la pestaña de pedidos.
  - Navegación Estado↔Listo con `pushReplacement` (sin apilar pantallas ni timers) y limpieza de la pila tras pagar; sondeo detenido en estados finales.
  - "Repetir pedido" solo para `ENTREGADO`; línea de tiempo de `CANCELADO` honesta (Pendiente → Cancelado); perfil en error con Reintentar y Cerrar sesión; diálogos de formulario con botón "Cerrar".
  - Menú del día: validación `AAAA-MM-DD` en Consultar y Crear, productos inactivos fuera del dropdown, y sin controladores filtrados en diálogos.
  - Administración: las cuentas ADMIN/CLIENTE de la lista ya no ofrecen Editar/Desactivar/Eliminar (solo CAJA y COCINA, spec 009), evitando la degradación de rol.
  - Tarjetas de inicio de CAJA/ADMIN navegan a su destino; carrito con "Eliminar" explícito por ítem; estado vacío de Mis pedidos dentro del RefreshIndicator.
- **Diseño (A):** tokens tipográficos y de radios en `TemaCafeteria`; eliminados `Colors.red`/`Colors.white70`; chip `Especial` en naranja (DESIGN §3); margen duplicado de `TarjetaProducto`; pasos de compra unificados en `PasosCompra`; ramas muertas de `_tiempo` en cocina eliminadas.
- **PWA (C):** `manifest.json` con nombre *Cafetería ITSH*, descripción real, tema/fondo `#0B1F44`, orientación `any`; `index.html` con `theme-color` y título iOS; `flutter build web` con manifest, iconos y `flutter_service_worker.js` verificados; HTTP 200 en `:5173`.
- **Pruebas ejecutadas:**
  - Frontend, desde `frontend/`: `dart format .`; `flutter analyze` → `No issues found!`; `flutter test` → **78 pruebas en verde** (66 previas + 8 de interacción en `test/ui/correcciones_sprint8_test.dart` + 4 del rediseño en `test/ui/pedidos_archivados_test.dart`); `flutter build web` → `√ Built build\web`.
  - Backend, desde `backend/` con MySQL real, `DB_PASSWORD` y `JWT_SECRET`: `mvnw.cmd test` → **195 pruebas, 0 fallos y 0 errores**; `mvnw.cmd package` → **BUILD SUCCESS**.
- **Pendientes:** E2E manual por rol en navegador (T2.2/T4.3); revisión visual humana; commit/push no autorizados; recuperación del menú del día en borrador (requiere ampliar contrato, pendiente de decisión); `file_picker` móvil; modo offline.

### Rediseño de Pedidos archivados (06/12/2026, spec 014 T1.4)

- Solicitud del usuario con referencia visual: encabezado "Pedidos archivados" + "Consulta tus pedidos anteriores" con ilustración decorativa, pestañas tipo pastilla (Historial seleccionada en archivados), tarjetas horizontales con icono, folio, fecha, productos, total, etiqueta de estado y flecha de detalle, y pie "Mostrando X – Y de Z pedidos".
- Implementado en la pantalla compartida `PantallaMisPedidos` (parámetros nuevos `subtitulo` y `pestanaInicial`), con `navegacion_principal` pasando la pestaña Historial para ADMIN.
- Detalle del pedido archivado en diálogo de solo lectura con los datos ya cargados: el endpoint de pedidos por id excluye archivados y no se inventó backend nuevo.
- Paginación **local** de 8 por página sobre la lista ya cargada (el endpoint no pagina); los controles se deshabilitan cuando hay una sola página. Sin cambios de lógica de pedidos.
- Responsividad corregida a 360 px (etiqueta y flecha pasan a fila propia; textos de metadatos con elipsis). Pruebas nuevas: `frontend/test/ui/pedidos_archivados_test.dart` (4).

### Estandarización de encabezados (07/12/2026, spec 014 T1.5)

- Solicitud del usuario: todos los encabezados con fondo claro, título azul marino, subtítulo gris azulado e ilustración del módulo a la derecha (la imagen de referencia no llegó en el mensaje; se siguió la descripción escrita).
- Nuevo componente reutilizable `frontend/lib/ui/widgets/encabezado_pantalla.dart`: `EncabezadoPantalla` (título, subtítulo, ilustración, acciones, franja inferior y botón volver automático según la ruta) e `IlustracionModulo` (mismo estilo gráfico por módulo: halos azules, caja azul marino, insignia y chispa naranja; sin assets nuevos).
- Aplicado en las 17 interfaces (inicio, carrito, detalle de producto, pago y recogida, estado de pedido, pedido listo, avisos, perfil, caja con sus pestañas, cocina, entregas, menú del día, administración, panel de administración, experiencia por rol, bienvenida y pedidos/mis pedidos). Se eliminó `encabezado_rol.dart` (sin uso) y los `AppBar` azules.
- Funcionalidad conservada: pestañas de caja dentro del encabezado, cierre de sesión en administración y experiencia por rol, y botón de volver en las pantallas empujadas (carrito, pago, detalle, estado de pedido, pedido listo).
- Responsividad: título 22/subtítulo 13/ilustración 64–80 en móvil; 28/15/120 en escritorio. Las pestañas de caja pasaron a listas desplazables al reducirse la altura útil (corrige desborde vertical en pantallas cortas).
- Pruebas nuevas: `frontend/test/ui/encabezados_test.dart` (5). Total frontend: **83 pruebas** en verde; `flutter analyze` sin issues; `flutter build web` OK.

## Rediseño del módulo Caja (07/12/2026, spec 015) — implementado y verificado (sin commit)

- **Objetivo:** apariencia moderna, limpia y ordenada para Caja: nombres comerciales reales de los productos, sección Capturar sin el muro de etiquetas naranjas y encabezado con identidad visual propia, conservando Capturar, Cobrar y Corte.
- **Spec asociada:** `specs/015-rediseno-modulo-caja/spec.md`, aprobada por el usuario el 07/12/2026 (encabezado **azul**, limpieza de datos **autorizada**, documentación como spec 015).
- **Diagnóstico de los nombres:** la interfaz ya mostraba `producto.nombre` sin concatenar nada; los nombres `Cafe Americano231144543645` venían de **datos de prueba** que las suites de integración del backend crean en MySQL con sufijos `System.nanoTime()` y nunca borran (residuo ya documentado en el Sprint 7). Se corrigió en el origen de los datos, no ocultando caracteres en la interfaz.
- **Cambios frontend:** `EncabezadoPantalla` ganó colores opcionales (`colorFondo`, `colorTitulo`, `colorSubtitulo`, `colorIcono`) y `IlustracionModulo` un modo `sobreOscuro`; Caja usa la banda `TemaCafeteria.azulCaja` (`#123A66`) con texto blanco e indicador naranja, sin afectar al resto de los módulos. En Capturar se sustituyeron los `ChoiceChip` de categorías por un selector desplegable neutro, los chips informativos por insignias blancas con borde, las tarjetas de producto por filas compactas y uniformes (nombre visible, categoría y precio, control de cantidad compacto) y la barra de total por una tarjeta neutra. `ControlCantidad` agregó la variante `compacto` sin cambiar su comportamiento; `IconosCafeteria.desplegar` centraliza el icono del selector. `TemaCafeteria` centraliza `azulCaja` y `azulCajaSuave`.
- **Archivos modificados:** `frontend/lib/ui/pantallas/pantalla_caja.dart`, `frontend/lib/ui/widgets/encabezado_pantalla.dart`, `frontend/lib/ui/widgets/control_cantidad.dart`, `frontend/lib/ui/widgets/iconos_cafeteria.dart`, `frontend/lib/ui/tema.dart`, `docs/DESIGN.md`, `AGENTS.md`. **Creados:** `specs/015-rediseno-modulo-caja/spec.md` y `frontend/test/ui/caja_rediseno_test.dart` (4 pruebas).
- **Datos (limpieza autorizada, procedimiento de la spec 010):** respaldo previo fuera del repositorio en `C:\Users\tsssb\AppData\Local\Temp\opencode\cafeitsh_db_antes_rediseno_caja_20261207.sql` (250 KB, tomado antes de borrar; el archivo del 29/11 se conserva). Residuo verificado antes de borrar: **382 productos** con sufijos numéricos. Se borraron pagos, ítems, pedidos, menús del día y sus relaciones, productos, categorías y usuarios no protegidos; `flyway_schema_history` intacto y sin `DROP`/`TRUNCATE` ni borrado de volúmenes. Verificación final: **4 cuentas protegidas** (`admin`, `caja`, `cocina`, `cliente`), 0 en pedidos/pagos/menús y **15 productos** con **5 categorías** sembrados con nombres comerciales (Café americano, Capuchino, Café con leche, Espresso, Chocolate caliente, Agua natural, Jugo de naranja, Frappé de café, Croissant, Concha, Cuernito, Sándwich de jamón, Sándwich de pollo, Pay de queso, Galleta de chocolate). UTF-8 verificado por hex.
- **Pruebas ejecutadas:**
  - Frontend, desde `frontend/`: `dart format --output=none --set-exit-if-changed .` → 88 archivos, 0 cambios; `flutter analyze` → `No issues found!`; `flutter test` → **87 pruebas en verde** (83 previas + 4 de `caja_rediseno_test.dart`); `flutter build web` → `√ Built build\web`.
  - Backend, desde `backend/` con MySQL real, `DB_PASSWORD` y `JWT_SECRET`: `mvnw.cmd test` → **195 pruebas, 0 fallos y 0 errores**; `mvnw.cmd package` → **BUILD SUCCESS** (195 pruebas). La primera corrida de `package` falló con 409 en `ControladorOperacionPorRolTests` porque la corrida anterior ya había creado el menú del día: es el residuo preexistente de las pruebas, no una regresión; tras limpiar la base volvió a pasar.
  - E2E de API con el backend real en `:8081`: login CAJA 200, `GET /api/menu/productos` → 15 productos con nombres limpios, `GET /api/pedidos` → 0, `GET /api/caja/corte` → total 0.
- **Pendientes:** revisión visual humana del nuevo diseño; commit/push no autorizados; las suites del backend siguen dejando residuo en MySQL en cada corrida (tras esta se dejó limpia; conviene una tarea aparte para que las pruebas limpien sus datos).

## Sprint 9 — Rediseño visual integral del módulo Caja (07/12/2026) — implementado y verificado (sin commit)

- **Objetivo:** elevar la calidad visual del módulo Caja con una disposición de escritorio real: catálogo y pedido actual en dos paneles, barra fija en anchos menores, tarjetas de producto uniformes, Cobrar agrupado y Corte como tablero, conservando todas las operaciones y cálculos.
- **Spec asociada:** `specs/016-rediseno-visual-caja/spec.md` (aprobada por el usuario el 07/12/2026 con el plan en el chat). HU-01, HU-02 y HU-03 *Verificadas*. Plan en `docs/sprints.md`; cierre autorizado por el usuario el 07/12/2026.
- **Decisiones:** solo presentación; sin cambios de lógica, cálculos, registros, repositorios, backend, contratos ni migraciones; sin dependencias nuevas; sin commit ni push.
- **Cambios frontend:**
  - Capturar adaptable: con ≥ 900 px de contenido, catálogo a la izquierda y panel fijo de **Pedido actual** (360 px) a la derecha; debajo, una columna con barra inferior fija (total + `Registrar y cobrar` siempre visibles).
  - Catálogo en cuadrícula de 1–3 columnas con tarjetas uniformes (nombre, categoría y precio jerarquizados), estado seleccionado con tinte azul y borde acentuado, y toque en la tarjeta para sumar; se retiró el ícono repetido por producto.
  - Panel del pedido con líneas (cantidad, nombre, precio unitario, subtotal y quitar), contador, total grande, botón principal y aviso discreto cuando hay artículos fuera del filtro actual.
  - `ControlCantidad` rediseñado como píldora compacta (menos deshabilitado en cero, más naranja).
  - Cobrar agrupado en **Por cobrar** y **Pagados · pendientes de entrega**, con insignia de estado, folio, cliente, tipo, hora de entrega y acciones jerarquizadas.
  - Corte con tarjeta azul de resumen (total cobrado, fecha, pagos, cancelados y monto cancelado) y desglose por método en filas.
  - Insignias de último folio y pedidos por cobrar integradas a la banda azul del encabezado; tokens `sombraTarjeta`/`sombraBarra` en `TemaCafeteria`; iconos `cerrar` e `informacion` centralizados.
- **Archivos creados:** `specs/016-rediseno-visual-caja/spec.md`, `frontend/test/ui/caja_sprint9_test.dart` (10 pruebas).
- **Archivos modificados:** `frontend/lib/ui/pantallas/pantalla_caja.dart`, `frontend/lib/ui/widgets/control_cantidad.dart`, `frontend/lib/ui/tema.dart`, `frontend/lib/ui/widgets/iconos_cafeteria.dart`, `docs/sprints.md`, `docs/DESIGN.md`, `docs/guia-colaborador.md`, `AGENTS.md`.
- **Pruebas ejecutadas:**
  - Frontend, desde `frontend/`: `dart format .` sin cambios pendientes; `flutter analyze` → `No issues found!`; `flutter test` → **97 pruebas en verde** (87 previas + 10 nuevas de `caja_sprint9_test.dart`); `flutter build web` → `√ Built build\web`.
  - Backend: sin cambios de código, no se ejecutó.
- **Hallazgo (sin corregir, requiere autorización):** el total de Capturar suma solo los productos visibles con el filtro/búsqueda actual, mientras el pedido enviado incluye todos los seleccionados. Es una inconsistencia previa a este sprint; el panel nuevo la advierte con una nota, y corregir el cálculo exige autorización aparte.
- **Pendientes:** revisión visual humana; corrección del total filtrado (si se autoriza); commit/push no autorizados.

## Sprint 10 — Mejora integral del panel Caja (07/12/2026, spec 017) — implementado y verificado (sin commit)

- **Objetivo:** convertir el rediseño visual de Caja en un panel de cajero confiable: total real frente al pedido enviado, pedido completo, búsqueda y reintentos, búsqueda/orden y detalle en Cobrar, Corte por fecha e imagen del producto en el catálogo.
- **Spec asociada:** `specs/017-mejora-panel-caja/spec.md` (aprobada el 07/12/2026 con «hazlo»). Historias HU-01 a HU-05 *Verificadas* en la spec.
- **Cambios frontend (solo presentación, sin tocar repositorios ni contratos):**
  - Capturar: el total suma todas las cantidades seleccionadas aunque el filtro oculte productos, el panel lista todas las líneas, la búsqueda se puede limpiar con indicador y mensaje vacío, y la cancelación conserva la solicitud para reintento.
  - Cobrar: búsqueda por folio o cliente, selector de orden y contadores; cada pedido se expande para ver sus productos.
  - Corte: consulta por fecha con regreso a hoy, conservando el corte visible si falla.
  - Catálogo: imagen real del producto con respaldo cuando no existe.
  - Banda azul compartida `PestanasAzules` en Administración, Caja y Pedidos/Historial, con etiquetas blancas e indicador naranja.
- **Archivos del sprint:** `frontend/lib/ui/pantallas/pantalla_caja.dart`, `frontend/lib/ui/widgets/pestanas_azules.dart` (nuevo), `frontend/lib/ui/widgets/iconos_cafeteria.dart`, `frontend/lib/ui/pantallas/pantalla_administracion.dart`, `frontend/lib/ui/pantallas/pantalla_mis_pedidos.dart`, `frontend/lib/ui/tema.dart`; pruebas `frontend/test/ui/caja_sprint10_test.dart` y `frontend/test/ui/pestanas_azules_test.dart` (nuevas); documentación `specs/017-mejora-panel-caja/spec.md`, `docs/sprints.md`, `docs/DESIGN.md`, `docs/guia-colaborador.md` y `AGENTS.md`.
- **Pruebas ejecutadas:**
  - `flutter test test/ui/caja_sprint10_test.dart` → **11 pruebas en verde** (total, búsqueda, Cobrar, detalle, corte por fecha, imagen y anchos 360/430/600/900/1200).
  - La suite completa del frontend (**122 pruebas**) pasa e incluye estas pruebas; `flutter analyze` sin issues y `flutter build web` OK.
  - Backend: sin cambios de código, no se ejecutó.
- **Cierre:** autorizado por el usuario el 07/12/2026 al pedir documentar los sprints pendientes y subir los cambios.

## Sprint 11 — App del cliente y web para los roles internos (07/12/2026, spec 018) — implementado y verificado (sin commit)

- **Objetivo:** con un solo proyecto Flutter, generar la app del CLIENTE (APK Android con orientación vertical fija y PWA instalable) y la web interna para ADMIN, CAJA y COCINA, con acceso estricto por plataforma.
- **Spec asociada:** `specs/018-app-cliente-web-internos/spec.md` (aprobada por el usuario el 07/12/2026 con «implementa los cambios»).
- **Decisiones del usuario:** APK Android + PWA para el cliente; acceso estricto por plataforma; un solo proyecto Flutter; orientación vertical fija.
- **Cambios frontend:**
  - `lib/config/modo_aplicacion.dart`: `ModoAplicacion { cliente, panel }` resuelto por `--dart-define=MODO_APP`, con web = panel y app nativa = cliente por defecto.
  - `lib/core/acceso/acceso_por_plataforma.dart`: matriz rol × modo y mensajes de rechazo; la app del cliente solo admite CLIENTE y el panel solo ADMIN/CAJA/COCINA.
  - `pantalla_bienvenida.dart`: tras el login se valida el rol; si no corresponde se cierra la sesión local y se muestra el mensaje. El registro de cuentas se oculta en el panel.
  - `configuracion_api.dart`: `API_BASE_URL` sigue ganando; web `localhost:8081`, emulador Android `10.0.2.2:8081`, resto `localhost:8081`.
  - Android: permiso `INTERNET` en el manifest principal, etiqueta `Cafetería ITSH`, `screenOrientation="portrait"` y HTTP en claro solo en debug.
- **Archivos creados:** `specs/018-app-cliente-web-internos/spec.md`, `frontend/lib/config/modo_aplicacion.dart`, `frontend/lib/core/acceso/acceso_por_plataforma.dart`, `frontend/test/core/acceso_por_plataforma_test.dart`, `frontend/test/config/configuracion_api_test.dart` y `frontend/test/ui/acceso_plataforma_test.dart`.
- **Archivos modificados:** `frontend/lib/config/configuracion_api.dart`, `frontend/lib/ui/pantallas/pantalla_bienvenida.dart`, `frontend/android/app/src/main/AndroidManifest.xml`, `frontend/android/app/src/debug/AndroidManifest.xml`, `frontend/README.md`, `docs/sprints.md`, `docs/AGENTS.md` y `AGENTS.md`.
- **Pruebas ejecutadas:**
  - Frontend, desde `frontend/`: `dart format .` (1 archivo ajustado); `flutter analyze` → `No issues found!`; `flutter test` → **122 pruebas en verde**; `flutter build web --dart-define=MODO_APP=panel` → OK; `flutter build web --dart-define=MODO_APP=cliente` → OK; `flutter build apk --debug` → `√ Built build\app\outputs\flutter-apk\app-debug.apk` (~150.8 MB, 229.3 s).
  - Backend: sin cambios de código, no se ejecutó.
- **APK release para compartir (08/12/2026):** tras la revisión visual del usuario se habilitó temporalmente HTTP en claro también en release (`AndroidManifest.xml` principal) y se genera el APK **release universal** (`app-release.apk`, 51.7 MB) con `API_BASE_URL=http://192.168.1.70:8081`. La instalación en el teléfono quedó pendiente: el dispositivo ya no estaba conectado al terminar la compilación. Se mantiene la firma debug: sirve para compartir por sideload, no para Play Store.
- **APK release instalado (08/12/2026):** `adb install -r app-release.apk` → `Success` en el teléfono `24069PC21G`. Se creó la regla de firewall `cafeITSH backend 8081` (TCP entrante 8081, perfil privado) con autorización del usuario y la conectividad desde el teléfono se verificó con `curl` → **HTTP 200** contra `http://192.168.1.70:8081/api/menu/productos`.
- **Pendientes:** aceptar las licencias de Android faltantes (`flutter doctor --android-licenses`); firma de producción, iconos y publicación en Play Store; despliegue real de los dos builds web con HTTPS; commit/push del APK release no autorizados.

## Restricción de temas del asistente IA (08/12/2026, spec 019) - implementado y verificado (sin commit)

- **Objetivo:** que el asistente IA de ADMIN solo responda preguntas con contexto de la app y diga explícitamente cuándo la pregunta es de otro tema.
- **Spec asociada:** `specs/019-restriccion-temas-asistente-ia/spec.md` (aprobada por el usuario el 08/12/2026).
- **Decisiones del usuario:** filtro determinista + prompt reforzado; mensaje fijo como burbuja normal del asistente (HTTP 200, no error); spec nueva 019.
- **Backend:**
  - Nuevo `service/FiltroTemaAsistenteIa`: normaliza (minúsculas, sin acentos ni signos), acepta raíces y palabras del dominio (ventas, pedidos, productos, cancelaciones, horarios, caja, cocina, usuarios, etc.), saludos y frases de ayuda; permite seguimientos de hasta 6 palabras si el historial reciente del usuario trata del negocio; rechaza tareas ajenas evidentes (poema, chiste, cuento, traducción, programa/código, algoritmo, etc.) aunque mencionen el negocio.
  - `ServicioAsistenteIaAdmin`: si el filtro rechaza, devuelve `MENSAJE_FUERA_DE_TEMA` («Solo puedo responder preguntas con contexto de la app: …») con `resumenContexto` nulo y **sin** llamar a OpenRouter ni calcular el resumen; el prompt de sistema declara el alcance y ordena usar ese mismo mensaje para temas ajenos.
  - Sin endpoints, DTO, migraciones ni dependencias nuevas.
- **Frontend:** sin cambios; el widget ya muestra la respuesta como burbuja del asistente.
- **Archivos creados:** `specs/019-restriccion-temas-asistente-ia/spec.md`, `backend/src/main/java/com/cafeitsh/backend/service/FiltroTemaAsistenteIa.java` y `backend/src/test/java/com/cafeitsh/backend/service/FiltroTemaAsistenteIaTests.java`.
- **Archivos modificados:** `backend/src/main/java/com/cafeitsh/backend/service/ServicioAsistenteIaAdmin.java`, `backend/src/test/java/com/cafeitsh/backend/service/ServicioAsistenteIaAdminTests.java`, `backend/src/test/java/com/cafeitsh/backend/controller/ControladorAsistenteIaAdminTests.java`, `docs/endpoints-api.md` y esta bitácora.
- **Pruebas ejecutadas:**
  - Afectadas: `mvnw.cmd test -Dtest=FiltroTemaAsistenteIaTests,ServicioAsistenteIaAdminTests,ControladorAsistenteIaAdminTests` → **24 pruebas, 0 fallos, 0 errores** (17 del filtro, 4 del servicio y 3 del controlador).
  - Backend completo, desde `backend/` con MySQL real, `DB_PASSWORD` y `JWT_SECRET`: `mvnw.cmd test` → **215 pruebas, 0 fallos, 0 errores** (195 previas + 20 nuevas); `mvnw.cmd package` → **BUILD SUCCESS**.
- **Pendientes:** revisión visual humana; commit/push no autorizados.
- **Ajuste posterior (08/12/2026):** tras el error «El asistente IA agotó el límite de tokens antes de responder» con el modelo de razonamiento `nvidia/nemotron-3.5-lightning:free`, el modelo por defecto pasa a `google/gemma-4-26b-a4b-it:free` (instructivo generalista, MoE rápido, 262k de contexto) tras recibir 429 repetidos con `google/gemma-4-31b-it:free`; se cambió en `application.yaml` y en el respaldo de `ClienteOpenRouter`, y sigue siendo configurable con `OPENROUTER_MODELO`. La cuota diaria de modelos gratuitos de la cuenta estaba casi intacta (`used 2 / limit 50`), así que el 429 era transitorio del proveedor. Verificación: `mvnw.cmd test` → **215 pruebas, 0 fallos**; `mvnw.cmd package` → **BUILD SUCCESS**.
- **Manejo del 429 (08/12/2026):** `ClienteOpenRouter` reintenta una vez con espera (respeta `Retry-After`, con tope de 30 s y 5 s por defecto) y registra en el log el código, `Retry-After`, `X-RateLimit-Limit/Remaining/Reset` y el cuerpo recortado del error; el mensaje al usuario distingue límite de la cuenta (cuando vienen cabeceras `X-RateLimit-*`) de saturación del proveedor. Verificación: `mvnw.cmd test` → **215 pruebas, 0 fallos**; `mvnw.cmd package` → **BUILD SUCCESS**.

## Limpieza automática del residuo de pruebas (08/12/2026) — implementado y verificado (sin commit)

- **Objetivo:** eliminar el residuo que cada corrida de `mvnw.cmd test` acumulaba en MySQL y hacer que las suites de integración limpien sus propios datos.
- **Diagnóstico:** los registros vistos en administración con sufijos numéricos (`Tipo inválido272851982316099`, `Cat cocina Pan cocina 272848184158000 272850953197400`, etc.) eran datos de prueba creados con `System.nanoTime()` por las suites de integración contra MySQL real; la interfaz solo mostraba el `nombre` guardado. Estado previo medido: **508 usuarios** (4 protegidos), ~250 categorías de prueba, **287 productos**, **160 pedidos**, 160 ítems, 80 pagos y 8 menús del día.
- **Cambios en las pruebas backend (para que no se repita):**
  - `@Transactional` de Spring en `ControladorMenuTests`, `ControladorCajaTests`, `ControladorCocinaTests`, `ControladorOperacionPorRolTests`, `ControladorPedidoTests` y `ControladorImagenTests`: cada prueba hace rollback al terminar y no persiste nada.
  - `ControladorAutenticacionTests` comparte datos entre métodos (por `@Order`), así que no puede usar rollback por prueba: se marcó `@TestInstance(PER_CLASS)` y se agregó un `@AfterAll` que borra las cuentas creadas por la clase.
- **Limpieza de la BD (procedimiento de la spec 010, autorizado por la 015):** respaldo previo fuera del repositorio en `C:\Users\tsssb\AppData\Local\Temp\opencode\cafeitsh_db_antes_limpieza_20261208.sql` (182 KB). Borrado en una transacción de pagos, ítems, pedidos, menús del día y sus relaciones, productos, categorías y usuarios no protegidos; `flyway_schema_history` intacto (6 migraciones), sin `DROP` ni `TRUNCATE` y sin borrar volúmenes de Docker. El menú comercial existente se conservó (5 categorías y 15 productos, con el mismo id, precio, descripción y estado).
- **Verificación final:** 4 cuentas protegidas (`admin@cafeitsh.mx`, `caja@cafeitsh.mx`, `cocina@cafeitsh.mx`, `cliente@cafeitsh.mx`), 5 categorías, 15 productos y 0 en pedidos, ítems, pagos y menús del día; los mismos conteos se comprobaron después de correr las pruebas.
- **Archivos modificados:** `backend/src/test/java/com/cafeitsh/backend/controller/ControladorAutenticacionTests.java`, `ControladorCajaTests.java`, `ControladorCocinaTests.java`, `ControladorImagenTests.java`, `ControladorMenuTests.java`, `ControladorOperacionPorRolTests.java`, `ControladorPedidoTests.java`, `docs/guia-colaborador.md`, `AGENTS.md` y esta bitácora.
- **Pruebas ejecutadas:** desde `backend/` con MySQL real, `DB_PASSWORD` y `JWT_SECRET`: `mvnw.cmd test` → **215 pruebas, 0 fallos, 0 errores**; `mvnw.cmd package` → **BUILD SUCCESS** (215 pruebas). Sin cambios en frontend, no se ejecutaron sus pruebas.
- **Pendientes:** revisión humana; commit/push no autorizados.

## Siembra de datos demo limpios para el panel de ADMIN (08/12/2026) — verificado (sin commit)

- **Objetivo:** que el panel de administración (tarjetas y asistente IA) muestre datos reales de ejemplo en lugar de ceros, sin repetir el problema del residuo de pruebas: sin sufijos `System.nanoTime()`, solo nombres comerciales y las cuentas protegidas.
- **Datos sembrados en MySQL** (script manual, una transacción): 15 pedidos de los últimos 14 días con sus ítems del menú comercial y totales calculados a partir de los ítems (9 `ENTREGADO` con 3 archivados, 1 `LISTO`, 1 `EN_PREPARACION`, 1 `PAGADO`, 1 `PENDIENTE` y 2 `CANCELADO`), 13 pagos coherentes con su estado (`SIMULADO`, `EFECTIVO` y `TRANSFERENCIA`), y un menú del día (08/12/2026) con 3 productos como borrador.
- **Resultado visible en el panel:** Ventas realizadas **12**, Total ventas **$953.00**, Ticket promedio **$79.42**, Cancelados **2 ($150.00)**, Pendientes **1**, Pedidos archivados **3** y Menú del día **1** (la tarjeta cuenta registros de menú). Top de productos y horas pico también quedan con datos.
- **Decisión sobre el menú del día:** se deja como borrador (`publicado = 0`). Publicado, el backend restringe cada pedido a los productos del menú de la fecha y las suites de integración crean sus propios productos, lo que las haría fallar (se comprobó: 24 fallos con el menú publicado; 6 por un enum inválido en el sembrado, corregido; 0 tras dejarlo como borrador). Se puede publicar desde la interfaz cuando se quiera usar ese día.
- **Sin tocar:** las 4 cuentas protegidas, las 5 categorías y 15 productos del menú comercial, y `flyway_schema_history`.
- **Verificación:** `mvnw.cmd test` → **215 pruebas, 0 fallos**; `mvnw.cmd package` → **BUILD SUCCESS**; estado final de la BD: 4 usuarios, 5 categorías, 15 productos, 15 pedidos, 13 pagos, 1 menú y 3 archivados.
- **Pendientes:** revisión visual del panel; commit/push no autorizados.

## Migración de MySQL a PostgreSQL (10/12/2026, spec 020) — verificado (sin commit)

- **Objetivo:** sustituir MySQL 8 por PostgreSQL 17 como motor de persistencia conservando esquema, datos y comportamiento. Rama nueva `migracion-postgresql` (sobre `main`, que traía cambios sin commit del usuario de los APK, los cuales se conservaron intactos). Aprobación del usuario: «pasar toda la db a postgresql, genera un plan» + «hazlo, pero crea una nueva rama».
- **Decisión (por defecto, documentada en la spec):** conservar los datos existentes; puerto **5432**; reutilizar `DB_PASSWORD` de `database/.env` (no se modificó ni se citó); semántica nativa de PostgreSQL para búsquedas/unicidad (PostgreSQL es sensible a acentos donde `utf8mb4_unicode_ci` no lo era — diferencia documentada, sin `unaccent` ni índices funcionales); reescribir V1–V6 para PostgreSQL (base nueva sin historial; excepción documentada a «nunca editar una migración ya aplicada»).
- **Archivos modificados:** `database/docker-compose.yml` (servicio `postgres:17` `cafeitsh-postgres`; MySQL quedó comentado; volúmenes `postgres_data` y `mysql_data` conservados), `backend/pom.xml` (`postgresql` + `flyway-database-postgresql` en lugar de `mysql-connector-j` + `flyway-mysql`), `backend/src/main/resources/application.yaml` (URL `jdbc:postgresql://localhost:5432/cafeitsh_db`), las 6 migraciones `V1`–`V6` (sintaxis PostgreSQL: `GENERATED BY DEFAULT AS IDENTITY`, `TIMESTAMP`, sin `ON UPDATE`/`ENGINE`/`CHARSET`, `CREATE INDEX` fuera de `CREATE TABLE` en V4), comentarios de 4 suites (`…PostgreSQL real`), `backend/HELP.md`, `AGENTS.md`, `docs/AGENTS.md`, `README.md`, `docs/guia-colaborador.md`, `.specify/memory/contitution.md` y esta bitácora. **Creados:** `specs/020-migracion-postgresql/spec.md`.
- **Migración de datos (8 tablas):** `mysqldump` del origen (el aviso de privilegio `PROCESS` en tablespaces no detuvo la exportación) → transformación en PowerShell (quita backticks, convierte booleanos `1/0` → `true/false` por columna porque PostgreSQL rechaza enteros en `boolean`, omite `flyway_schema_history`, ordena por dependencia de FKs) → importación con `psql` en una transacción con `SET standard_conforming_strings = off` (los escapes `\'`/`\\`/`\n` de MySQL se interpretan igual) → `setval` de las 8 secuencias a `MAX(id)+1`.
- **Verificación de datos:** conteos idénticos (4 usuarios, 5 categorías, 15 productos, 15 pedidos, 27 ítems, 13 pagos, 1 menú, 3 ítems de menú); sumas iguales (`SUM(total)=1146.00`, `SUM(monto)=1033.00`); los 15 nombres de productos byte a byte idénticos con acentos intactos (5 con acentos); conteos repetidos tras la suite → rollback confirmado. Los aparentes `?`/`Ǹ` en salidas intermedias eran artefactos de codificación de consola, no datos.
- **Pruebas ejecutadas:** desde `backend/` con `DB_PASSWORD` y `JWT_SECRET` contra PostgreSQL real: `mvnw.cmd test` → **215 pruebas, 0 fallos**; `mvnw.cmd package` → **BUILD SUCCESS** (2 corridas completas, la última sobre el estado final). Flyway aplicó V1–V6 en la base nueva y `ddl-auto: validate` pasó.
- **Consulta `HOUR()`:** el resto del suite la tiene mockeada; se creó una prueba temporal `@SpringBootTest` que ejecutó las 6 consultas de `ConsultaAnaliticaIaRepository` contra la base real (SQL generado: `extract(hour from p1_0.creado_en)`), pasó y se eliminó.
- **Verificación en vivo (`mvnw.cmd spring-boot:run`, luego detenido):** `GET /api/menu/productos` → 200 con 15 productos; `POST /api/auth/login` de `admin@cafeitsh.mx` → 200 con JWT (cuenta migrada); `GET /api/administracion/ia/resumen` → 200 con datos reales (12 ventas, $953.00, horas pico pobladas).
- **Respaldo intacto:** contenedor `cafeitsh-mysql` y volumen `mysql_data` sin tocar (el servicio solo quedó comentado en el compose; no se borraron datos ni volúmenes).
- **Pendientes:** commit/push no autorizados; borrar el respaldo MySQL solo con autorización explícita; revisión visual humana; nota: `docker compose up -d` avisa de huérfano `cafeitsh-mysql` (se puede omitir con `--remove-orphans` cuando se autorice limpiar).

## Revisión final integral de interfaz y funcionalidad (10/12/2026) - verificado (sin commit)

- **Objetivo:** revisión completa antes de la presentación: identidad visual unificada, todos los botones ejecutando su acción real, navegación entre módulos, revisión técnica del código y pruebas. Aprobación del usuario para corregir directamente. **Decisión de diseño (usuario):** aplicar a todos los módulos el estilo de encabezado del módulo de Caja (fondo azul con letras blancas), antes reservado a Caja por las specs 015-017.
- **Unificación visual:** `encabezado_pantalla.dart` aplica por defecto la identidad azul de Caja (fondo `azulCaja`, título blanco, subtítulo blanco al 72 %, botón de volver y acciones blancos, ilustración adaptada a fondo oscuro); borde inferior recto para que las bandas `PestanasAzules` se fusionen sin costuras y redondeado cuando la franja va dentro del encabezado (Caja, sin cambios en su módulo). Tipografía llevada a la escala `TemaCafeteria` en bienvenida, detalle de producto, inicio y perfil; encabezado de Perfil fuera del scroll con el padding estándar. La única paleta de color en `lib/` sigue siendo la de `tema.dart`.
- **Backend (spec 009 que prevalece):** `PedidoRepository.buscarPendientesPreparacion` ahora devuelve `PAGADO`, `EN_PREPARACION` y `LISTO`. Antes solo `PAGADO`: tras "Iniciar preparación" el pedido desaparecía del tablero, los botones `Terminado` y `Marcar entregado` eran inalcanzables y los pedidos quedaban varados en `EN_PREPARACION`. Contradicción con `specs/cocina/spec.md` (Sprint 4, "la lista contiene únicamente PAGADO") resuelta a favor de la spec 009 (líneas 45, 82 y 183), que prevalece.
- **Funcionalidad corregida (62 hallazgos de4 auditorías por módulo, todos aplicados salvo los anotados como pendientes):**
  - *Cliente:* "Reintentar" de pago ya no crea ni cobra un pedido cuando el error venía del selector de hora; doble conversión de zona horaria en `ValidadorEntrega` (una sola implementación de `ahoraEnMexico`, delegada a `Formato`); un fallo puntual de búsqueda ya no deja la pantalla de menú bloqueada en error; cancelación exitosa ya no reporta error falso si falla la recarga; estados vacíos y de carga en búsqueda; aviso y bloqueo de pago con horario cerrado; chips de hora deshabilitados durante el proceso e invalidación del pedido creado al cambiar la hora; `ControlCantidad` deshabilitado en los límites del detalle; pull-to-refresh de "Mis pedidos" sin auto-desmontaje; etiquetas "Ver aviso de pedido listo"/"Volver al seguimiento"; regex de correo; perfil que siempre refresca; controles de bienvenida bloqueados durante el proceso; paginación reajustada tras recargas; carrito que notifica una sola vez.
  - *Caja/Cocina/Entregas:* botones de transición bloqueados durante la petición (doble toque → 409); confirmación antes de "Marcar entregado" (spec 009); tokens de secuencia en las tres pantallas (sin listados viejos); errores de acción con SnackBar en lugar de sustituir toda la pantalla; error de búsqueda bajo el campo (no borra catálogo ni carrito); "Reintentar" de escritura ya no puede reejecutar una operación vieja tras un fallo de búsqueda; diálogo de cobro que permanece abierto en fallo (retry real) y "Cerrar" deshabilitado durante la operación (sin `contexto` desmontado); debounce en la búsqueda de Cobrar; total con `Formato.dinero` y `nombreVisible`; switches de reembolso cruzados; pestaña Corte con carga visible; tiempo/retraso con hora de México; auto-refresco de Entregas; formato de ítems unificado `×`.
  - *Administración/IA:* historial del chat acotado a 10 mensajes capturados antes de mutar (rompía con 400 desde el 6.º envío) sin duplicar el mensaje actual; `mensajeDeError` en el asistente; `maxLength` 1200; error del chat conserva el texto con botón "Reintentar"; placeholder de chat vacío; resumen con Top 3 y horas pico; errores de validación del menú del día como SnackBar en lugar de error de carga con "Reintentar"; validación de precio dentro del diálogo; botón de producto "Desactivar"; aviso de cuenta protegida; cuadrícula del menú del día como el resto del módulo.
  - *Capa técnica:* selector de imagen que no se cuelga al cancelar; validación de `token`/`usuario` en login (sin sesión falsa `"null"`); casts seguros en 5 modelos; timeout de 15 s en IO y web; `Content-Type` respetado en IO; errores de red uniformes (`ExcepcionRed`) sin enmascarar `ExcepcionApi`; filename de multipart sanitizado; URL base sin barra final duplicada; descripción PWA unificada y `orientation: portrait`; `deprecated_member_use` solo en los dos archivos con `dart:html`.
- **Archivos modificados (40):** `backend/.../repository/PedidoRepository.java`; `frontend/lib/` — `ui/widgets/{encabezado_pantalla,formularios_operativos,asistente_ia_admin,control_cantidad}.dart`; `ui/pantallas/` — `navegacion_principal.dart` y `pantalla_{caja,cocina,entregas,administracion,administracion_inicio,menu_dia,bienvenida,inicio,detalle_producto,carrito,pago_recogida,estado_pedido,pedido_listo,mis_pedidos,perfil}.dart`; `estado/{carrito,validador_entrega}.dart`; `modelos/{formato,producto,usuario,categoria,categoria_admin,producto_admin}.dart`; `repositorios/repositorio_autenticacion.dart`; `core/red/{cliente_api_io,cliente_api_web}.dart`; `core/plataforma/seleccion_imagen_web.dart`; `config/configuracion_api.dart`; `frontend/analysis_options.yaml`; `frontend/web/{index.html,manifest.json}`; `frontend/test/` — `widget_test.dart`, `modelos/validador_entrega_test.dart`, `ui/{panes_lectura,caja_sprint9,caja_sprint10}_test.dart`; `docs/bitacora-desarrollo.md`.
- **Pruebas ejecutadas:** frontend — `dart format .` (sin cambios pendientes), `flutter analyze` → **0 issues**, `flutter test` → **123 pruebas, 0 fallos** (4 actualizadas a los nuevos comportamientos intencionales: confirmación de entrega, debounce de 350 ms en búsqueda de Cobrar, formato `1 ×` y mensaje controlado del chat IA), `flutter build web` → `√ Built build\web`. Backend — `mvnw.cmd test` → **215 pruebas, 0 fallos**; `mvnw.cmd package` → **BUILD SUCCESS**.
- **Verificación en vivo:** `mvnw.cmd spring-boot:run` (`:8081`) y `flutter run -d web-server --web-port 5173` → **HTTP 200 en ambos**; login `cocina@cafeitsh.mx` → `GET /api/cocina/pedidos` con 3 pedidos en `PAGADO`/`EN_PREPARACION`/`LISTO` (H1 confirmado en vivo); login `admin@cafeitsh.mx` → resumen IA 200; login `cliente@cafeitsh.mx` → pedidos 200. Sin mutación de datos sembrados.
- **Entorno:** Smart App Control de Windows bloqueaba `flutter_tester.exe` (binario sin firma, issue conocido de Flutter); el usuario lo desactivó para poder ejecutar `flutter test`.
- **Pendientes:** commit/push no autorizados; sin eliminación de código muerto ni refactorizaciones de duplicación (401 ×10, resumen de compra ×2) por la restricción de no eliminar funcionalidades; URL base de web sigue en `localhost:8081` (la PWA en celular requiere `--dart-define=API_BASE_URL` con la IP del host, pendiente de decisión); HTTPS documentado como obligatorio para despliegue real; avisos del cliente solo en memoria (se crean al abrir el seguimiento); borrador de menú del día irrecuperable fuera de la pantalla (pendiente D-B1, requiere endpoint nuevo); `pantalla_experiencia_rol.dart` conserva ramas inalcanzables (destino siempre `inicio`); selector de imagen sin selector en móvil (limitación conocida de la spec).



## Dockerización de backend y frontend (13/12/2026, spec 021) - verificado (sin commit)

- **Objetivo:** una imagen Docker por aplicación para desplegar el sistema completo en contenedores, sin tocar código Java ni Dart. Aprobación del usuario: «spec, si lo creas; build dentro de Docker; puertos 8080/5173 correctos», con las decisiones «una imagen por app», «los dos modos de frontend (cliente y panel)» y, tras el conflicto de puerto, «mantener la web del cliente y compilar el APK».
- **Archivos creados:** `specs/021-dockerizacion/spec.md`, `backend/Dockerfile` (multietapa `maven:3.9-eclipse-temurin-17` → `mvn -B -DskipTests package`, luego `eclipse-temurin:17-jre` con el jar en `/app`), `backend/.dockerignore`, `frontend/Dockerfile` (multietapa con `plugfox/flutter:3.47.2` —misma versión Flutter/Dart 3.13.2 que la local, ya que Cirrus no publicaba esa etiqueta— y `nginx:alpine`; un solo Dockerfile para los dos modos vía `ARG MODO_APP`), `frontend/nginx.conf` y `frontend/.dockerignore`. **Modificado:** `database/docker-compose.yml` con los servicios `backend`, `frontend-cliente` y `frontend-panel` (agregados al mismo proyecto para compartir la red con `postgres` y conservar el volumen `postgres_data`; el servicio `postgres` y los volúmenes no se tocaron).
- **Configuración sin tocar `application.yaml`:** `SPRING_DATASOURCE_URL=jdbc:postgresql://postgres:5432/cafeitsh_db` (relaxed binding) sobreescribe la URL en `localhost`; `DB_PASSWORD` se interpola desde `database/.env` (no se citó su contenido) y `JWT_SECRET` es obligatoria con mensaje claro de Compose (`:?`); `ADMIN_CORREO`/`ADMIN_PASSWORD` opcionales para el inicializador. Imágenes de productos montadas en `/app/imagenes` desde `backend/imagenes` (bind mount verificado, con el subdirectorio `productos/` existente visible dentro del contenedor).
- **Puerto de la PWA del cliente:** el plan aprobaba `8080`, pero lo tiene ocupado `tnslsnr` (Oracle TNS Listener, PID 7796) en esta máquina; se cambió a **3000**, que ya está en la lista de CORS, sin editar ningún archivo de configuración (decisión del usuario; documentado en la spec).
- **Pruebas del backend:** `mvnw.cmd test` → **215 pruebas, 0 fallos**; `mvnw.cmd package` → **BUILD SUCCESS** (contra PostgreSQL real con `DB_PASSWORD` de `database/.env` y `JWT_SECRET`). Un primer intento falló por un error del agente: se leyó `.env` de la carpeta `backend/` en lugar de `database/` («password authentication failed for user cafe_admin»); con la ruta correcta todo pasó.
- **Builds:** `docker compose build` → imágenes `database-backend`, `database-frontend-cliente` y `database-frontend-panel` construidas (exit 0; descarga inicial de ~1 GB de imágenes base). APK del cliente compilado en local según lo pedido: `flutter build apk --release` → `app-release.apk` (51.8 MB, exit 0) y `flutter build apk --debug` → `app-debug.apk` (158.5 MB, exit 0); el APK sigue fuera de Docker (spec 021, fuera de alcance).
- **Verificación en vivo:** `docker compose up -d` → **4 contenedores `running`** (`cafeitsh-postgres`, `cafeitsh-backend`, `cafeitsh-frontend-cliente`, `cafeitsh-frontend-panel`); HTTP **200** en `http://localhost:3000`, `http://localhost:5173` y `http://localhost:8081/api/menu/productos`; los 4 logins protegidos → **200** (`admin`, `caja`, `cocina`, `cliente`); `GET /api/pedidos` con token de CLIENTE → 200 con `Access-Control-Allow-Origin: http://localhost:3000`; resumen IA de ADMIN → 200; Java 17 dentro del contenedor; `main.dart.js` distinto en cada puerto (builds `MODO_APP=cliente` y `MODO_APP=panel` verificados en los logs del build). Sin mutación de datos (los conteos de la spec 020 siguen intactos: 4 usuarios).
- **Pendientes:** commit/push no autorizados; revisión visual humana de las tres URLs; `JWT_SECRET` debe definirse en la shell antes de `docker compose up`/`build`; `docker compose up` sigue avisando del huérfano `cafeitsh-mysql` (no se usa `--remove-orphans` sin autorización); primera reconstrucción lenta por las descargas; la URL de la API en web sigue en `localhost:8081` (para celulares en la misma red requiere `--dart-define=API_BASE_URL` con la IP del host, pendiente previo).


## Pestañas tipo pastilla unificadas en los apartados internos (14/12/2026, spec 022) - verificado (sin commit)

- **Objetivo:** que todos los apartados de ADMIN, CAJA y COCINA se vean como la pantalla de «Pedidos archivados»: pestañas tipo pastilla (píldora activa en blanco con texto azul, inactiva con borde blanco al 35 % y subrayado naranja animado) dentro de la banda azul, y banner a todo el ancho con esquinas inferiores redondeadas en los apartados sin pestañas. Aprobación del usuario: «apruebi» al plan presentado; spec nueva por la regla de `AGENTS.md` (021 ya estaba ocupada).
- **Creados:** `specs/022-pestanas-pastilla-unificadas/spec.md`, `frontend/lib/ui/widgets/pestanas_pastilla.dart` (`Pastilla` + `PestanasPastilla`, lógica extraída de `pantalla_mis_pedidos.dart` sin cambiar su apariencia) y `frontend/test/ui/pestanas_pastilla_test.dart` (4 pruebas).
- **Modificados:** `pantalla_mis_pedidos.dart` (usa el widget compartido), `pantalla_administracion.dart` (deja `DefaultTabController` por un `TabController` propio con `dispose` y sus 4 pastillas: Categorías, Productos, Usuarios, Asistente IA), `pantalla_caja.dart` (`_franjaEncabezado` usa pastillas Capturar/Cobrar/Corte conservando las insignias), `encabezado_pantalla.dart` (parámetro `redondearInferior`), `iconos_cafeteria.dart` (iconos `categoria` y `asistenteIa`), y los banners de `pantalla_administracion_inicio.dart`, `pantalla_menu_dia.dart`, `pantalla_entregas.dart`, `pantalla_cocina.dart` y `pantalla_experiencia_rol.dart` (encabezado fuera del `ListView` con padding 16 —full-bleed— y `redondearInferior`, dejando el `RefreshIndicator` solo sobre la lista).
- **Alcance:** solo apartados con pestañas/contenido de ADMIN, CAJA y COCINA; **Perfil** y las pantallas del CLIENTE quedan intactas (sin `redondearInferior`). Sin cambios de backend, de reglas de negocio ni de etiquetas de pestaña.
- **Hallazgo durante las pruebas:** la pastilla «Capturar» usaba `IconosCafeteria.agregar` (`Icons.add`), el mismo icono que 5 pruebas localizan con `find.byIcon(Icons.add).first` para agregar productos al pedido; el toque caía en la pastilla y 5 tests fallaron. Corregido a `IconosCafeteria.pedidos` (iconos distintos por pastilla, sin colisiones con los `byIcon` existentes).
- **Pruebas ejecutadas (frontend):** `dart format .` (sin pendientes), `flutter analyze` → **0 issues**, `flutter test` → **127 pruebas, 0 fallos** (4 nuevas; `encabezados_test.dart` actualizado: Caja ahora espera `PestanasPastilla` y `find.byType(TabBar), findsNothing`), `flutter build web` (panel, por defecto) y `flutter build web --dart-define=MODO_APP=cliente` → **OK** los dos.
- **Pendientes:** commit/push no autorizados; revisión visual humana de los cinco apartados con banner redondeado; aviso preexistente (no bloqueante) en `panes_lectura_test.dart` al hacer tap sobre «Perfil» en la navegación lateral, que no impide que la prueba pase.



## Corrección de la caché del frontend en Docker (14/12/2026, spec 021) - verificado (sin commit)

- **Problema:** después de cada `docker compose build` + `docker compose up -d` el navegador seguía mostrando la interfaz anterior en `:5173` y `:3000` (el usuario reportó “NO CAMBIAN LAS INTERFACES”). Causa: `frontend/nginx.conf` (spec 021) marcaba todos los `.js` con `expires 7d` + `Cache-Control: public` (‘max-age=604800’), y Flutter web **no** hashea el nombre de `main.dart.js`, así que el navegador guardaba el bundle viejo 7 días sin revalidar; además, como `flutter_service_worker.js` también estaba cacheado 7 días, el service worker de Flutter seguía sirviendo desde su propia caché la app anterior indefinidamente.
- **Diagnóstico:** el contenedor sí servía el build nuevo (`main.dart.js` de 3,149,725 bytes con la fecha del build de las 08:31 y la imagen reconstruida), pero las respuestas traían `Cache-Control: max-age=604800,public`; en cambio el servidor de desarrollo local (`:5174`) respondía `max-age=0, must-revalidate`, por lo que ahí los cambios sí se veían. El comentario del archivo asumía “nombre estable”, premisa falsa para Flutter web.
- **Cambio (solo configuración, sin tocar Dart ni Java):** `frontend/nginx.conf` eliminó el bloque `location ~* \.(js|css|png|...)$ { expires 7d; add_header Cache-Control "public"; }` y ahora declara `add_header Cache-Control "no-cache"` a nivel de `server` (se hereda a todos los `location`), de modo que cada visita revalida con ETag/Last-Modified y nginx responde **304** sin re-descargar los 3 MB de `main.dart.js`. Validado con `nginx -t` (imagen `nginx:alpine`) → `syntax is ok`.
- **Verificación en vivo:** `docker compose build frontend-panel frontend-cliente` → imágenes reconstruidas (ambos `flutter build web` ✓); `docker compose up -d frontend-panel frontend-cliente` → los dos contenedores `Up` y **HTTP 200** con `Cache-Control: no-cache` y ETag en `/`, `index.html`, `main.dart.js`, `flutter_bootstrap.js`, `flutter_service_worker.js` y `canvaskit/canvaskit.wasm` de `:5173`, y en `main.dart.js` de `:3000`; petición con `If-None-Match` → **304 Not Modified**. `cafeitsh-postgres` y `cafeitsh-backend` no se recrearon (volúmenes y datos intactos).
- **Uso a partir de ahora:** para ver cambios de interfaz basta `docker compose build <servicios>` + `docker compose up -d <servicios>` desde `database/` y un **F5 normal**. **Una sola vez** hay que limpiar la caché vieja del navegador (F12 → Application → Storage → *Clear site data*) para deshacerse del bundle y del service worker guardados con la cabecera anterior; después de eso no hace falta Ctrl+Shift+R.
- **Pendientes:** commit/push no autorizados; revisión visual humana de las pastillas y los banners de la spec 022; el aviso de contenedor huérfano `cafeitsh-mysql` sigue presente (no se usa `--remove-orphans` sin autorización).


## Logo propio del launcher y APK actualizado del cliente (14/12/2026) - verificado (sin commit)

- **Solicitud:** «la versión cliente ya está lista; necesito el APK actualizado y también un logo para la app». Decisiones del usuario en el plan: el logo lo diseña el agente con la paleta del proyecto, se aplica **solo al ícono del launcher Android** (sin PWA ni pantalla de bienvenida) y se genera el **APK release**.
- **Logo creado:** `frontend/asset/logo/logo.svg` (fuente editable, 512×512) con taza de café naranja `#FF7A1A`, vapor y platillo blancos, sobre fondo azul `#0B1F44` —la paleta obligatoria de `docs/DESIGN.md`—. Rasterizado a PNG con Chrome headless (`--headless=new --screenshot`) en los 5 tamaños estándar de Android; sin dependencias nuevas (se rechazó agregar `flutter_launcher_icons` porque basta reemplazar los PNG existentes).
- **Modificados:** los 5 `frontend/android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png` (antes eran el ícono default de Flutter), verificados con dimensiones 48/72/96/144/192 px y legibles incluso a 48 px. No se tocó `pubspec.yaml`, la PWA (`web/icons/`, `favicon.png`) ni código Dart.
- **APK:** `flutter build apk --release --dart-define=MODO_APP=cliente` → `frontend/build/app/outputs/flutter-apk/app-release.apk` (**51.6 MB**, exit 0). Verificación de que el APK incluye el ícono nuevo: los 5 PNG dentro del paquete (`res/*.png`, nombres ofuscados por AAPT2) miden 48/72/96/144/192 px y el extraído de 144 px muestra el logo de la taza (los hashes no coinciden con los del disco porque AAPT2 recodifica los PNG al empaquetar, comportamiento normal).
- **Verificación frontend:** `flutter analyze` → **0 issues**; `flutter test` → **127 pruebas, 0 fallos**.
- **Pendientes:** commit/push no autorizados; instalación y revisión visual del logo en un dispositivo real; la PWA y la pantalla de bienvenida conservan el ícono default (no autorizados en esta tarea).

---

## Estado del repositorio (14/12/2026) - todo commiteado y subido

- **Situación:** todo el trabajo acumulado quedó commiteado y subido a `origin/main` y a la rama `origin/migracion-postgresql`. Commits: `28b7b75` («Specs 020-022: migracion a PostgreSQL, dockerizacion y pestanas tipo pastilla», 81 archivos) y `8e0433d` («Documentacion: README con arranque por Docker y .env.example para PostgreSQL»). Ambas ramas apuntan al mismo commit, la rama tiene su upstream configurado y el árbol de trabajo está limpio.
- **Relevancia para las entradas anteriores:** las marcas históricas «(sin commit)», «sin commit ni push» y «commit/push no autorizados» describen el estado de cada sección en el momento en que se escribió; a partir del 14/12/2026 quedan sin efecto. Se actualizó el texto de estado de `AGENTS.md` y de `docs/sprints.md` para reflejarlo.
- **Verificación previa al push:** `flutter test` → **127 pruebas, 0 fallos** (el aviso de `panes_lectura_test.dart:470` sobre «Perfil» es preexistente y no bloquea). Revisión del contenido: sin `database/.env` (sigue en `.gitignore`), sin claves ni contraseñas (solo placeholders `${DB_PASSWORD}`/`${JWT_SECRET}`), sin `build/` ni `.dart_tool/`; `database/.env.example` solo con marcadores de posición. El backend no se modificó en esa sesión (sus 215 pruebas y `BUILD SUCCESS` quedan registrados en la entrada de la spec 020).
- **Limpieza de stash:** se descartó `stash@{0}` («On main: trabajo local antes de traer main (Sprint 5 parcial)», creado el 05/12/2026). Contenía solo documentación: una versión borrador de la sección del Sprint 5 que describía una clase `ControladorSeguridadEndpointsTests` con 6 pruebas de seguridad **que nunca existió** en el repositorio (verificado: no hay ni el archivo ni sus métodos), más ajustes de estado en `AGENTS.md`, esta bitácora y `docs/sprints.md` que las entradas actuales ya cubren; el Sprint 5 real está documentado con `specs/cierre/spec.md` y `ConfiguracionCorsTests.java`. El parche se guardó como respaldo antes de descartarlo en `C:\Users\tsssb\AppData\Local\Temp\opencode\stash_sprint5_20261205.patch`.


