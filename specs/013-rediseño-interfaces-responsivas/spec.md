# Especificación 013 — Rediseño e implementación de interfaces responsivas

- **Estado:** aprobada por el usuario el 06/12/2026 (organización del sprint y mecanismo de imágenes). Sprint 7 **completado y verificado** el 06/12/2026: backend 195 pruebas y `mvnw.cmd package` BUILD SUCCESS; frontend `dart format .`, `flutter analyze` sin issues, 66 pruebas, `flutter build web` OK, HTTP 200 en `:5173` y E2E manual de imágenes con 13 chequeos. Sin commit ni push (pendiente de autorización); revisión visual humana recomendada.
- **Sprint:** Sprint 7 — *Rediseño e implementación de interfaces responsivas* (registrado en `docs/sprints.md`).
- **Prevalencia:** no altera reglas de negocio. `specs/009-operacion-por-rol/spec.md` y `specs/010-limpieza-y-crud-eliminacion/spec.md` siguen vigentes en operación por rol; `specs/011-disposicion-interfaz-por-rol/spec.md` prevalece en la disposición móvil/escritorio por rol; `specs/007-ui-redesign/spec.md` y `docs/DESIGN.md` definen la identidad visual que se conserva.
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `docs/DESIGN.md`, `docs/endpoints-api.md`, `specs/frontend/spec.md`, `specs/007-ui-redesign/spec.md`, `specs/011-disposicion-interfaz-por-rol/spec.md`, `specs/menu/spec.md`, `specs/008-funcionalidad-por-rol/spec.md`.

## 1. Objetivo

Mejorar la experiencia visual y de usuario de la aplicación mediante el rediseño e implementación de interfaces modernas, responsivas y coherentes con la identidad gráfica existente, respetando las funcionalidades previamente definidas, e incorporando la administración de imágenes para los elementos del menú.

## 2. Decisiones aprobadas

1. **Base visual:** únicamente la paleta y la identidad actuales definidas en `docs/DESIGN.md` (`#0B1F44`, `#FF7A1A`, `#FFFFFF`, `#F6F8FC`, `#7A859A`, `#FDF0E5`). **Se descartan los PDFs de pantallas (`docs/pantallas-web.pdf`, `docs/pantallas-movil.pdf`) y cualquier borrador previo de interfaces** como referencia de diseño (decisión del usuario del 06/12/2026).
2. **Imágenes de productos: carga de archivo (upload)** desde el equipo del ADMIN (decisión del usuario del 06/12/2026). El backend recibe el archivo, lo valida, lo almacena en disco y lo sirve; se crea la migración `V6` nueva. Sustituye al enfoque por URL registrado en la bitácora del Sprint 1.
3. **Disposición por rol:** se respeta `specs/011-disposicion-interfaz-por-rol/spec.md` (CLIENTE siempre móvil con columna centrada en ventanas anchas; ADMIN/CAJA/COCINA siempre escritorio con rail; bienvenida responsiva por ancho). La responsividad de este sprint se ejerce **dentro** de esa regla.
4. **Funcionalidades intactas:** no se alteran reglas de negocio, estados ni transiciones de pedidos, matriz de roles, anticipación mínima (10 minutos), mecanismo de pago, JWT ni autorización existente. El rediseño es visual y de adaptación; las operaciones y sus endpoints permanecen como están.
5. **Sin dependencias nuevas:** la selección de archivo en la plataforma **web** (verificada en el proyecto) usa `dart:html`, ya presente en el código. La carga desde Android/iOS requeriría `file_picker` (dependencia nueva) y **queda fuera de este sprint**, pendiente de autorización explícita.
6. **Sin commits ni pushes** sin autorización.

## 3. Alcance permitido

- `frontend/lib/**` (ui, modelos, repositorios, core/red, estado), `frontend/test/**` y `frontend/web/`.
- `backend/`: migración `V6`, `entity/Producto`, DTOs de producto, `ServicioProducto`, `ControladorProducto`, servicio y controlador de imágenes, `ConfiguracionSeguridad`, `application.yaml` y tests.
- Documentación: esta spec, `docs/sprints.md`, `docs/endpoints-api.md`, `docs/DESIGN.md` (solo si cambian componentes), `docs/bitacora-desarrollo.md` (sección de cierre) y `AGENTS.md` (línea de estado al cierre).

## 4. Fuera de alcance

- Revisar o usar los PDFs de pantallas como referencia de diseño.
- Cambiar la paleta, la identidad gráfica o los textos funcionales de las operaciones.
- Modificar reglas de negocio, estados/transiciones, roles, JWT, endpoints existentes o sus contratos salvo el campo `imagen` de `RespuestaProducto` documentado abajo.
- Dependencias nuevas (`file_picker` pendiente para móvil).
- Migraciones distintas de `V6`; editar una migración ya aplicada; `DROP`/`DELETE`/`TRUNCATE`.
- Commits o pushes.

## 5. Backend — administración de imágenes

- **Migración `V6__agregar_imagen_productos.sql`:** `ALTER TABLE productos ADD COLUMN imagen VARCHAR(255) NULL;` (sin borrados; no toca migraciones aplicadas).
- **`POST /api/productos/{id}/imagen`** (ADMIN): recibe multipart con el campo `archivo`; acepta `image/jpeg`, `image/png`, `image/webp` y `image/gif`; máximo **2 MB**; el nombre almacenado se genera con `UUID` (sin usar el nombre original en la ruta, evita path traversal); si el producto ya tiene imagen, se reemplaza y se borra el archivo anterior. Respuesta `200` con `RespuestaProducto`; `404` si el producto no existe; `400` con mensaje en español si el tipo o el tamaño no son válidos.
- **`GET /api/imagenes/productos/{id}`** (público, para el menú): sirve el archivo con su `Content-Type`; `404` si el producto no existe o no tiene imagen.
- **`RespuestaProducto`** agrega `imagen` (nombre del archivo o `null`); los DTO de alta/edición **no** lo reciben (la imagen se sube en un paso aparte). Se actualizan las construcciones del DTO en `ServicioMenu`, `ServicioMenuDelDia` y `ServicioProducto`.
- **Configuración:** `spring.servlet.multipart.max-file-size: 2MB` y `max-request-size: 3MB`; directorio de almacenamiento configurable `cafeitsh.imagenes.directorio` (por defecto `imagenes`, creado si no existe y **ignorado por Git**).
- **Seguridad:** `POST /api/productos/*/imagen` queda cubierto por la regla existente `/api/productos/** → ADMIN`; se agrega `GET /api/imagenes/** → permitAll`. La autorización se verifica en el backend.

## 6. Frontend

### 6.1 Visualización de imágenes (menú y detalle)

- El modelo `Producto` incluye `imagen` (opcional).
- `TarjetaProducto`, `PantallaDetalleProducto` y las vistas de menú del día muestran la imagen desde `GET /api/imagenes/productos/{id}`; si `imagen` es `null` o la carga falla, se muestra el ícono actual (**fallback**), sin roturas ni espacios vacíos.

### 6.2 Carga y vista previa (solo ADMIN)

- En los formularios de alta y edición de producto: botón **Elegir imagen**, **vista previa local** antes de subir, subida con indicador de carga y mensaje de error claro.
- `RepositorioAdministracion` expone `subirImagenProducto(id, bytes, nombreArchivo)` usando `Sesion.cabeceras` y el patrón de errores existente; la subida es multipart por plataforma (web: `dart:html` FormData).
- La imagen se sube después de crear/editar el producto (el endpoint requiere el `id`); un fallo de subida no descarta los cambios del producto y se informa al usuario.

### 6.3 Rediseño responsivo

- Rediseño de las pantallas del cliente y de los paneles de ADMIN, CAJA y COCINA usando la paleta actual, sin duplicar estilos: se reutilizan `TemaCafeteria`, `TarjetaCafeteria`, `TarjetaProducto`, `PanelEstado`, `ControlCantidad` y componentes existentes.
- Adaptación en al menos estos anchos de referencia sin desbordes ni solapamientos: **360–430** (móvil), **600–900** (tablet), **≥1200** (escritorio), respetando la disposición de la spec 011.
- Se conservan nombres, callbacks y claves usados por las pruebas existentes; si el rediseño exige cambiarlos, se actualizan las pruebas sin eliminar cobertura.

## 7. Historias de usuario, tareas y estado

Estado inicial de todas: **Pendiente**. Solo pasa a *En curso* al iniciar la tarea y a *Verificada* cuando su prueba/criterio se ejecuta y valida. **Cierre 06/12/2026: todas verificadas** con las pruebas indicadas en la sección 11.

| ID | Como… quiero… para… | Tareas | Estado |
|---|---|---|---|
| **HU-01** | cliente, ver las interfaces del flujo con diseño moderno y adaptado a mi dispositivo, para navegar cómodamente | T1.1 Analizar la UI actual y los requisitos existentes (specs 007/009/010/011, `DESIGN.md`). T1.2 Rediseñar las pantallas del flujo del cliente con la paleta actual. T1.3 Verificar anchos móvil/tablet/escritorio sin desbordes | Verificada |
| **HU-02** | cliente en ventana ancha, que el contenido se centre como una app móvil, para que la lectura sea cómoda | T2.1 Revisar el marco de cliente (columna máx. ~480 px, fondo `TemaCafeteria.fondo`). T2.2 Ajustar el rediseño sin romper la regla de la spec 011 | Verificada |
| **HU-03** | administrador, cargar una imagen desde mi equipo con vista previa antes de guardarla, para asociarla a un producto | T3.1 Migración `V6` + columna `imagen`. T3.2 Endpoint de subida con validación de tipo/tamaño y reemplazo. T3.3 Endpoint público de servido. T3.4 Configuración multipart/directorio y seguridad. T3.5 Pruebas backend (unitarias + MockMvc) | Verificada |
| **HU-04** | cliente, ver la imagen de cada producto en el menú y en su detalle (con ícono de respaldo si no hay imagen), para reconocer lo que pido | T4.1 Modelo `Producto` con `imagen` y DTO `RespuestaProducto` ampliado. T4.2 Widget de imagen con fallback en tarjeta y detalle. T4.3 Pruebas de fallback | Verificada |
| **HU-05** | equipo, que las interfaces de ADMIN, CAJA y COCINA se adapten a distintos anchos de escritorio sin desbordes ni perder operatividad | T5.1 Revisar pantallas internas en 600/900/1200/1440 px. T5.2 Ajustar grillas, tableros y formularios con los componentes existentes | Verificada |
| **HU-06** | equipo, validar responsividad y funcionamiento, para dar por terminado el sprint | T6.1 Formularios de carga de imagen en administración (elegir, vista previa, subir, errores). T6.2 `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`, HTTP 200 en `:5173`. T6.3 Verificación manual: subir imagen como ADMIN, verla en menú/detalle, fallback sin imagen y revisión de anchos. T6.4 `mvnw.cmd test` y `mvnw.cmd package` en verde | Verificada |

## 8. Dependencias entre actividades

- **HU-01 y HU-05** dependen de la **T1.1** (análisis de requisitos y UI actual) — sin spec no se implementa.
- **HU-03** es independiente del rediseño y puede avanzar primero (backend).
- **HU-04** depende de **HU-03** (necesita el endpoint y el campo `imagen` para mostrar algo) y de T4.1.
- **HU-06** depende de todas las anteriores; la verificación manual (T6.3) requiere backend arriba con MySQL y el frontend en `:5173`.
- El **cierre documental** (bitácora, `docs/sprints.md`, `AGENTS.md`) depende de que todas las tareas estén verificadas.

## 9. Entregables

1. Esta spec registrada y el plan en `docs/sprints.md` (Sprint 7).
2. Backend de imágenes: migración `V6`, `POST /api/productos/{id}/imagen`, `GET /api/imagenes/productos/{id}`, `RespuestaProducto.imagen`, configuración y pruebas.
3. Frontend: interfaces rediseñadas con la paleta actual, adaptadas a móvil/tablet/escritorio según la spec 011, y administración de imágenes (carga, vista previa, visualización con fallback).
4. Verificación en verde: `mvnw.cmd test`, `mvnw.cmd package`, `dart format .`, `flutter analyze`, `flutter test`, `flutter build web` y HTTP 200 en `:5173`.
5. `docs/endpoints-api.md` actualizado con los endpoints nuevos y `docs/DESIGN.md` si cambian componentes.
6. Sección de cierre en `docs/bitacora-desarrollo.md` y estado sincronizado en `AGENTS.md`.

## 10. Criterios de aceptación

- La identidad visual conserva la paleta de `docs/DESIGN.md`; no se usan PDFs ni borradores previos.
- Las pantallas del cliente se ven bien en 360, 430, 600, 900 y ≥1200 px sin desbordes, y en ventana ancha el contenido del cliente permanece centrado (spec 011).
- ADMIN/CAJA/COCINA conservan el rail de escritorio en cualquier ancho (spec 011).
- Solo ADMIN puede subir imágenes; el backend valida tipo y tamaño; sin imagen visible el menú muestra el ícono actual.
- Las funcionalidades, estados, transiciones y permisos existentes siguen intactos (suite backend y frontend en verde sin regresiones).
- Ninguna tarea figura como completada sin su prueba ejecutada.

## 11. Pruebas y verificación

- **Backend:** unitarias del servicio de imágenes (tipo/tamaño/404/reemplazo) y MockMvc (`401` sin token, `403` para CAJA/COCINA/CLIENTE, `200` para ADMIN, `GET` de servido `200`/`404`). Ejecutar `mvnw.cmd test` y `mvnw.cmd package` con MySQL real (`DB_PASSWORD`, `JWT_SECRET`).
- **Frontend:** pruebas de widget de fallback de imagen, presencia del flujo de carga en administración y disposición por rol; ejecutar `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`.
- **Manual:** `flutter run -d chrome --web-port 5173` con backend en `:8081`; login como ADMIN, subir imagen, verificarla en menú y detalle, verificar fallback con producto sin imagen y revisar los anchos de referencia.

## 12. Seguridad

- La autorización de subida se verifica en el backend (ADMIN), nunca solo ocultando botones.
- Tipo y tamaño validados en servidor; nombres de archivo generados (sin rutas del cliente); directorio de imágenes fuera del alcance de la API salvo el endpoint de servido.
- No se exponen rutas internas del servidor ni errores con stack traces; mensajes de error en español.
- Sin secretos nuevos en el repositorio; el directorio de imágenes se ignora en Git.
