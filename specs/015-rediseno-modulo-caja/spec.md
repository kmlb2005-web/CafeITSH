# Especificación 015 — Rediseño visual del módulo Caja

- **Estado:** aprobada por el usuario el 07/12/2026 (encabezado **azul**, limpieza de datos de prueba **autorizada** y documentación como spec 015). En implementación.
- **Sprint:** ampliación posterior al Sprint 8 (spec 014), sin registro de sprint nuevo.
- **Prevalencia:** no altera reglas de negocio. `specs/009-operacion-por-rol/spec.md` y `specs/010-limpieza-y-crud-eliminacion/spec.md` siguen vigentes en operación por rol y borrado controlado; `specs/014-correccion-mejora-integral-interfaces/spec.md` sigue vigente en lo general y esta spec prevalece únicamente en la presentación del módulo Caja.
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `docs/DESIGN.md`, `docs/endpoints-api.md`, `docs/bitacora-desarrollo.md`, `specs/caja/spec.md`, `specs/014-correccion-mejora-integral-interfaces/spec.md`.

## 1. Objetivo

Dar al módulo **Caja** una apariencia moderna, limpia, profesional y ordenada: productos identificados por sus nombres comerciales reales, la sección Capturar sin el muro de etiquetas naranjas y un encabezado con identidad visual propia (azul), conservando intactas Capturar, Cobrar y Corte con su lógica de ventas, cálculos, registros y conexión a la base de datos.

## 2. Decisiones aprobadas

1. **Encabezado de Caja en azul:** banda de azul profundo propia del módulo, distinta del encabezado claro del resto de las pantallas, conservando la ilustración, tipografía y estructura general.
2. **Limpieza de datos de prueba autorizada:** se respalda `cafeitsh_db` antes de borrar y se conservan las cuatro cuentas protegidas (`admin@cafeitsh.mx`, `caja@cafeitsh.mx`, `cocina@cafeitsh.mx`, `cliente@cafeitsh.mx`), conforme al procedimiento de la spec 010.
3. **Siembra de menú real:** después de la limpieza se registran categorías y productos de ejemplo con nombres comerciales (`Café americano`, `Capuchino`, `Café con leche`, `Sándwich de jamón`, etc.) para que Caja tenga un menú útil.
4. **Sin cambios de lógica:** no se modifica la lógica de ventas, los cálculos, los registros ni las conexiones con la base de datos; el rediseño es de presentación.
5. **Sin dependencias nuevas** ni cambios de paleta global más allá de los tonos propios de Caja centralizados en `TemaCafeteria`.
6. **Sin commits ni pushes** sin autorización.

## 3. Alcance permitido

- `frontend/lib/ui/pantallas/pantalla_caja.dart`, `frontend/lib/ui/widgets/encabezado_pantalla.dart`, `frontend/lib/ui/widgets/control_cantidad.dart`, `frontend/lib/ui/tema.dart`.
- `frontend/test/**`: actualización y ampliación de pruebas del módulo Caja.
- Datos de desarrollo en MySQL: limpieza de datos de prueba con respaldo previo y siembra del menú de ejemplo.
- Documentación: esta spec, `docs/DESIGN.md` y `docs/bitacora-desarrollo.md`.

## 4. Fuera de alcance

- Backend, endpoints, contratos, migraciones Flyway, esquema o mecanismo de autenticación.
- Reglas de negocio de pedidos, estados/transiciones, matriz de roles y cálculos de caja.
- Borrado de volúmenes Docker, `DROP`/`TRUNCATE`, o tocar `flyway_schema_history`.
- Cuentas protegidas, `database/.env` y commits/pushes.
- Nuevos elementos decorativos o funcionalidades no solicitadas.

## 5. Requisitos

### 5.1 Nombres de alimentos y productos

- La interfaz muestra **únicamente el nombre real del producto** (`producto.nombre`): está prohibido concatenar identificadores, códigos internos, timestamps o números aleatorios, y prohibido "arreglarlo" recortando caracteres por CSS o por longitud de texto.
- Los identificadores siguen existiendo solo en la base de datos y en los contratos internos (por ejemplo, `productoId` en las solicitudes), nunca en el texto visible del nombre.
- Origen confirmado del defecto: datos de prueba acumulados en MySQL por las suites de integración del backend (`System.nanoTime()` en los nombres), no la lógica de la aplicación. La corrección real es la limpieza controlada de esos datos y la siembra de un menú con nombres comerciales.

### 5.2 Sección Capturar sin etiquetas naranjas

- Se elimina el muro de `ChoiceChip` de categorías; el filtro por categoría se conserva en un control compacto y neutro (selector desplegable con opción "Todas").
- Los chips informativos del encabezado (`Último folio`, `Pedidos por cobrar`) pasan a insignias neutras con borde sutil, sin fondo naranja.
- Los productos se presentan como lista de tarjetas compactas y uniformes: nombre del producto visible, categoría y precio en texto secundario, control de cantidad compacto a la derecha, fondo blanco, borde sutil y espaciado uniforme.
- El naranja se reserva para acciones importantes e indicadores activos puntuales; no se usa como fondo de todas las etiquetas.

### 5.3 Encabezado con identidad propia

- Banda de azul profundo propio de Caja (`TemaCafeteria.azulCaja`) con esquinas inferiores redondeadas, título `Caja` en blanco con jerarquía clara, subtítulo en blanco atenuado, ilustración adaptada al fondo oscuro y pestañas Capturar/Cobrar/Corte legibles con indicador naranja.
- El resto de los módulos conserva el encabezado claro actual; el cambio es optativo por parámetros de `EncabezadoPantalla`.

### 5.4 Funcionalidad conservada

- Capturar: búsqueda con debounce, filtro por categoría, cantidades, total y `Registrar y cobrar`.
- Cobrar: listado de pedidos pendientes/pagados, cobro y cancelación con sus formularios.
- Corte: resumen cobrado y desglose por método.
- Sin botones decorativos ni operaciones sustituidas por datos ficticios.

### 5.5 Responsividad

- Sin desbordes en los anchos de referencia 360–430, 600–900 y ≥1200 px, respetando la disposición por rol de la spec 011.

## 6. Criterios de aceptación

- Ningún nombre visible de producto contiene identificadores, timestamps ni sufijos numéricos; la BD local queda limpia de datos de prueba y con menú comercial sembrado, conservando las 4 cuentas protegidas.
- En Capturar no se renderiza ningún `ChoiceChip` ni etiqueta con fondo naranja; el filtro de categoría sigue funcionando.
- El encabezado de Caja se distingue por su banda azul sin afectar a otros módulos.
- Las tres pestañas conservan sus operaciones reales y las suites frontend quedan en verde (`dart format .`, `flutter analyze`, `flutter test`, `flutter build web`).

## 7. Pruebas y verificación

- **Frontend:** pruebas widget del módulo Caja (encabezado con banda propia, lista de productos por nombre, ausencia de `ChoiceChip` en Capturar, filtro por categoría, registro de mostrador y diálogo de cobro sin regresión) y de responsividad.
- **Datos:** respaldo previo fuera del repositorio; verificación posterior con conteos (4 cuentas protegidas, 0 residuos de prueba, productos sembrados con nombres limpios).
- **Backend:** sin cambios de código; no se ejecuta `mvnw.cmd test` después de la limpieza para no reintroducir residuo de prueba (si se ejecuta antes, sus datos se borran en la limpieza).

## 8. Seguridad

- No se exponen secretos ni el contenido de `database/.env`; la contraseña de MySQL no se imprime.
- La autorización sigue verificándose en el backend; el rediseño no altera permisos.
- El respaldo previo de la base de datos se conserva fuera del repositorio.
