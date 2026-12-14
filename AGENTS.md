# AGENTS.md

Sistema de pedidos anticipados para la cafetería del ITSH. Proyecto académico en equipo, guiado por especificaciones (Spec-Driven Development).

## Fuentes de verdad (en este orden)

1. `.specify/memory/contitution.md` — constitución del proyecto (el nombre real del archivo tiene el typo `contitution`).
2. `docs/AGENTS.md` — reglas detalladas: proceso, seguridad, roles, flujos de pedido.
3. `specs/` — especificación del módulo a implementar. **Si no existe spec, no implementar.** `specs/009-operacion-por-rol/spec.md` prevalece donde contradiga a 007/008 y a specs anteriores (decisión de ADMIN del 29/11/2026); `specs/010-limpieza-y-crud-eliminacion/spec.md` prevalece en borrado físico controlado, eliminación ADMIN y texto `Terminado` de cocina.
4. Código existente.

Si un documento contradice al código, informar la diferencia y esperar decisión.

## Reglas que cambian cómo trabajas

- **Idioma obligatorio:** todo código, nombres de variables/clases/métodos, comentarios, mensajes de usuario y documentación en español (nombres técnicos de tecnologías se conservan en inglés).
- Presentar plan y esperar aprobación antes de implementar. No inventar requisitos ni reglas de negocio.
- Sin autorización: cambiar arquitectura o tecnologías, añadir dependencias, alterar estados/transiciones de pedidos, borrar datos o volúmenes de Docker, cambiar la estrategia de migraciones o el mecanismo de autenticación existentes. La spec 010 autoriza excepcionalmente el borrado físico de datos de prueba y la eliminación ADMIN, respetando las cuentas protegidas.
- Nunca citar ni commitar el contenido de `database/.env`.

## Estado real del repositorio

- `backend/`: Spring Boot **4.1.2** + Java 17. Estructura de paquetes implementada
  (`config/ controller/ service/ repository/ entity/ dto/ security/ exception/`).
  Módulos completos: autenticación/usuarios (Sprint 0), menú de categorías/productos
  (Sprint 1), pedidos de creación/consulta (Sprint 2), caja pago/cancelación/corte
  (Sprint 3), cocina vista/transiciones hasta `ENTREGADO` (Sprint 4) y cierre/CORS
  (Sprint 5). Ampliación 009 (28–29/11/2026): migración
  `V5__ampliar_operacion_por_rol.sql`, búsqueda por nombre, menú del día, pago
  simulado, pedido de mostrador, resumen/archivo para ADMIN y roles corregidos.
  Ampliación 010 (29–30/11/2026): limpieza física controlada, eliminación ADMIN
  con cuentas protegidas y texto `Terminado` en cocina. Sprint 7 (06/12/2026,
  spec 013): migración `V6__agregar_imagen_productos.sql`, subida de imagen de
  producto `POST /api/productos/{id}/imagen` (ADMIN, multipart, tipos
  jpeg/png/webp/gif, ≤ 2 MB, nombre UUID, reemplazo) y servido público
  `GET /api/imagenes/productos/{id}`, con el campo `imagen` en
  `RespuestaProducto`. Verificado por el agente con `mvnw.cmd test`
  (215 pruebas en verde) y `mvnw.cmd package` (BUILD SUCCESS) contra
  PostgreSQL real; **44 endpoints** documentados en `docs/endpoints-api.md`.
  Las suites de integración usan rollback transaccional y no dejan residuo
  en la base. Migración de motor (10/12/2026, spec 020, rama
  `migracion-postgresql`): MySQL 8 → PostgreSQL 17 en el puerto **5432**;
  dependencias `org.postgresql:postgresql` y `flyway-database-postgresql`,
  migraciones V1–V6 reescritas para PostgreSQL (base nueva) y datos
  migrados con conteos y sumas verificados contra el origen; el servicio
  MySQL quedó comentado en `database/docker-compose.yml` y su volumen
  `mysql_data` se conserva como respaldo (sin borrar sin autorización).
- `frontend/`: proyecto Flutter en `sprint-6-frontend` con las **diez pantallas**
  del flujo del cliente, conectadas a autenticación, menú y pedidos, más
  operaciones reales por rol según las specs 009/010: ADMIN administra catálogos,
  usuarios CAJA/COCINA, menú del día, resumen, archivados y eliminación (excepto
  cuatro cuentas protegidas); CAJA paga, cancela, registra mostrador y marca
  entregas; COCINA ejecuta transiciones con el botón `Terminado`; CLIENTE usa
  pago simulado y cancela su pedido `PENDIENTE`. Sprint 7 (spec 013): interfaces
  responsivas por ancho dentro de la disposición de la spec 011 (sin desbordes en
  360–430 / 600–900 / ≥1200 px), visualización de imágenes de producto con
  fallback al ícono actual y carga desde administración (elegir, vista previa,
  validación de tipo/tamaño y multipart por plataforma, web con `dart:html`).
  Sprint 8 (spec 014): corrección integral de las 18 pantallas con auditoría en
  `docs/auditoria-interfaz-sprint8.md` (funcionamiento real de botones,
  búsquedas con debounce sin perder el foco, reintentos en errores, mensajes
  reales del backend, cierre del diálogo de cobro, regreso a la bienvenida al
  expirar la sesión, navegación sin bucles, repetir solo pedidos entregados,
  diseño centralizado en `TemaCafeteria` y PWA con metadata corregida).
  Verificado por el agente con `dart format .`, `flutter analyze` (sin issues),
  `flutter test` (97 pruebas), `flutter build web` (OK), HTTP 200 en `:5173`,
  E2E 009 (56 chequeos), E2E 010 (20 chequeos) y E2E de imágenes 013
  (13 chequeos) sin fallos. Rediseño del módulo Caja (07/12/2026, spec 015):
  encabezado azul propio, captura en tarjetas compactas sin etiquetas naranjas
  y limpieza autorizada del residuo de datos de prueba en MySQL (4 cuentas
  protegidas y menú comercial sembrado). Sprint 9 (07/12/2026, spec 016):
  rediseño visual de Caja con dos paneles en escritorio (catálogo + pedido
  actual), barra fija en anchos menores, cuadrícula de productos, Cobrar
  agrupado y Corte con resumen; verificado con `flutter analyze` sin issues,
  97 pruebas y `flutter build web` OK. Sprint 10 (07/12/2026, spec 017): panel
  Caja con total real, búsqueda/orden y detalle en Cobrar, corte por fecha,
  imagen en catálogo y banda azul de pestañas compartida; verificado con 11
  pruebas propias y la suite del frontend en verde. Sprint 11 (07/12/2026, spec 018): un solo
  proyecto con `MODO_APP` genera la app del cliente (APK Android con orientación
  vertical fija y PWA) y el panel web interno (ADMIN/CAJA/COCINA), con rechazo
  tras el login del rol que no corresponde a la plataforma y URL de API por
  plataforma; verificado con `flutter analyze` sin issues, 122 pruebas, ambos
  builds web y los APK debug y release OK (el release, para compartir por sideload). Pestañas tipo pastilla unificadas en los apartados internos (14/12/2026, spec 022): widget compartido `PestanasPastilla` en Administrar y Caja, banner full-bleed con esquinas redondeadas en Inicio/Menú del día/Entregas/Tablero y parámetro `redondearInferior`; verificado con `flutter analyze` sin issues, 127 pruebas y `flutter build web` OK (panel y cliente). Commiteado y subido el 14/12/2026 a `main` y a la rama `migracion-postgresql` (commits `28b7b75` y `8e0433d`; árbol de trabajo limpio). Corrección de la caché del frontend en Docker (14/12/2026, corrección de la spec 021): `frontend/nginx.conf` sirve todo con `Cache-Control: no-cache` (antes marcaba los `.js` con `expires 7d`, y como Flutter web no hashea el nombre de `main.dart.js` el navegador y el service worker de Flutter seguían mostrando la interfaz anterior); para ver cualquier cambio de interfaz en los contenedores: `docker compose build <servicios>` + `docker compose up -d <servicios>` desde `database/` y un F5 normal (una sola vez hay que limpiar la caché del navegador: F12 → Application → Storage → Clear site data).
- `specs/`: `autenticacion-usuarios/` (Sprint 0), `menu/` (Sprint 1), `pedidos/` (Sprint 2), `caja/` (Sprint 3), `cocina/` (Sprint 4), `cierre/` (Sprint 5), `frontend/` (Sprint 6), `007-ui-redesign/`, `008-funcionalidad-por-rol/`, `009-operacion-por-rol/`, `010-limpieza-y-crud-eliminacion/`, `011-disposicion-interfaz-por-rol/`, `012-agente-ia-admin/`, `013-rediseño-interfaces-responsivas/` (Sprint 7) y `014-correccion-mejora-integral-interfaces/` (Sprint 8), más `015-rediseno-modulo-caja/`, `016-rediseno-visual-caja/`, `017-mejora-panel-caja/` y `018-app-cliente-web-internos/`, más `019-restriccion-temas-asistente-ia/`, `020-migracion-postgresql/`, `021-dockerizacion/` y `022-pestanas-pastilla-unificadas/`. `docs/`: `AGENTS.md`, `bitacora-desarrollo.md`, `sprints.md` (plan por sprints), `guia-colaborador.md` (estado del sistema y patrones del código), `auditoria-interfaz-sprint8.md` (matriz de la revisión integral), `DESIGN.md`, `endpoints-api.md`, PDFs de pantallas.
- Sin CI ni codegen. Backend sin linter/formatter propios; frontend usa
  `analysis_options.yaml` (`flutter analyze`) y `dart format .`.
- Avance y decisiones registrados en `docs/bitacora-desarrollo.md` (revisar antes de continuar).

## Backend — comandos

Ejecutar desde `backend/` en Windows con el wrapper:

```cmd
mvnw.cmd test        # pruebas
mvnw.cmd package     # empaquetar
mvnw.cmd spring-boot:run   # arranca en :8081
mvnw.cmd test -Dtest=BackendApplicationTests   # una sola prueba
```

### Requisitos previos (los tests los exigen)

1. PostgreSQL arriba: `docker compose up -d` desde `database/` (contenedor `cafeitsh-postgres`, puerto de host **5432**).
2. Variables de entorno en la shell antes de cualquier comando Maven:
   - `DB_PASSWORD` — valor en `database/.env`. **Sin ella todos los tests fallan.**
   - `JWT_SECRET` — secreto de firma JWT, mínimo 32 caracteres.
     **Requerida tanto para correr la app como para `mvnw.cmd test`**: los tests
     cargan el contexto completo y sin ella fallan con
     "Could not resolve placeholder 'JWT_SECRET'".
   - Opcionales: `ADMIN_CORREO` y `ADMIN_PASSWORD` para crear el primer administrador
     al arrancar con la tabla vacía (si no, solo se registra un aviso).
3. `spring.jpa.hibernate.ddl-auto: validate` contra PostgreSQL real: no hay H2 ni Testcontainers.
   El esquema lo gestiona **Flyway** (migraciones en `backend/src/main/resources/db/migraciones/`);
   nunca editar una migración ya aplicada, siempre crear V(n+1).

Verificación obligatoria antes de dar una tarea por terminada: `mvnw.cmd test` y `mvnw.cmd package`. No afirmar que pasaron sin ejecutarlos.

## Frontend

Desde `frontend/`: `flutter pub get`, `flutter run -d chrome --web-port 5173`,
`flutter analyze`, `flutter test`, `dart format .`
URL del backend centralizada en `frontend/lib/config/configuracion_api.dart`
(`http://localhost:8081`; emulador Android: `http://10.0.2.2:8081`, mediante
`--dart-define=API_BASE_URL=...`). El token JWT se mantiene solo en memoria.

Para ver cualquier cambio en los contenedores (`:5173` panel interno, `:3000`
PWA del cliente), desde `database/`: `docker compose build <servicios>` y
`docker compose up -d <servicios>`; no toca volúmenes ni datos. Después basta
un F5 normal: `frontend/nginx.conf` sirve con `Cache-Control: no-cache` (corrección
de la spec 021; antes los `.js` se cacheaban 7 días y los cambios no se veían).
Para iterar sin Docker: `flutter run -d web-server --web-port 5174`.

## Base de datos

- Orquestada con `database/docker-compose.yml` + `database/.env` → PostgreSQL 17, puerto **5432**, BD `cafeitsh_db`, usuario `cafe_admin` (la aplicación nunca usa el superusuario `postgres`).
- Flyway ya está integrado (Sprint 0): todo cambio de esquema es una migración
  nueva `V(n+1)__descripcion.sql` en `backend/src/main/resources/db/migraciones/`,
  documentada en la bitácora. Nunca editar una migración ya aplicada.

## Ciclo por tarea

1. Leer spec y documentos relacionados → 2. revisar código existente → 3. proponer plan y archivos a modificar → 4. esperar aprobación → 5. implementar → 6. ejecutar pruebas → 7. informar archivos cambiados, pruebas ejecutadas con su resultado y pendientes.

Reglas de negocio recordatorio (detalle en `docs/AGENTS.md` y spec 009): pedidos anticipados del mismo día (`America/Mexico_City`) dentro del horario de servicio configurable (08:00–20:00), con anticipación mínima de **10 minutos** y margen de cierre de 15; la hora de entrega no exige alineación a grilla. Los anticipados se crean en `PENDIENTE` y son inmutables; los pedidos de mostrador que registra CAJA nacen `PAGADO`, con hora inmediata y sin anticipación. Estados Pendiente → Pagado → En preparación → Listo → Entregado, más Cancelado, sin saltos. ADMIN solo administra, con eliminación física permitida por la spec 010: no cobra, no cancela y no ejecuta transiciones ni entregas; CAJA cobra/cancela/registra mostrador/entregas, COCINA ejecuta transiciones (el botón `Terminado` conserva `EN_PREPARACION → LISTO`) y el CLIENTE dueño paga simuladamente o cancela su pedido `PENDIENTE`. La autorización por roles se verifica en el backend, nunca solo ocultando pantallas en Flutter.
