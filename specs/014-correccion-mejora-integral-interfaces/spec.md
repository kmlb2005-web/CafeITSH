# Especificación 014 — Corrección y mejora integral de las interfaces

- **Estado:** aprobada por el usuario el 06/12/2026 (organización: **Sprint 8 + spec 014**; conservación de la paleta actual de `docs/DESIGN.md`; plan de fases presentado en el chat). **En curso.**
- **Sprint:** Sprint 8 — *Corrección y mejora integral de las interfaces* (registrado en `docs/sprints.md`).
- **Origen:** sección "9. Corrección y mejora integral de las interfaces" del requerimiento del usuario (A. diseño visual, B. funcionamiento, C. responsividad y PWA, D. criterios de calidad).
- **Prevalencia:** no altera reglas de negocio. `specs/009-operacion-por-rol/spec.md` y `specs/010-limpieza-y-crud-eliminacion/spec.md` siguen vigentes en operación por rol; `specs/011-disposicion-interfaz-por-rol/spec.md` prevalece en la disposición móvil/escritorio por rol; `specs/013-rediseño-interfaces-responsivas/spec.md` mantiene su alcance cerrado (responsivo + imágenes); `docs/DESIGN.md` define la identidad visual.
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `docs/DESIGN.md`, `docs/endpoints-api.md`, `docs/guia-colaborador.md`, `specs/frontend/spec.md`, `specs/007-ui-redesign/spec.md`, `specs/008-funcionalidad-por-rol/spec.md`, `specs/009-operacion-por-rol/spec.md`, `specs/010-limpieza-y-crud-eliminacion/spec.md`, `specs/011-disposicion-interfaz-por-rol/spec.md`, `specs/013-rediseño-interfaces-responsivas/spec.md`.

## 1. Objetivo

Revisar de forma integral todas las interfaces existentes y corregir sus problemas de diseño visual (A) y de funcionamiento (B), verificando la responsividad y el comportamiento como PWA en escritorio y móvil (C), de modo que cada pantalla quede con diseño equilibrado, funcionalidad real y adaptación correcta (D), sin añadir funcionalidades nuevas.

## 2. Decisiones aprobadas

1. **Organización:** Sprint 8 con esta spec (`014`), dejando intacto el Sprint 7/spec 013 ya verificado (decisión del usuario del 06/12/2026).
2. **Paleta:** se conserva sin cambios la paleta actual de `docs/DESIGN.md` (`#0B1F44`, `#FF7A1A`, `#FFFFFF`, `#F6F8FC`, `#7A859A`, `#FDF0E5`), confirmada por el usuario como la gama de los PDFs de pantallas (06/12/2026). Este sprint mejora la **composición**, no los colores.
3. **Corrección real, no cosmética:** los fallos se arreglan en su causa (handler, navegación, llamada al backend), nunca ocultándolos visualmente ni sustituyendo operaciones reales por datos ficticios.
4. **Backend:** solo se interviene si aparece un bug real; sin cambiar contratos, esquemas, migraciones, estados ni reglas de negocio. Cualquier cambio de backend se informa con causa y alcance antes de aplicarlo.
5. **Sin dependencias nuevas** (sin librerías de UI, automatización ni PWA).
6. **Sin commits ni pushes** sin autorización.
7. **PWA:** se corrige la metadata de instalación (nombre, descripción, colores de tema, orientación) y se verifica el empaquetado de release. El **modo offline** (funcionar sin red) queda **fuera de alcance**, pendiente de autorización explícita.
8. **Imágenes de menú:** la administración de imágenes solicitada para este ciclo ya está implementada y verificada en el Sprint 7 (spec 013); aquí solo se audita que siga funcionando.

## 3. Alcance permitido

- `frontend/lib/**` (ui, widgets, tema, navegación, core, estado, repositorios), `frontend/test/**` y `frontend/web/` (`manifest.json`, `index.html`, iconos).
- `backend/`: solo corrección de bugs reales encontrados en la auditoría, informada previamente.
- Documentación: esta spec, `docs/sprints.md`, `docs/auditoria-interfaz-sprint8.md` (matriz de auditoría), `docs/bitacora-desarrollo.md`, `docs/DESIGN.md` (solo si cambian componentes), `docs/guia-colaborador.md` y `AGENTS.md` (estado al cierre).

## 4. Fuera de alcance

- Agregar funcionalidades nuevas no contempladas en los requisitos originales (la de imágenes ya está en el Sprint 7).
- Cambiar la paleta o la identidad gráfica; usar los PDFs como referencia de diseño.
- Modificar reglas de negocio, estados/transiciones, matriz de roles, JWT, endpoints o sus contratos.
- Dependencias nuevas; migraciones; modo offline; commits o pushes.
- Resolver la revisión visual final con ojos humanos (queda como pendiente del usuario).

## 5. Requisitos por sección del requerimiento

### A. Diseño visual

- Corregir proporciones y dimensiones de componentes, alineación y distribución, márgenes/rellenos/espaciados, tamaños de fuente y jerarquía, consistencia entre botones, formularios, tarjetas y tablas, y saturación de pantallas.
- Sin duplicar estilos: las correcciones se centralizan en `TemaCafeteria`/`tema.dart` y en los componentes reutilizables existentes (`TarjetaCafeteria`, `TarjetaProducto`, `PanelEstado`, `ControlCantidad`, etc.).
- Conservar nombres, claves y callbacks usados por las pruebas existentes; si cambian, se actualizan las pruebas sin eliminar cobertura.

### B. Funcionamiento

- Auditoría de **todas** las interfaces: cada botón, formulario, enlace, búsqueda/filtro y mensaje de confirmación/validación debe ejecutar la acción que le corresponde y comunicarse con el backend real.
- Sin botones decorativos: un elemento sin acción real se conecta (si está en los requisitos) o se elimina/deshabilita visiblemente (si no lo está).
- Cancelar, regresar y eliminar deben funcionar donde correspondan; la navegación debe dirigir a la pantalla correcta.
- Se entrega la matriz de auditoría en `docs/auditoria-interfaz-sprint8.md`: pantalla × elemento → acción esperada → handler → endpoint → resultado observado.

### C. Responsividad y PWA

- Sin elementos fuera de pantalla, botones cortados, textos superpuestos, formularios excesivamente anchos, tablas inutilizables en móvil, menús sin adaptar ni componentes desproporcionados.
- Anchos de referencia: **360–430** (móvil), **600–900** (tablet), **≥1200** (escritorio), respetando la disposición de la spec 011 (cliente siempre móvil; internos siempre escritorio con rail; bienvenida responsiva).
- PWA instalable: `manifest.json` con nombre, descripción, colores de tema `#0B1F44` y orientación `any` (sin bloqueo a retrato); `index.html` con `theme-color` y título iOS coherentes; iconos existentes verificados; `flutter build web` genera el service worker y los artefactos de instalación.

### D. Criterios de calidad

- Cada pantalla se evalúa en tres condiciones: **Diseño** (composición equilibrada, profesional y coherente), **Funcionalidad** (botones, formularios, enlaces y operaciones reales) y **Responsividad** (adaptación correcta en escritorio y móvil).
- Tras cada implementación se ejecutan pruebas y se corrigen los errores encontrados; ninguna tarea figura completada sin su prueba ejecutada.

## 6. Historias de usuario, tareas y estado

Estado inicial de todas: **Pendiente**. Solo pasa a *En curso* al iniciar la tarea y a *Verificada* cuando su prueba/criterio se ejecuta y valida.

| ID | Como… quiero… para… | Tareas | Estado |
|---|---|---|---|
| **HU-01** | usuario, que todas las interfaces tengan una composición visual equilibrada, profesional y coherente, para usar la app cómodamente | T1.1 Inventario visual por pantalla (proporciones, espaciados, tipografía, alineación, consistencia, saturación) contra `docs/DESIGN.md` — **completada 06/12/2026** (`docs/auditoria-interfaz-sprint8.md`, hallazgos D1–D8). T1.2 Correcciones centralizadas en tema/componentes reutilizables — **hecha**: tokens tipográficos y de radios en `TemaCafeteria`, colores fuera de paleta eliminados, chip `Especial` naranja, margen duplicado quitado y pasos de compra compartidos. T1.3 Pruebas widget de ancho sin `RenderFlex` en 360/390/430/600/900/1200+ — **en verde** (suite de responsividad 360–1440). T1.4 Rediseño de **Pedidos archivados** según la referencia visual del usuario (06/12/2026): encabezado con subtítulo e ilustración, pestañas tipo pastilla con Historial inicial, tarjetas horizontales con estado y detalle, y pie de conteo con paginación local — **hecho y probado** (`test/ui/pedidos_archivados_test.dart`, 4 pruebas). T1.5 **Estandarización de encabezados de toda la app** (07/12/2026): componente reutilizable `EncabezadoPantalla` + `IlustracionModulo` (fondo claro, título azul marino, subtítulo gris azulado e ilustración por módulo) aplicado a las 17 interfaces; se retiraron los `AppBar` azules y el `EncabezadoRol`; `test/ui/encabezados_test.dart` (5 pruebas) | Verificada |
| **HU-02** | usuario, que cada botón, formulario, enlace, búsqueda y mensaje ejecute su acción real contra el backend, para confiar en la aplicación | T2.1 Matriz de auditoría en `docs/auditoria-interfaz-sprint8.md` (pantalla × elemento → handler → endpoint) — **completada 06/12/2026** (hallazgos F1–F17, N1–N5). T2.2 Verificación con backend arriba por rol (E2E manual) — **pendiente** (requiere navegador). T2.3 Corrección de fallas respetando specs 009/010; sin botones decorativos — **hecha** (F1–F14, F16, F17, N1–N5; F15 documentada como límite de contrato D-B1). T2.4 Pruebas widget de interacción/navegación — **hechas** (`test/ui/correcciones_sprint8_test.dart`, 8 pruebas) | En curso |
| **HU-03** | usuario, que la aplicación funcione como PWA instalable en escritorio y móvil y sin elementos fuera de pantalla, para usarla desde cualquier dispositivo | T3.1 Corregir `manifest.json` (nombre *Cafetería ITSH*, descripción, tema `#0B1F44`, orientación `any`) y `index.html` (`theme-color`, título iOS) — **hecho**. T3.2 Verificar `flutter build web` con manifest, iconos y service worker — **verificado** (artefactos en `build/web`, HTTP 200 en `:5173`). T3.3 Pruebas widget de anchos de referencia sin desbordes — **en verde** | Verificada |
| **HU-04** | equipo, validar que cada pantalla cumpla diseño + funcionalidad + responsividad y que las suites queden en verde, para dar por terminado el sprint | T4.1 Revisión por pantalla de las tres condiciones en la matriz de auditoría. T4.2 `dart format .`, `flutter analyze`, `flutter test`, `flutter build web` — **en verde** (74 pruebas); `mvnw.cmd test`, `mvnw.cmd package` — **en verde** (195 pruebas, BUILD SUCCESS). T4.3 E2E manual por rol con backend en `:8081` y frontend en `:5173` — pendiente de navegador. T4.4 Actualizar documentación de cierre — en curso | En curso |

## 7. Dependencias entre actividades

- **HU-01 y HU-02** dependen del inventario inicial (T1.1/T2.1): sin spec no se implementa.
- **HU-02** requiere backend arriba con MySQL (puerto 3307) para la verificación E2E; **HU-03** es independiente y puede avanzar en paralelo.
- **HU-04** depende de todas las anteriores; su verificación manual requiere backend en `:8081` y frontend en `:5173`.
- El **cierre documental** (bitácora, `docs/sprints.md`, `AGENTS.md`, `docs/guia-colaborador.md`) depende de que todas las tareas estén verificadas.

## 8. Entregables

1. Esta spec registrada y el Sprint 8 en `docs/sprints.md`.
2. Matriz de auditoría `docs/auditoria-interfaz-sprint8.md` con el resultado por pantalla y las tres condiciones.
3. Interfaces corregidas (diseño y funcionamiento) y PWA con metadata correcta.
4. Verificación en verde: `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`, `mvnw.cmd test`, `mvnw.cmd package`, HTTP 200 en `:5173` y E2E manual por rol.
5. Sección de cierre en `docs/bitacora-desarrollo.md` y estado sincronizado en `AGENTS.md`, `docs/guia-colaborador.md` y `docs/sprints.md`.

## 9. Criterios de aceptación

- Ninguna pantalla contiene botones decorativos ni operaciones sustituidas por datos ficticios; toda acción mostrada se comunica con el backend real.
- La matriz de auditoría cubre las 18 pantallas de `frontend/lib/ui/pantallas/` con resultado verificado.
- Sin desbordes ni solapamientos en 360, 430, 600, 900 y ≥1200 px según la disposición de la spec 011.
- `manifest.json`/`index.html` sin valores por defecto de Flutter; artefactos PWA presentes en el build de release.
- La paleta y las funcionalidades, estados, transiciones y permisos existentes siguen intactos (suites backend y frontend en verde sin regresiones).
- Ninguna tarea figura como completada sin su prueba ejecutada.

## 10. Pruebas y verificación

- **Auditoría de código (HU-02):** recorrido de las 18 pantallas mapeando cada `onPressed`/`onTap`/formulario a su handler y endpoint; se marcan los elementos sin acción real.
- **Frontend:** pruebas widget de interacción (clics que invocan handlers), navegación, y de ancho (360/390/430/600/900/1200+ sin `RenderFlex`); ejecutar `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`.
- **Backend:** `mvnw.cmd test` (base 195) y `mvnw.cmd package` con MySQL real (`DB_PASSWORD`, `JWT_SECRET`); solo se esperan cambios si se corrige un bug informado.
- **Manual/E2E:** backend en `:8081` y frontend en `:5173`; por rol (ADMIN, CAJA, COCINA, CLIENTE) se ejercitan las acciones de su pantalla y se confirma la respuesta real; se verifica la instalabilidad PWA en el build de release.

## 11. Seguridad

- La autorización sigue verificándose en el backend; ocultar o deshabilitar un botón nunca es la única barrera.
- No se exponen secretos, tokens ni stack traces; mensajes de error en español.
- Sin secretos nuevos en el repositorio; sin cambios en el mecanismo de autenticación.
