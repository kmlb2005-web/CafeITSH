# Especificaci?n 012 ? Asistente IA para Administrador (chat LLM)

- **Estado:** implementada y verificada localmente (04/12/2026).
- **Sprint:** ampliaci?n funcional (implementaci?n incremental).
- **Prevalencia:** no modifica reglas de negocio operativas (pedidos, cocina, caja) salvo agregados de lectura para anal?tica. Prevalece sobre el punto 8 de `docs/Propuesta_Tecnica_CafetITSH.md` en lo que contradiga la arquitectura real del repo (JWT propio, rutas `/api/...`, sin Keycloak, sin `/api/v1/insights/*` como se propone). `specs/009-operacion-por-rol/spec.md` y `specs/010-limpieza-y-crud-eliminacion/spec.md` siguen vigentes.
- **Fuentes relacionadas:** `.specify/memory/contitution.md`, `AGENTS.md`, `docs/AGENTS.md`, `specs/009-operacion-por-rol/spec.md`, `specs/010-limpieza-y-crud-eliminacion/spec.md`, `docs/endpoints-api.md`, `docs/Propuesta_Tecnica_CafetITSH.md` (secci?n 8, referencia).

## 1. Objetivo

Proveer al **Administrador** un asistente de chat (LLM v?a OpenRouter) que responda preguntas sobre el negocio usando **solo datos agregados calculados por el backend**, sin exponer informaci?n personal (PII), y con n?meros trazables al c?lculo del servidor.

## 2. Decisiones aprobadas

- **Entregable:** incluye chat LLM (no solo estad?sticas).
- **Proveedor:** OpenRouter (`POST https://openrouter.ai/api/v1/chat/completions`). Modelo por defecto configurable: `OPENROUTER_MODELO` con valor inicial `nvidia/nemotron-3.5-lightning:free` (puede cambiarse por entorno). API key solo en entorno (`OPENROUTER_API_KEY`), nunca en el repositorio ni en documentaci?n con el valor real.
- **UI:** el asistente se expone **en la vista Inicio del Admin** y en **Administrar** (mismo componente/repositorio, dos puntos de entrada).
- **Fuente de datos:** base de datos MySQL actual (mismas tablas que la app). No se agregan fuentes externas en este alcance salvo OpenRouter para el modelo.
- **Pedidos archivados:** se **incluyen** en la anal?tica hist?rica (coherente con ser ventas/pedidos reales del pasado).
- **Regla de ?venta? para agregados de ingresos/volumen vendido** (salvo que un endpoint indique otra cosa):
  - **Cuentan como ventas realizadas**: pedidos en estados `PAGADO`, `EN_PREPARACION`, `LISTO`, `ENTREGADO`.
  - **No cuentan** en totales de ventas/ingresos/top productos: pedidos en estado `CANCELADO` (se reportan por separado: cantidad, monto asociado a pagos ya registrados si aplica, tasa de cancelaci?n).
  - **No cuentan** como venta cerrada: `PENDIENTE` (puede tratarse como demanda potencial en mensajes informativos, sin sumarse a ventas realizadas).
- **Persistencia de chat:** MVP sin guardar conversaciones en base de datos (solo estado en memoria/en sesi?n del cliente mientras la pantalla est? abierta).
- **Uso del chat:** preguntas y respuestas sobre ventas, productos, cancelaciones, horarios/picos (seg?n datos), comparaciones simples en rangos. **No** ejecutar escrituras autom?ticas (no crear productos, precios ni promociones desde el chat); solo sugerencias textuales.
- **Function calling real (OpenRouter/tools):** opcional en implementaci?n; el MVP debe garantizar que los n?meros los calcule el backend (contexto agregado inyectado al prompt) y el modelo no invente cifras. Si se implementan tools, deben ser de solo lectura y acotadas al backend.

## 3. Alcance permitido

- Modificar `backend/`, `frontend/`, `docs/`, `AGENTS.md` (si se requiere) y crear esta spec y archivos de c?digo asociados.
- Agregar configuraci?n en `application.yaml` y variables de entorno documentadas en comentarios/docs (sin valores secretos).
- Agregar endpoints bajo `GET/POST /api/administracion/ia/**`, protegidos solo para rol `ADMIN` (adem?s de la regla global de `ConfiguracionSeguridad` para `/api/administracion/**`).
- Agregar nuevas consultas en repositorios existentes o repositorio de lectura agregado, sin cambiar contratos de endpoints ya publicados.
- Frontend: nuevo repositorio, modelos, widget/pantalla de chat reutilizable, integraci?n en `PantallaAdministracionInicio` y `PantallaAdministracion`.

## 4. Fuera de alcance

- Clima, calendario escolar, promociones/m?rgenes como entidades (no existen). Integraci?n externa adicional salvo OpenRouter.
- Keycloak, OAuth2 externo, cambio de JWT, rutas bajo `/api/v1` como requisito (se usan rutas `/api/...` coherentes con el proyecto).
- Migraciones Flyway nuevas en este MVP salvo que sea estrictamente necesario y autorizado (se prefiere no crear). Persistencia de historial de chat en BD.
- Notificaciones push, correo, WebSocket/SSE.
- Modificar flujos de caja/cocina/pedidos excepto lecturas agregadas.
- Commits ni pushes sin autorizaci?n expl?cita.

## 5. Backend (contrato m?nimo)

### 5.1 Configuraci?n

- `OPENROUTER_API_KEY` (obligatorio para llamar al chat).
- `OPENROUTER_BASE_URL` (opcional, default `https://openrouter.ai/api/v1`).
- `OPENROUTER_MODELO` (opcional, default `nvidia/nemotron-3.5-lightning:free`).
- `OPENROUTER_MAX_TOKENS` (opcional, default `1500`).
- Timeout y l?mites (ej. longitud m?xima de mensaje, tama?o de historial) definidos en c?digo/config; documentar en `application.yaml` con comentarios en espa?ol.

### 5.2 Endpoints

- `GET /api/administracion/ia/resumen` (opcional pero recomendado): devuelve un snapshot agregado de un rango de fechas para la UI (ej. ?ltimos 30 d?as o `desde`/`hasta` ISO date). Solo `ADMIN`.
- `POST /api/administracion/ia/chat`: cuerpo `{ "mensaje": "...", "historial": [ { "rol": "usuario"|"asistente", "contenido": "..." } ] }` (historial opcional, acotado). Respuesta `{ "respuesta": "...", "resumenContexto": { ... } o null, "generadoEn": "..." }` o estructura equivalente documentada. Solo `ADMIN`.

Errores: 401/403 por seguridad; 400 validaci?n; 502/503 o 409/422 mapeados a `ExcepcionNegocio` con mensaje en espa?ol si falla OpenRouter o falta API key.

### 5.3 Privacidad y seguridad

- El backend **nunca** env?a al modelo: nombres, correos, IDs de usuario, tokens, contenido libre de notas internas sensibles salvo texto del mensaje del admin (pregunta) y contexto agregado.
- El contexto enviado al modelo es exclusivamente agregados num?ricos/textos no identificatorios (conteos, sumas, top por nombre de producto/categor?a agregados, franjas horarias derivadas de fechas, estados). No se env?an filas de clientes.
- Registrar errores de integraci?n sin exponer la API key en logs.

## 6. Frontend

- Widget reutilizable de chat (lista de mensajes, campo, env?o, estado de carga, error).
- Integraci?n:
  - **Inicio Admin** (`PantallaAdministracionInicio`): secci?n ?Asistente de negocio / Asistente IA? con acceso al chat o tarjeta que abre el flujo.
  - **Administrar** (`PantallaAdministracion`): nueva pesta?a ?Asistente IA? o secci?n equivalente, sin romper CRUD existente.
- Dise?o alineado a `docs/DESIGN.md` (colores/tipograf?a del sistema). Todo texto en espa?ol.
- Manejo de 401: sesi?n cerrada por cliente API seg?n patr?n existente.

## 7. Pruebas

- **Backend:** Mockito para servicio de agregaci?n y exclusiones; MockMvc para `GET/POST ia/*` con rol distinto de ADMIN ? 403, ADMIN ? contrato esperado (con cliente OpenRouter mockeado o inyecci?n de interfaz). Ejecutar `mvnw.cmd test` y `mvnw.cmd package`.
- **Frontend:** tests de widget/repositorio de prueba para chat (?xito y error), verificaci?n de presencia en flujos Admin. Ejecutar `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`.

## 8. Criterios de aceptaci?n

- Solo ADMIN puede invocar los endpoints IA.
- Los totales de ventas no incluyen pedidos cancelados; cancelados aparecen como m?tricas separadas cuando el contexto lo incluya.
- Los pedidos archivados est?n incluidos en los c?lculos de anal?tica documentados.
- Con API key ausente, el chat devuelve error controlado (mensaje en espa?ol), sin 500 crudo.
- No hay secretos en el repositorio; variables documentadas.
- Verificaciones de backend y frontend en verde en el entorno del proyecto antes de dar por terminado.
