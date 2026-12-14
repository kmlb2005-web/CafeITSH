# Guía de colaborador — cafeITSH

Guía rápida para quien se une al proyecto o va a ejecutar un sprint. Complementa
`AGENTS.md` (raíz) y `docs/AGENTS.md` (reglas detalladas); **en caso de
contradicción, esos documentos mandan**, con `specs/009-operacion-por-rol/spec.md`
prevaleciendo donde contradiga a specs anteriores y
`specs/010-limpieza-y-crud-eliminacion/spec.md` en borrado físico, eliminación
ADMIN y texto `Terminado`.

---

## 1. Prioridad de consulta

1. `AGENTS.md` (raíz) — estado actual del proyecto.
2. `docs/AGENTS.md` — reglas detalladas (proceso, seguridad, roles, pedidos).
3. `specs/<modulo>/spec.md` — especificación del módulo. **Si no existe spec aprobada, no se implementa.** La spec 009 prevalece donde contradiga a 007/008 y a specs anteriores; la 010 prevalece en borrado físico controlado, eliminación ADMIN y texto `Terminado`.
4. Código existente.
5. Decisiones previamente documentadas (`docs/bitacora-desarrollo.md`, `docs/sprints.md`).

Si un documento contradice al código, **informar la diferencia y esperar decisión**.

## 2. Estado actual del sistema (06/12/2026)

### Stack

| Componente | Tecnología |
|---|---|
| Backend | Spring Boot 4.1.2, Java 17, Maven (`mvnw.cmd`) |
| Seguridad | Spring Security 7 + JWT (jjwt 0.13.0), BCrypt |
| BD | PostgreSQL 17 en Docker (contenedor `cafeitsh-postgres`, host **5432**) |
| Migraciones | Flyway (`backend/src/main/resources/db/migraciones/`) |
| Frontend | Flutter en `frontend/`; diez pantallas del cliente, token JWT solo en memoria |

### Sprints completados

- **Sprint 0** ✅ — base transversal: Flyway, seguridad JWT, autenticación y usuarios.
- **Sprint 1** ✅ — menú: categorías y productos.
- **Sprint 2** ✅ — pedidos: creación y consulta.
- **Sprint 3** ✅ — caja: pago, cancelación y corte básico.
- **Sprint 4** ✅ — cocina: vista de pendientes y transiciones hasta `ENTREGADO`.
- **Sprint 5** ✅ — cierre del backend y documentación de endpoints; CORS configurable.
- **Sprint 6** ✅ — frontend Flutter, rediseño visual y operaciones por rol.
- **Ampliación 009** ✅ — operación completa por rol, búsqueda, menú del día, pago simulado, mostrador y borrado lógico; **ADMIN solo administra**.
- **Ampliación 010** ✅ — limpieza física controlada, eliminación ADMIN de catálogos y usuarios no protegidos, y botón de cocina `Terminado` hacia `LISTO`.
- **Sprint 7** ✅ (spec `013-rediseño-interfaces-responsivas`) — interfaces responsivas por ancho con la paleta actual y administración de imágenes de producto (carga multipart desde ADMIN, vista previa, visualización con fallback al ícono).
- **Sprint 8** 🔄 (spec `014-correccion-mejora-integral-interfaces`) — corrección y mejora integral de las interfaces: funcionamiento real de botones/búsquedas/mensajes, reintentos, sesión expirada, navegación sin bucles, diseño centralizado en el tema, PWA instalable y auditoría por pantalla (`docs/auditoria-interfaz-sprint8.md`).

### Tablas y migraciones

| Migración | Tablas / cambios |
|---|---|
| V1__crear_tabla_usuarios.sql | usuarios |
| V2__crear_tablas_menu.sql | categorias, productos |
| V3__crear_tablas_pedidos.sql | pedidos, pedido_items |
| V4__crear_tabla_pagos_y_auditoria_cancelacion.sql | pagos y auditoría de cancelación/reembolso en pedidos |
| V5__ampliar_operacion_por_rol.sql | `pedidos.tipo/cliente_nombre_mostrador/archivado`, `productos.activo/especial`, `menu_del_dia`, `menu_del_dia_producto`; borrado lógico sin `DELETE`/`DROP`/`TRUNCATE` |
| V6__agregar_imagen_productos.sql | columna `productos.imagen` (`VARCHAR(255) NULL`) para la imagen subida por ADMIN |

No se registró copia de seguridad previa a V5: debe hacerse antes de aplicarla en un entorno real. En local, Flyway la aplicó durante las pruebas.

### Roles y operaciones (specs 009 y 010)

| Rol | Operaciones permitidas | No hace |
|---|---|---|
| ADMIN | Resumen y conteos; catálogos; alta/edición/desactivación y eliminación de usuarios CAJA/COCINA; menú del día; pedidos archivados; `DELETE` físico de categorías, productos y usuarios sin dependencias, excepto cuatro cuentas protegidas | No crea pedidos, no cobra, no cancela y no ejecuta transiciones ni entregas |
| CAJA | Búsqueda/filtro; pedido de mostrador pagado en efectivo; cobro; cancelación; corte; marcar entregas | No administra, no ve tablero de cocina y no sigue pedidos de cliente |
| COCINA | Pedidos `PAGADO` anticipados y de mostrador; `EN_PREPARACION`, `LISTO`, `ENTREGADO` | No cobra, no cancela y no administra |
| CLIENTE | Menú, carrito, pago simulado, seguimiento, cancelación de su `PENDIENTE`, avisos locales y perfil | No ve operaciones internas ni pedidos ajenos |

La autorización se verifica siempre en el backend, nunca solo ocultando pantallas en Flutter.

### Endpoints existentes

Han **44 endpoints** documentados con parámetros y códigos de error en `docs/endpoints-api.md`. Acceso vigente:

| Método y ruta | Acceso |
|---|---|
| `POST /api/auth/registro`, `POST /api/auth/login`, `GET /api/prueba` | público |
| `GET /api/menu/categorias`, `GET /api/menu/productos?categoria=&nombre=`, `GET /api/menu/dia?fecha=`, `GET /api/imagenes/productos/{id}` | público |
| `GET /api/auth/me` | autenticado |
| `POST /api/pedidos`, `POST /api/pedidos/{id}/pago-simulado` | CLIENTE |
| `GET /api/pedidos`, `GET /api/pedidos/{id}` | propios para CLIENTE; todos para CAJA/COCINA/ADMIN; `?archivado=true` solo ADMIN |
| `POST /api/caja/pedidos`, `POST /api/pedidos/{id}/pago`, `GET /api/caja/corte?fecha=` | CAJA |
| `POST /api/pedidos/{id}/cancelar` | CLIENTE dueño en `PENDIENTE`; CAJA en `PENDIENTE`/`PAGADO` |
| `GET /api/cocina/pedidos`, `POST /api/pedidos/{id}/en-preparacion`, `POST /api/pedidos/{id}/listo` | COCINA |
| `POST /api/pedidos/{id}/entregado` | COCINA, CAJA |
| `/api/administracion/**`, `GET /api/menu/dia/{id}/productos`, `/api/usuarios`, `/api/categorias`, `/api/productos`, `DELETE /api/categorias/{id}`, `DELETE /api/productos/{id}`, `DELETE /api/usuarios/{id}`, `POST /api/productos/{id}/imagen` | ADMIN |

> Pedidos: sin edición ni DELETE. Anticipación mínima de **10 minutos** (08:00–20:00, margen de cierre 15, sin alineación a grilla). El anticipado nace `PENDIENTE`; el de mostrador lo registra CAJA ya `PAGADO`, con hora inmediata y sin anticipación. El pago simulado es un endpoint separado que crea `Pago SIMULADO` y pasa `PENDIENTE → PAGADO`. El botón de cocina para `EN_PREPARACION → LISTO` dice **`Terminado`** e invoca `POST /api/pedidos/{id}/listo`: no existe estado `TERMINADO`. La eliminación ADMIN es física, respeta dependencias y conserva cuatro cuentas protegidas.

### Pruebas

- Backend: **215 pruebas** en verde (`mvnw.cmd test`) y `mvnw.cmd package` BUILD SUCCESS, verificados por el agente contra la BD real (PostgreSQL desde la migración de la spec 020); no hay H2 ni Testcontainers. Las suites de integración corren cada prueba en una transacción con rollback, así que no dejan residuo en la base.
- Frontend: `dart format .`, `flutter analyze` sin issues, `flutter test` (**122 pruebas** en verde, incluidas las 11 del panel de Caja del Sprint 10 y las de acceso por plataforma del Sprint 11), `flutter build web` OK en modo panel y PWA del cliente (HTTP 200 en `:5173` verificado en el Sprint 8), y APK Android debug compilado en el Sprint 11.
- E2E contra el backend real: 56 chequeos sin fallos con los cuatro roles y los flujos 009, 20 chequeos sin fallos de la ampliación 010 (`DELETE` por rol, cuentas protegidas, `Terminado → LISTO`) y 13 chequeos sin fallos del Sprint 013 (subida/servido de imágenes, 400/401/403/404 y menú). Las cuatro cuentas protegidas permanecen intactas y la BD local queda limpia tras las pruebas (ver bitácora del 08/12/2026).

## 3. Cómo se trabaja (ciclo por sprint)

1. Leer la spec y documentos relacionados.
2. Revisar el código existente.
3. Proponer plan y archivos a modificar → **esperar aprobación**.
4. Implementar (solo lo aprobado).
5. Ejecutar `mvnw.cmd test` y `mvnw.cmd package`; en frontend, `flutter analyze` y `flutter test`.
6. Informar archivos cambiados y resultados de pruebas.
7. Actualizar `docs/bitacora-desarrollo.md` (sección del sprint) y el estado en `AGENTS.md`.

Antes de redactar cada spec, resolver las **preguntas abiertas** de `docs/sprints.md`
con el patrocinador: las reglas de negocio no se inventan.

## 4. Cómo ejecutar

Desde `database/` (una vez):

```cmd
docker compose up -d
```

Variables de entorno en la shell **antes** de cualquier comando Maven (desde `backend/`):

| Variable | Cuándo | Detalle |
|---|---|---|
| `DB_PASSWORD` | siempre | valor de `database/.env`. **Sin ella todos los tests fallan.** |
| `JWT_SECRET` | siempre | ≥32 caracteres. Requerida para correr la app y para `mvnw.cmd test`. |
| `ADMIN_CORREO`, `ADMIN_PASSWORD` | opcional | crean el primer admin al arrancar con la tabla `usuarios` vacía. |

```cmd
cd backend
mvnw.cmd test              # pruebas
mvnw.cmd package           # empaquetar
mvnw.cmd spring-boot:run   # arranca en http://localhost:8081
```

## 5. Patrones del código (reutilizar, no duplicar)

- **Capas:** `controller/` delgado → `service/` con las reglas de negocio →
  `repository/` → `entity/`. Los controladores no contienen lógica.
- **DTOs:** `Solicitud*` para entrada, `Respuesta*` para salida. Nunca devolver
  entidades de BD ni contraseñas/token.
- **Errores:** lanzar `ExcepcionNegocio(mensaje, estadoHttp, campos?)` desde los
  servicios; `ManejadorErrores` (`@RestControllerAdvice`) la traduce a
  `RespuestaError {mensaje, timestamp, campos}` en español, sin stack traces.
  Validaciones de entrada con `@Valid` → 400 con detalle por campo.
- **Seguridad:** rutas declaradas en `ConfiguracionSeguridad`
  (`requestMatchers` con `permitAll()` / `hasRole(...)`). El token se envía en
  `Authorization: Bearer ...`; se valida en `FiltroJwt` con `ServicioJwt`.
  **La autorización se verifica en el backend, nunca solo ocultando pantallas.**
- **Sin borrado físico:** desactivar con banderas (`activo` / `activa` /
  `disponible`) y archivar pedidos con `archivado`; no hay endpoints DELETE y no
  deben agregarse sin autorización.
- **Migraciones:** todo cambio de esquema = archivo nuevo `V(n+1)__descripcion.sql`
  en `backend/src/main/resources/db/migraciones/`. **Nunca editar una migración ya aplicada.**
- **Tests:** MockMvc + contexto completo contra la BD real (PostgreSQL); los datos de prueba
  llevan sufijo único (`System.nanoTime()`); en tests, instanciar `ObjectMapper`
  directo (`new ObjectMapper()`) — Spring Boot 4 auto-configura Jackson 3, no hay
  bean Jackson 2.

## 6. Reglas no negociables (resumen)

- Todo en **español** (código, nombres, comentarios, mensajes, docs).
- Sin spec aprobada → no hay implementación; sin autorización → no se cambia el siguiente sprint.
- No cambiar arquitectura/tecnologías ni agregar dependencias sin autorización.
- No introducir datos de tarjetas bancarias; secretos solo en variables de entorno, nunca en Git.
- No borrar datos ni volúmenes de Docker.
- Nunca afirmar pruebas que no se ejecutaron (`mvnw.cmd test` + `mvnw.cmd package`).
- Reglas de negocio de pedidos (detalle en `docs/AGENTS.md` §9, spec 009 y `docs/endpoints-api.md`): anticipado del **mismo día** (`America/Mexico_City`) dentro de 08:00–20:00, anticipación mínima de **10 minutos**, margen de cierre 15 y sin alineación a grilla; inmutable al crearse en `PENDIENTE`. El pedido de mostrador nace `PAGADO` con `EFECTIVO` y sin anticipación. Estados **Pendiente → Pagado → En preparación → Listo → Entregado** más **Cancelado**; ADMIN no interviene en cobros, cancelaciones ni transiciones.

## 7. Dónde registrar el progreso

- **`docs/bitacora-desarrollo.md`** — una sección por sprint terminado (plantilla en `docs/sprints.md`).
- **`docs/sprints.md`** — plan general y alcance por sprint.
- Al terminar, sincronizar el estado en `AGENTS.md` (raíz).
