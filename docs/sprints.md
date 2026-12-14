# Plan: Backend cafeITSH — por sprints

> Plan original acordado con el equipo. Reproducido tal cual fue aprobado.
> **Estado (30/11/2026):** Sprints 0 a 6 completados y verificados; ampliaciones 009 y 010 implementadas y verificadas localmente. La 009 dejó a ADMIN solo administrar; la 010 agregó limpieza física controlada, eliminación ADMIN y el texto `Terminado` de cocina. Detalle en `docs/bitacora-desarrollo.md`. `specs/009-operacion-por-rol/spec.md` prevalece donde contradiga a specs anteriores; `specs/010-limpieza-y-crud-eliminacion/spec.md` prevalece en borrado físico controlado, eliminación ADMIN y texto `Terminado` de cocina.

> **Estado del repositorio (14/12/2026):** todo lo documentado aquí quedó commiteado y subido a `main` y a la rama `migracion-postgresql` (commits `28b7b75` y `8e0433d`); las marcas «(sin commit)» y «sin commit ni push» de las secciones siguientes describen el estado en el momento de cada una y quedan históricas.

**Regla de ritmo:** cada módulo = un sprint. Al terminar un sprint entrego reporte + documentación, y **espero tu autorización explícita** antes de tocar el siguiente. Sin autorización, no avanzo.

**Nota para el equipo:** los sprints 2 en adelante los ejecutarán los compañeros. Cada sección incluye el alcance mínimo, las dependencias y **las preguntas que deben resolverse con el patrocinador antes de redactar la spec** (regla del proyecto: no se inventan requisitos ni reglas de negocio).

---

## Sprint 0 — Base transversal (previo a los módulos) ✅ completado

- Integrar **Flyway** (dependencias + `application.yaml` + `V1__crear_tabla_usuarios.sql`).
- Estructura de paquetes (`config/ controller/ service/ repository/ entity/ dto/ security/ exception/`).
- Manejo centralizado de errores en español.
- Seguridad base: BCrypt + **JWT** (login `POST /api/auth/login`, filtro, autorización por rol).
- Spec de `autenticacion-usuarios/` aprobada antes de implementar.
- Criterio de cierre: `mvnw.cmd test` + `mvnw.cmd package` en verde.

## Sprint 1 — Menú ✅ completado

Spec → aprobación → CRUD categorías/productos + consulta pública → pruebas → reporte → **espero tu autorización**.

---

## Sprint 2 — Pedidos ✅ completado

Spec → aprobación → creación/consulta de pedidos con ventana de entrega dentro del horario de servicio (misma zona `America/Mexico_City`, mismo día, parámetros configurables de apertura/cierre, lead y margen; sin exigir alineación a grilla) → pruebas → reporte.

- **Alcance implementado (ver `specs/pedidos/spec.md` y bitácora):**
  - Migración `V3` con `pedidos` y `pedido_items` (sin `pagos`, diferido a Sprint 3).
  - `POST /api/pedidos` (CLIENTE): crea en `PENDIENTE`, valida horario/ventana, captura precio vigente y total.
  - `GET /api/pedidos` y `GET /api/pedidos/{id}`: visibilidad por rol (CLIENTE propios; CAJA/COCINA/ADMIN todos).
  - Sin endpoints de edición, DELETE ni transiciones de estado (Sprints 3-4).
- **Depende de:** Sprint 0 (usuarios y roles), Sprint 1 (productos/categorías).
- **Decisiones registradas:** horario/lead/margen configurables (inicial 08:00–20:00, 15/15 min), inmutabilidad al crear, sin límites de ítems/monto, intención `EFECTIVO_EN_CAJA`/`TRANSFERENCIA` opcional (catálogo ampliado en Sprint 3, detalle en `specs/caja/spec.md`), cancelación solo en `PENDIENTE` diferida a Sprint 3 (detalle en spec/bitácora).
- **Criterio de cierre:** `mvnw.cmd test` (71) + `mvnw.cmd package` en verde, bitácora actualizada.

## Sprint 3 — Caja ✅ completado

Spec → aprobación → pago, cancelación, corte básico → pruebas → reporte → **espero tu autorización**.

- **Alcance mínimo:**
  - Transición **Pagado** registrada por rol CAJA.
  - Cancelación de pedidos según las reglas que se definan en la spec.
  - Corte de caja básico (reporte del día).
  - Migración para la tabla `pagos` si la spec la requiere.
- **Depende de:** Sprint 2 (tabla `pedidos` y estados).
- **Decisiones registradas (ver `specs/caja/spec.md` y bitácora):**
  - Métodos de pago: intención `EFECTIVO_EN_CAJA` o `TRANSFERENCIA`; nunca datos de tarjeta. El cobro real se registra en la tabla `pagos`.
  - Corte: diario por fecha de pago en `America/Mexico_City`; solo pedidos pagados del día, desglose por método y contador informativo de cancelados que no suma al ingreso neto; sin rangos.
  - Cancelación: CLIENTE dueño solo en `PENDIENTE`; CAJA/ADMIN en `PENDIENTE` o `PAGADO`, con auditoría.
  - Reembolso manual: se registra como ajuste en la auditoría de cancelación, sin datos de tarjeta.
- **Criterio de cierre:** igual que Sprint 2.

## Sprint 4 — Cocina ✅ completado

Plan original: Spec → aprobación → transiciones En preparación → Listo → pruebas → reporte.

**Cierre (25/11/2026):** spec aprobada en `specs/cocina/spec.md`; implementados
`GET /api/cocina/pedidos` y las transiciones a `EN_PREPARACION`, `LISTO` y
`ENTREGADO`. Reglas aprobadas: solo desde `PAGADO`, sin saltos, COCINA/ADMIN en
preparación y listo, y COCINA/CAJA/ADMIN en entrega. Verificado con 99 pruebas en
verde y `mvnw.cmd package` BUILD SUCCESS contra MySQL real (Docker, puerto 3307).

- **Alcance implementado:**
  - `GET /api/cocina/pedidos`: pedidos `PAGADO` ordenados por hora de entrega.
  - `POST /api/pedidos/{id}/en-preparacion` y `/listo` (COCINA/ADMIN).
  - `POST /api/pedidos/{id}/entregado` (COCINA/CAJA/ADMIN).
  - Sin migración nueva, sin notificaciones y sin cambios en cancelación de caja.
- **Ajustes de cierre:** bloqueo pesimista en pago/cancelación/transiciones,
  corte que no suma pagos de pedidos cancelados, errores 401/403 con la misma
  forma `{mensaje, timestamp}` y cobertura de ADMIN en la vista de cocina.
- **Depende de:** Sprint 2 (pedidos) y Sprint 3 (estado Pagado como puerta de entrada a cocina).
- **Decisiones cerradas:**
  - No: un pedido no pagado no puede entrar a preparación; solo se acepta `PAGADO`.
  - No: no se permiten saltos de estado.
  - `ENTREGADO` lo registra COCINA, CAJA o ADMIN desde `LISTO`, al entregar el pedido.
  - Solo consulta: sin notificaciones automáticas al cliente en este sprint.
- **Criterio de cierre:** `mvnw.cmd test` (99 pruebas) y `mvnw.cmd package` en verde, bitácora actualizada.

## Sprint 5 — Cierre ✅ verificado con MySQL

Suite verde completa + `docs/endpoints-api.md` (documentación de endpoints para el frontend) → recién ahí pasamos a ver el frontend.

- **Alcance mínimo:** suite completa en verde, `docs/endpoints-api.md` con todos los endpoints y sus contratos, revisión de seguridad (CORS restringido para producción), documentación sincronizada.
- **Depende de:** Sprints 2, 3 y 4.
- **Preguntas abiertas:** si se añaden funcionalidades transversales (estadísticas, reportes) decidir si entran aquí o en un sprint extra.
- **Regla de arranque:** no se implementa sin spec aprobada y autorización explícita; el frontend se abordará después con su propia spec.
- **Implementado (27/11/2026, spec en `specs/cierre/spec.md`):** `docs/endpoints-api.md` con los 27 endpoints; CORS configurable con `cafeitsh.cors.origenes-permitidos` (por defecto solo `localhost`, el frontend aún no tiene dominio); `ConfiguracionCorsTests`.
- **Verificado (28/11/2026):** `mvnw.cmd test` → 102 pruebas en verde; `mvnw.cmd package` → `BUILD SUCCESS`.

## Sprint 6 — Frontend móvil ✅ implementado y verificado (sin commit)

- **Objetivo:** crear la app Flutter con las diez pantallas de la guía compartida, consumiendo la API real del backend.
- **Spec asociada:** `specs/frontend/spec.md` (aprobada el 27/11/2026).
- **Decisiones aprobadas:** JWT propio (sin Keycloak), pago en caja (sin tarjeta) y funciones no soportadas deshabilitadas en la interfaz.
- **Restricciones:** sin dependencias nuevas, sin cambios en backend, base de datos ni migraciones; token solo en memoria.
- **Verificación ejecutada (27/11/2026):** `flutter pub get`, `dart format .`, `flutter analyze` (`No issues found!`), `flutter test` (10 pruebas en verde) y `flutter run -d chrome --web-port 5173` (arranque correcto).
- **Verificación completada (28/11/2026):** `dart format .` (42 archivos), `flutter analyze` (`No issues found!`) y `flutter test` (13 pruebas en verde). Login verificado contra el backend para ADMIN, CAJA, COCINA y CLIENTE.
- **Rediseño visual (28/11/2026):** spec aprobada en `specs/007-ui-redesign/spec.md` y sistema visual en `docs/DESIGN.md`. Se aplicó la paleta `#0B1F44`, `#FF7A1A`, `#FFFFFF`, `#F6F8FC`, `#7A859A` y `#FDF0E5` en las diez pantallas del cliente; se añadieron navegación inferior móvil, navegación lateral desde 900 px y paneles diferenciados para ADMIN, CAJA y COCINA. Pago simulado solo visual; se conservan `EFECTIVO_EN_CAJA` y la anticipación de 15 minutos.
- **Verificación del rediseño (28/11/2026):** `dart format .` (49 archivos, sin cambios pendientes), `flutter analyze` (`No issues found!`), `flutter test` (17 pruebas en verde) y `flutter build web` (`√ Built build/web`). `flutter run -d chrome --web-port 5173` respondió HTTP 200 en `http://localhost:5173`.
- **Panels de roles en modo lectura (28/11/2026):** ampliación aprobada de `specs/007-ui-redesign/spec.md` y `docs/DESIGN.md`. ADMIN consulta categorías, productos y usuarios reales; CAJA consulta corte y entregas; COCINA consulta pedidos `PAGADO` con indicador visual de retraso. `Menú del día`, alta/edición, pago, cancelación, buscador y transiciones permanecen deshabilitados. Se corrigió el logout real (`Sesion.cerrar()`) y se ocultó “Repetir pedido” para roles operativos. Sin cambios en backend, DB, migraciones ni reglas de negocio.
- **Verificación de los paneles lectura (28/11/2026):** `dart format .` (61 archivos, 4 cambiados en la pasada final), `flutter analyze` (`No issues found!`), `flutter test` (23 pruebas en verde), `flutter build web` (`√ Built build/web`) y HTTP 200 en `http://localhost:5173` tras reiniciar el servidor Flutter web.
- **Pendiente del rediseño:** revisión visual humana contra la imagen proporcionada, que no pudo ser leída por el modelo; verificación end-to-end manual de los paneles contra el backend con MySQL arriba; sin commit ni push.

## Funcionalidad operativa por rol (28/11/2026) ✅ implementada y verificada (sin commit)

- **Objetivo:** sustituir los paneles de solo lectura y los textos “No disponible” por operaciones reales de ADMIN, CAJA, COCINA y CLIENTE.
- **Spec asociada:** `specs/008-funcionalidad-por-rol/spec.md` (aprobada el 28/11/2026); actualiza `specs/007-ui-redesign/spec.md` y `docs/DESIGN.md`.
- **Rama de trabajo:** `sprint-6-frontend`; sin commit ni push.
- **Archivos creados:** `frontend/lib/core/red/operaciones.dart`, `frontend/lib/ui/widgets/formularios_operativos.dart`.
- **Archivos modificados:** repositorios de administración, caja, cocina y pedidos; pantallas de administración, caja, cocina, entregas, mis pedidos, inicio, bienvenida, carrito, detalle de producto, estado de pedido, pago y recogida, pedido listo, perfil, avisos, experiencia por rol y navegación principal; `main.dart`; pruebas de UI; `docs/endpoints-api.md`, `docs/DESIGN.md`, `specs/007-ui-redesign/spec.md` y esta bitácora.
- **Cambios:** ADMIN crea, edita y desactiva categorías, productos y usuarios; CAJA registra pagos y cancelaciones, consulta el corte y marca entregas; COCINA ejecuta `PAGADO → EN_PREPARACION → LISTO → ENTREGADO` sin saltos; CLIENTE cancela su pedido `PENDIENTE` y conserva repetir pedido entregado. Se retiraron menú del día, búsqueda, QR, avisos de la navegación, tarjeta guardada, transferencia del cliente, acceso institucional, promociones, IVA y filas deshabilitadas.
- **Endpoints consumidos:** `GET`/`POST`/`PUT` de `/api/categorias`, `/api/productos` y `/api/usuarios`; `GET /api/pedidos`; `POST /api/pedidos/{id}/pago`; `POST /api/pedidos/{id}/cancelar`; `GET /api/caja/corte`; `POST /api/pedidos/{id}/entregado`; `GET /api/cocina/pedidos`; `POST /api/pedidos/{id}/en-preparacion`; `POST /api/pedidos/{id}/listo`.
- **Migraciones y backend:** ningún cambio; contratos, roles, estados, transiciones y JWT intactos.
- **Verificación ejecutada (28/11/2026):** `dart format .` (63 archivos, 11 cambiados), `flutter analyze` (`No issues found!`), `flutter test` (29 pruebas en verde), `flutter build web` (`√ Built build/web`) y HTTP 200 en `http://localhost:5173`.
- **Pendientes:** revisión visual humana contra la imagen original; verificación end-to-end manual con MySQL y los cuatro usuarios; commit y push no autorizados.

---

## Ampliación 009 — Operación completa por rol (28–29/11/2026) ✅ implementada y verificada (sin commit)

- **Objetivo:** completar la operación real por rol, eliminar acciones ajenas al rol, reintroducir los avisos locales y dejar los datos existentes sin incoherencia mediante borrado lógico.
- **Spec asociada:** `specs/009-operacion-por-rol/spec.md`, aprobada el 28/11/2026; prevalece sobre 007/008 y specs anteriores donde contradiga.
- **Decisión del usuario (29/11/2026):** **ADMIN solo administra** catálogos, cuentas CAJA/COCINA, menú del día, resumen y pedidos archivados. ADMIN no cobra, no cancela y no ejecuta transiciones ni entregas.
- **Rama de trabajo:** `sprint-6-frontend`; sin commit ni push.
- **Migración nueva:** `backend/src/main/resources/db/migraciones/V5__ampliar_operacion_por_rol.sql`. Agrega `pedidos.tipo`, `pedidos.cliente_nombre_mostrador` y `pedidos.archivado`; `productos.activo` y `productos.especial`; crea `menu_del_dia` y `menu_del_dia_producto`; marca pedidos archivados y desactiva productos/categorías existentes. Sin `DELETE`, `DROP` ni `TRUNCATE`. **No se registró copia de seguridad previa**: debe hacerse antes de aplicarla en un entorno real; en local Flyway la aplicó durante las pruebas.
- **Reglas y contratos nuevos:** anticipación mínima de **10 minutos** (horario 08:00–20:00 y margen de cierre 15 sin cambios); pago simulado del cliente (`Pago SIMULADO`, `PENDIENTE → PAGADO`, visible en cocina y en el desglose `SIMULADO` del corte); pedido de mostrador de CAJA ya `PAGADO` con `EFECTIVO`, hora inmediata y sin anticipación; búsqueda `GET /api/menu/productos?categoria=&nombre=` y `GET /api/productos?nombre=`; menú del día `POST /api/menu/dia`, `/publicar`, `/productos`, `PUT /productos/{productoId}`, `GET /api/menu/dia?fecha=`, `GET /api/menu/dia/{id}/productos`; administración `GET /api/administracion/resumen` y `GET /api/administracion/pedidos?archivado=true|false`.
- **Verificación backend (agente):** `mvnw.cmd test` → **154 pruebas en verde**; `mvnw.cmd package` → **BUILD SUCCESS** contra MySQL real. **37 endpoints** documentados en `docs/endpoints-api.md`.
- **Verificación frontend (agente):** `dart format .`, `flutter analyze` (sin issues), `flutter test` (**41 pruebas**), `flutter build web` (OK) y HTTP 200 en `:5173`. Diez pantallas del cliente y operaciones por rol según la spec 009.
- **Sin cambios ajenos:** sin dependencias nuevas, sin secretos, sin commit ni push.
- **Verificación E2E (autorizada por el usuario):** backend en `:8081` con MySQL local, cuatro usuarios de prueba y 56 chequeos sin fallos; sin borrado de datos ni volúmenes.
- **Pendientes:** revisión visual humana, copia de seguridad documentada antes de aplicar V5 en entorno real y commit/push autorizados.

---

## Ampliación 010 — Limpieza y CRUD de eliminación (29–30/11/2026) ✅ implementada y verificada (sin commit)

- **Objetivo:** aplicar la spec `specs/010-limpieza-y-crud-eliminacion/spec.md`: borrado físico controlado de datos de prueba, eliminación ADMIN de catálogos y usuarios, y texto `Terminado` en cocina sin crear un estado nuevo.
- **Decisión del usuario (29/11/2026):** autorizó el borrado físico real conservando `admin@cafeitsh.mx`, `caja@cafeitsh.mx`, `cocina@cafeitsh.mx` y `cliente@cafeitsh.mx`. Sin cambios de arquitectura, dependencias, estados, migraciones ni autenticación.
- **Respaldo y limpieza:** copia previa en `C:\Users\frida\AppData\Local\Temp\opencode\cafeitsh_db_antes_limpieza_20261129.sql` (rehecha con `--no-tablespaces`); limpieza en transacción y verificación final `LIMPIEZA_FINAL=OK`: 4 usuarios protegidos y 0 en el resto de tablas. Sin `DROP`, `TRUNCATE` ni borrado de volúmenes Docker.
- **Backend:** `DELETE /api/categorias/{id}`, `DELETE /api/productos/{id}` y `DELETE /api/usuarios/{id}` con 204, 403/404/409 según rol, dependencias, cuenta protegida o autoborrado. Sin nuevas migraciones. El contrato quedó en **40 endpoints**.
- **Frontend:** botones `Eliminar` con confirmación en administración, ocultos para las cuatro cuentas protegidas; texto `Terminado` para `EN_PREPARACION → LISTO`. Sin pantallas ni estados nuevos.
- **Verificación backend (agente):** `mvnw.cmd test` → **170 pruebas en verde**; `mvnw.cmd package` → **BUILD SUCCESS** contra MySQL real.
- **Verificación frontend (agente):** `dart format .`, `flutter analyze` (sin issues), `flutter test` (**44 pruebas**), `flutter build web` (OK) y HTTP 200 en `:5173`.
- **Verificación E2E (autorizada por el usuario):** backend real en `:8081` con **20 chequeos sin fallos**: permisos por rol, dependencias, cuentas protegidas, autoborrado, inexistentes, mostrador y `Terminado → LISTO → Marcar entregado`.
- **Sin cambios ajenos:** sin dependencias nuevas, sin secretos, sin commit ni push.
- **Pendientes:** revisión visual humana y commit/push autorizados.

---

## Documentación por sprint

Al cerrar cada sprint, se crea o actualiza en `docs/`:

**`docs/bitacora-desarrollo.md`** — una bitácora con una sección por sprint:

```markdown
## Sprint N — <módulo> (fecha)

- **Objetivo:**
- **Spec asociada:** specs/<modulo>/
- **Archivos creados:** ...
- **Archivos modificados:** ...
- **Endpoints agregados:** (método + ruta)
- **Pruebas ejecutadas:** comando y resultado
- **Decisiones tomadas:**
- **Pendientes / notas para el siguiente sprint:**
```

Así cualquier sesión futura (o el equipo) ve de un vistazo qué se hizo, en qué orden y con qué resultado. Además, el reporte final de cada sprint entregado en el chat refleja el mismo contenido que queda escrito en la bitácora — nunca se afirman pruebas que no se ejecutaron.


## Ampliaci?n 012 ? Asistente IA ADMIN (04/12/2026) ? implementada y verificada (sin commit)

- **Objetivo:** agregar un asistente IA de solo lectura para ADMIN, con contexto agregado calculado por backend y chat v?a OpenRouter.
- **Spec asociada:** `specs/012-agente-ia-admin/spec.md`.
- **Rama de trabajo:** `main` (cambios locales sin commit ni push).
- **Backend:** `GET /api/administracion/ia/resumen` y `POST /api/administracion/ia/chat` (solo ADMIN). Agregados en `ServicioAnaliticaIa`/`ConsultaAnaliticaIaRepository`; cliente OpenRouter con modelo por defecto `nvidia/nemotron-3.5-lightning:free`, `max_tokens` configurable, manejo de `finish_reason=length`/contenido vac?o y reintento controlado. Sin migraciones nuevas.
- **Frontend:** `AsistenteIaAdmin` en Inicio y pesta?a `Asistente IA` en Administraci?n; repositorio/modelos IA; mensajes y codificaci?n UTF-8 corregidos.
- **Verificaci?n (agente):** backend `mvnw.cmd -q test` con `DB_PASSWORD` y `JWT_SECRET` ? **174 pruebas, 0 fallos, 0 errores**. Frontend `dart format lib test`, `flutter analyze` (sin issues), `flutter test` (**47 pruebas en verde**).
- **Pendientes:** reiniciar backend para cargar el cliente OpenRouter nuevo; prueba manual con `OPENROUTER_API_KEY` real.

---

## Sprint 7 — Rediseño e implementación de interfaces responsivas (06/12/2026) ✅ completado

- **Objetivo:** mejorar la experiencia visual y de usuario mediante interfaces modernas, responsivas y coherentes con la identidad gráfica existente, respetando las funcionalidades previamente definidas, e incorporando la administración de imágenes de los elementos del menú.
- **Spec asociada:** `specs/013-rediseño-interfaces-responsivas/spec.md` (aprobada el 06/12/2026). **Historias de usuario, tareas con su estado, dependencias, entregables y criterios de aceptación viven en esa spec.**
- **Base visual:** solo la paleta/identidad actuales de `docs/DESIGN.md`. Los PDFs de pantallas y los borradores previos de interfaces quedan **descartados** como referencia (decisión del usuario del 06/12/2026).
- **Mecanismo de imágenes:** **carga de archivo (upload)** — decisión del usuario del 06/12/2026; sustituye al enfoque por URL anotado en el Sprint 1. Implica migración `V6` nueva (columna `productos.imagen`), `POST /api/productos/{id}/imagen` (ADMIN, multipart) y `GET /api/imagenes/productos/{id}` (público).
- **Depende de:** Sprints 0–6 y ampliaciones 009–012. Siguen vigentes `specs/009-operacion-por-rol/spec.md`, `specs/010-limpieza-y-crud-eliminacion/spec.md` y `specs/011-disposicion-interfaz-por-rol/spec.md` (disposición por rol: cliente móvil, internos escritorio, bienvenida responsiva).
- **Fuera de alcance:** cambios en reglas de negocio, estados/transiciones, roles, JWT o endpoints existentes (salvo el campo `imagen` documentado en la spec); dependencias nuevas (`file_picker` pendiente para móvil); uso de los PDFs como referencia; commits o pushes.
- **Estado:** **completado y verificado el 06/12/2026**. Las seis historias (HU-01…HU-06) quedaron *Verificadas* en `specs/013-rediseño-interfaces-responsivas/spec.md` tras ejecutar y validar sus pruebas: backend 195 pruebas + `mvnw.cmd package` BUILD SUCCESS; frontend `dart format .`, `flutter analyze` sin issues, 66 pruebas, `flutter build web` OK, HTTP 200 en `:5173` y E2E manual de imágenes con 13 chequeos (subida, servido público, 404, 400 tipo, 401 sin token, 403 CLIENTE, reemplazo y menú). Sin commit ni push (pendiente de autorización); revisión visual humana recomendada.
- **Criterio de cierre:** `mvnw.cmd test` y `mvnw.cmd package` en verde; `dart format .`, `flutter analyze`, `flutter test`, `flutter build web` y HTTP 200 en `:5173`; verificación manual de carga de imagen y responsividad; `docs/endpoints-api.md` actualizado; sección de cierre en `docs/bitacora-desarrollo.md` y estado sincronizado en `AGENTS.md`.

---

## Sprint 8 — Corrección y mejora integral de las interfaces (06/12/2026) 🔄 en curso

- **Objetivo:** revisión integral de todas las interfaces: corregir diseño visual (proporciones, espaciados, jerarquía, consistencia), verificar y corregir el funcionamiento real de botones, formularios, enlaces, búsqueda y mensajes contra el backend, y garantizar responsividad y comportamiento como PWA en escritorio y móvil, evaluando cada pantalla en las tres condiciones: diseño, funcionalidad y responsividad.
- **Spec asociada:** `specs/014-correccion-mejora-integral-interfaces/spec.md` (aprobada el 06/12/2026). **Historias de usuario, tareas con su estado, dependencias, entregables y criterios de aceptación viven en esa spec.**
- **Origen:** sección "9. Corrección y mejora integral de las interfaces" del requerimiento del usuario.
- **Decisiones aprobadas (06/12/2026):** organización **Sprint 8 + spec 014** (el Sprint 7/spec 013 queda intacto); **conservar la paleta actual** de `docs/DESIGN.md` (confirmada por el usuario como la gama de los PDFs); corrección real de fallas sin ocultarlas ni usar datos ficticios; backend solo para bugs reales informados previamente; sin dependencias nuevas; PWA sin modo offline (fuera de alcance); sin commits ni pushes.
- **Alcance:** `frontend/lib/**`, `frontend/test/**`, `frontend/web/` (`manifest.json`, `index.html`), `backend/` solo si aparece un bug real, y documentación (incluida la matriz `docs/auditoria-interfaz-sprint8.md`).
- **Fuera de alcance:** funcionalidades nuevas (la de imágenes ya está en el Sprint 7), cambios de paleta, reglas de negocio, estados/transiciones, roles, JWT o contratos, migraciones, dependencias, modo offline y commits.
- **Depende de:** Sprints 0–7 y ampliaciones 009–013. Siguen vigentes `specs/009-operacion-por-rol/spec.md`, `specs/010-limpieza-y-crud-eliminacion/spec.md` y `specs/011-disposicion-interfaz-por-rol/spec.md`.
- **Estado:** **implementado y verificado el 06/12/2026** (HU-01 y HU-03 *Verificadas*; HU-02/HU-04 en curso con la E2E manual en navegador pendiente). Frontend: `dart format .`, `flutter analyze` sin issues, **74 pruebas en verde**, `flutter build web` OK y HTTP 200 en `:5173`; backend: **195 pruebas en verde** y `mvnw.cmd package` BUILD SUCCESS. Auditoría y resultados en `docs/auditoria-interfaz-sprint8.md`. Sin commit ni push.

---

## Sprint 9 — Rediseño visual integral del módulo Caja (07/12/2026) ✅ completado y verificado (sin commit)

- **Objetivo:** mejorar visualmente el módulo Caja (rol CAJA) con una disposición de escritorio real: catálogo y pedido actual en dos paneles, barra fija en anchos menores, tarjetas de producto, Cobrar y Corte jerarquizadas, y microdetalles consistentes.
- **Spec asociada:** `specs/016-rediseno-visual-caja/spec.md` (aprobada por el usuario el 07/12/2026 con el plan presentado en el chat). **Historias de usuario, tareas y criterios viven en esa spec.**
- **Base:** identidad azul de Caja de la spec 015 y paleta de `docs/DESIGN.md`; disposición de escritorio de la spec 011.
- **Alcance:** solo presentación del frontend (`pantalla_caja.dart`, `control_cantidad.dart`, tokens de `tema.dart`, pruebas y documentación). Sin cambios de lógica, cálculos, repositorios, backend, contratos ni migraciones.
- **Fuera de alcance:** nuevas funcionalidades, dependencias, datos de MySQL, commits o pushes.
- **Depende de:** Sprints 0–8 y ampliaciones 009–015.
- **Estado:** **completado y verificado el 07/12/2026** con autorización del usuario para el cierre. Frontend: `dart format .` sin cambios pendientes, `flutter analyze` sin issues, **97 pruebas en verde** (87 previas + 10 nuevas) y `flutter build web` OK. Sin commit ni push.
- **Pendiente:** revisión visual humana y commit/push autorizados.

---

## Sprint 10 — Mejora integral del panel Caja (07/12/2026) ✅ completado y verificado (sin commit)

- **Objetivo:** corregir la inconsistencia del total frente al pedido enviado, mostrar siempre el pedido real, mejorar la búsqueda y los reintentos, agregar búsqueda/orden y detalle a Cobrar, consultar el Corte por fecha y mostrar la imagen del producto en el catálogo.
- **Spec asociada:** `specs/017-mejora-panel-caja/spec.md` (aprobada por el usuario el 07/12/2026 con la respuesta «hazlo» al plan recomendado). **Historias, tareas y criterios viven en esa spec.**
- **Alcance autorizado:** Fase A (A1–A4), B1, B2, B3 y C1 del plan presentado en el chat.
- **Fuera de alcance:** B4 (atajos), B5 (clientes frecuentes), C2–C5; backend, contratos, migraciones, datos de MySQL, dependencias, commits o pushes.
- **Depende de:** Sprints 0–9 y ampliaciones 009–016.
- **Estado:** **completado y verificado el 07/12/2026** (cierre autorizado por el usuario). `caja_sprint10_test.dart` → 11 pruebas en verde; suite completa del frontend 122 pruebas en verde, `flutter analyze` sin issues y `flutter build web` OK. Sin commit previo; se sube junto con los cambios acumulados.
- **Pendiente:** revisión visual humana.

---

## Sprint 11 — App del cliente y web para los roles internos (07/12/2026) ✅ completado y verificado (sin commit)

- **Objetivo:** con un solo proyecto Flutter, generar la app del CLIENTE (APK Android con orientación vertical fija y PWA instalable) y la web interna para ADMIN, CAJA y COCINA, con acceso estricto por plataforma.
- **Spec asociada:** `specs/018-app-cliente-web-internos/spec.md` (aprobada el 07/12/2026 con «implementa los cambios»).
- **Alcance:** frontend Flutter, configuración de compilación Android y documentación. Sin cambios de backend, contratos, roles ni reglas de negocio.
- **Fuera de alcance:** firma de producción, iconos, publicación en Play Store, despliegue real de los builds web y persistencia de la sesión.
- **Depende de:** Sprints 0–10 y ampliaciones 009–017.
- **Estado:** **completado y verificado el 07/12/2026**. Frontend: `dart format .`, `flutter analyze` sin issues, **122 pruebas en verde**, `flutter build web` con `MODO_APP=panel` y `MODO_APP=cliente`, y `flutter build apk --debug` OK (`app-debug.apk`). Sin commit ni push.
- **Pendiente:** probar el APK en emulador/dispositivo contra el backend, aceptar licencias Android, firma de producción, iconos y publicación; despliegue real de los dos builds web; revisión visual humana.
