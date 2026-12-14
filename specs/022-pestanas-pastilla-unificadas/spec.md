# Especificación 022 — Pestañas tipo pastilla unificadas en los apartados internos

- **Estado:** aprobada por el usuario el 14/12/2026 («apruebi» al plan presentado; spec nueva por regla de `AGENTS.md`).
- **Sprint:** refinamiento visual sobre las specs 011 (disposición por rol), 014 (corrección integral de interfaces), 016/017 (rediseño y mejora del panel de Caja).
- **Prevalencia:** unifica **presentación** de las pestañas internas al estilo de «Pedidos archivados» (ADMIN). No cambia reglas de negocio, estados de pedido, roles, endpoints, migraciones ni el mecanismo de autenticación. Sigue vigente la matriz de la spec 009 y el texto `Terminado` de la spec 010.
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `docs/bitacora-desarrollo.md`, `specs/014-correccion-mejora-integral-interfaces/spec.md`, `specs/016-rediseno-visual-caja/spec.md`, `specs/017-mejora-panel-caja/spec.md`.

## 1. Objetivo

Que **todos los apartados de ADMIN, CAJA y COCINA** se vean como la pantalla de «Pedidos archivados»:

1. **Pestañas tipo pastilla** (píldora redondeada, activa en blanco con texto azul, inactiva con borde blanco al 35 %, **subrayado naranja animado** debajo) dentro de la banda azul, en lugar de los `TabBar` de texto actuales.
2. **Banner azul a todo el ancho con esquinas inferiores redondeadas** en los apartados sin pestañas, para que el encabezado cierre como en la referencia.

## 2. Decisiones

- **Widget compartido** `PestanasPastilla` (nuevo archivo `frontend/lib/ui/widgets/pestanas_pastilla.dart`) con datos `Pastilla(etiqueta, icono)`. Se extrae la lógica que hoy vive en `pantalla_mis_pedidos.dart` (`_pastilla`), sin cambiar su apariencia.
- **Se conserva `TabController` + `TabBarView`** en todas las pantallas: el cambio es de presentación, no de comportamiento. Por eso `PantallaAdministracion` deja de usar `DefaultTabController` y pasa a `TabController` explícito (igual que Caja y Mis pedidos), con su `dispose`.
- **Etiquetas de pestaña intactas** (`Categorías`, `Productos`, `Usuarios`, `Asistente IA`, `Capturar`, `Cobrar`, `Corte`, `En curso`, `Historial`): las suites existentes hacen `tap(find.text(...))` y `findsOneWidget` sobre ellas.
- **Bandas con pestañas:** se usa `PestanasAzules` (banda azul con esquinas inferiores redondeadas) envolviendo `PestanasPastilla`, con el mismo margen horizontal que «Pedidos archivados».
- **Apartados sin pestañas** (Inicio ADMIN, Inicio CAJA, Menú del día, Entregas, Tablero de cocina): el encabezado se saca del `ListView` con `padding: 16` y pasa a un `Column` encima de la lista (full-bleed), dejando el `RefreshIndicator` sobre la lista. Se agrega el parámetro opcional `redondearInferior` a `EncabezadoPantalla` para cerrar el banner con radio inferior.
- **Alcance:** solo los apartados con pestañas/contenido de ADMIN, CAJA y COCINA. **Perfil** y todas las pantallas del **CLIENTE** quedan exactamente como están (no se les pasa `redondearInferior`).

## 3. Cambios técnicos

### 3.1 Archivos nuevos

| Archivo | Contenido |
|---|---|
| `frontend/lib/ui/widgets/pestanas_pastilla.dart` | `Pastilla` + `PestanasPastilla` (Wrap de pastillas animadas sobre `TabController`) |
| `specs/022-pestanas-pastilla-unificadas/spec.md` | Esta especificación |
| `frontend/test/ui/pestanas_pastilla_test.dart` | Pruebas de las pastillas en Administrar y Caja y del banner redondeado |

### 3.2 Archivos modificados

| Archivo | Cambio |
|---|---|
| `frontend/lib/ui/widgets/iconos_cafeteria.dart` | Iconos `categoria` y `asistenteIa` para las pastillas de Administrar |
| `frontend/lib/ui/widgets/encabezado_pantalla.dart` | Parámetro `redondearInferior` (aplica el radio inferior cuando no hay franja) |
| `frontend/lib/ui/pantallas/pantalla_mis_pedidos.dart` | Usa `PestanasPastilla` (mismo aspecto) |
| `frontend/lib/ui/pantallas/pantalla_administracion.dart` | `TabController` propio + `PestanasPastilla` con 4 pastillas |
| `frontend/lib/ui/pantallas/pantalla_caja.dart` | `_franjaEncabezado` usa `PestanasPastilla` (conserva insignias) |
| `frontend/lib/ui/pantallas/pantalla_administracion_inicio.dart` | Encabezado full-bleed con `redondearInferior` |
| `frontend/lib/ui/pantallas/pantalla_menu_dia.dart` | Ídem |
| `frontend/lib/ui/pantallas/pantalla_entregas.dart` | Ídem |
| `frontend/lib/ui/pantallas/pantalla_cocina.dart` | Ídem |
| `frontend/lib/ui/pantallas/pantalla_experiencia_rol.dart` | `redondearInferior` en el encabezado (ya es full-bleed) |
| `frontend/test/ui/encabezados_test.dart` | Espera `PestanasPastilla` en Caja en lugar de `TabBar` |

## 4. Fuera de alcance

- Cambiar textos, iconos o comportamiento de las pestañas; agregar o quitar pestañas.
- Modificar pantallas del CLIENTE o la pantalla de Perfil de los roles internos.
- Cambios de backend, endpoints, migraciones o reglas de negocio.
- Rediseñar el contenido de cada apartado (solo cambia la banda superior).

## 5. Criterios de aceptación

- Administrar y Caja muestran pastillas con subrayado naranja en lugar de `TabBar` de texto; al tocar una pastilla cambia el contenido, como antes.
- «Pedidos archivados» conserva exactamente su aspecto actual.
- Inicio (ADMIN/CAJA), Menú del día, Entregas y Tablero de cocina muestran el banner azul a todo el ancho con esquinas inferiores redondeadas.
- Ninguna pantalla del CLIENTE ni Perfil cambian de aspecto.
- `dart format .`, `flutter analyze` sin issues, `flutter test` en verde y `flutter build web` OK.

## 6. Pruebas

- `pestanas_pastilla_test.dart`: Administrar y Caja renderizan `PestanasPastilla` con sus etiquetas, tocar una pastilla cambia la pestaña activa y el indicador naranja está presente; `EncabezadoPantalla(redondearInferior: true)` redondea las esquinas inferiores.
- `encabezados_test.dart` actualizado: Caja conserva sus pestañas dentro del encabezado (ahora `PestanasPastilla`).
- Las suites existentes (`panes_lectura_test`, `caja_sprint9/10_test`, `responsividad_test`, `rediseno_test`, `correcciones_sprint8_test`, `pedidos_archivados_test`) siguen en verde sin cambios de expectativas.
