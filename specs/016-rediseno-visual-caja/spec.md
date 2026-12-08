# Especificación 016 — Rediseño visual integral del módulo Caja (segunda iteración)

- **Estado:** aprobada por el usuario el 07/12/2026 (plan presentado en el chat). **Cerrada el 07/12/2026** tras la verificación: `dart format .` sin cambios pendientes, `flutter analyze` sin issues, **97 pruebas frontend en verde** y `flutter build web` OK.
- **Sprint:** Sprint 9 — *Rediseño visual integral del módulo Caja* (registrado en `docs/sprints.md`).
- **Prevalencia:** no altera reglas de negocio. Refina la **presentación** del módulo Caja definida en `specs/015-rediseno-modulo-caja/spec.md`; siguen vigentes `specs/009-operacion-por-rol/spec.md` (operación por rol), `specs/010-limpieza-y-crud-eliminacion/spec.md` (borrado controlado), `specs/011-disposicion-interfaz-por-rol/spec.md` (disposición escritorio para CAJA) y `specs/014-correccion-mejora-integral-interfaces/spec.md` (calidad general).
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `docs/DESIGN.md`, `docs/sprints.md`, `docs/bitacora-desarrollo.md`, `specs/caja/spec.md`, `specs/015-rediseno-modulo-caja/spec.md`.

## 1. Objetivo

Elevar la calidad visual del módulo **Caja** a una interfaz de escritorio profesional: aprovechar el ancho disponible con una disposición de dos paneles, jerarquizar la información de productos, pedido y corte, y pulir los componentes compartidos, conservando intactas las operaciones de captura, cobro, cancelación, registro de mostrador y corte con sus cálculos y conexión al backend.

## 2. Decisiones aprobadas

1. **Sprint 9 con esta spec (`016`):** se documenta como sprint nuevo del frontend; el Sprint 8 y la spec 015 quedan intactos.
2. **Solo presentación:** no se modifican la lógica de ventas, los cálculos, los registros, los repositorios, los contratos ni la conexión con la base de datos.
3. **Sin dependencias nuevas** ni cambios de paleta global; la identidad azul de Caja de la spec 015 se conserva.
4. **Sin commits ni pushes** sin autorización.
5. **Cierre con autorización:** al terminar la implementación y la verificación se entrega el reporte y se solicita autorización explícita para cerrar el sprint (actualizar bitácora y estados en la documentación).

## 3. Alcance permitido

- `frontend/lib/ui/pantallas/pantalla_caja.dart`.
- `frontend/lib/ui/widgets/control_cantidad.dart`.
- `frontend/lib/ui/widgets/iconos_cafeteria.dart` (solo iconos nuevos usados por Caja).
- `frontend/lib/ui/tema.dart` (tokens de sombra y estados propios de Caja).
- `frontend/lib/ui/widgets/encabezado_pantalla.dart`: solo si es necesario para la franja informativa del encabezado.
- `frontend/test/**`: actualización de pruebas de Caja y nuevas pruebas del rediseño.
- Documentación: esta spec y `docs/sprints.md`. Al cerrar (con autorización): `docs/bitacora-desarrollo.md`, `docs/DESIGN.md`, `AGENTS.md` y `docs/guia-colaborador.md` si cambia el estado.

## 4. Fuera de alcance

- Backend, endpoints, contratos, migraciones, esquema o autenticación.
- Reglas de negocio, estados/transiciones, matriz de roles y cálculos de caja.
- Nuevas funcionalidades o botones decorativos.
- Cambios de paleta global, dependencias, datos de MySQL o volúmenes Docker.
- Commits o pushes.

## 5. Requisitos

### 5.1 Capturar con disposición adaptable

- Con ancho de contenido **≥ 900 px** (CAJA es escritorio según la spec 011): dos paneles → a la izquierda el catálogo (búsqueda, filtro y productos) y a la derecha un panel fijo de **pedido actual** de ~360 px.
- Con ancho menor: una columna con **barra inferior fija** que muestra el total y la acción principal sin necesidad de desplazarse.
- El campo de nombre del cliente opcional vive en el panel del pedido en escritorio y en la parte superior del catálogo en pantallas angostas.

### 5.2 Catálogo de productos

- Productos en cuadrícula adaptable (1–3 columnas según ancho) con tarjetas uniformes: nombre, categoría y precio jerarquizados, fondo blanco, borde sutil, sombra discreta y control de cantidad a la derecha.
- Se elimina el bloque de ícono repetido en cada producto.
- Estado seleccionado visible: tinte suave, borde acentuado y conteo; tocar la tarjeta suma una unidad además de los botones del control.
- Sin nombres de producto alterados ni identificadores visibles.

### 5.3 Panel del pedido actual

- Lista de líneas capturadas (nombre, cantidad, subtotal y acción para quitar), contador de artículos y total destacado.
- Estado vacío con ícono y texto de ayuda.
- Botón principal `Registrar y cobrar` a ancho completo con deshabilitado real cuando no hay artículos.
- Si hay artículos seleccionados que el filtro actual oculta, se indica de forma discreta que siguen en el pedido.

### 5.4 Cobrar

- Agrupación por estado: **Por cobrar** (`PENDIENTE`) y **Pagados** (`PAGADO`), con encabezado y contador.
- Tarjeta por pedido con folio destacado, estado como insignia, cliente, tipo, hora de entrega cuando exista y total alineado.
- Acciones con jerarquía: `Cobrar` como acción principal solo en `PENDIENTE`; `Cancelar` como acción secundaria. Sin desbordes en anchos pequeños.

### 5.5 Corte

- Tarjeta principal de resumen con el **total cobrado** en número grande, fecha del corte, cantidad de pagos y cancelados.
- Desglose por método en filas con ícono, nombre, cantidad y monto.
- Estado vacío cuando no hay pagos.

### 5.6 Encabezado y microdetalles

- Las insignias `Último folio` y `Pedidos por cobrar` se integran a la banda azul como etiquetas translúcidas neutras (sin fondo naranja).
- Radios, espaciados, sombras y estados deshabilitados consistentes y centralizados en `TemaCafeteria`.
- Conservar la banda azul de Caja, la paleta y los iconos existentes.

### 5.7 Funcionalidad conservada

- Capturar: búsqueda con debounce, filtro por categoría, cantidades, total y registro de mostrador.
- Cobrar: listado de pedidos pendientes/pagados, cobro y cancelación con sus formularios.
- Corte: resumen cobrado y desglose por método.
- Sin botones decorativos ni operaciones sustituidas por datos ficticios.

### 5.8 Responsividad

- Sin desbordes en 360–430, 600–900 y ≥ 1200 px, dentro de la disposición de escritorio de CAJA (rail lateral, spec 011).

## 6. Historias de usuario y tareas

| ID | Como… quiero… para… | Tareas | Estado |
|---|---|---|---|
| **HU-01** | cajero, que la pantalla aproveche el ancho de escritorio con catálogo y pedido a la vista, para capturar rápido | T1.1 Dos paneles ≥ 900 px y una columna con barra fija debajo. T1.2 Cuadrícula de productos adaptable. T1.3 Panel de pedido con líneas, total y acción. | Verificada |
| **HU-02** | cajero, que cobrar y el corte se lean como tableros ordenados, para decidir sin perderme entre textos | T2.1 Agrupación y tarjetas de Cobrar. T2.2 Tarjeta de resumen y desglose del Corte. T2.3 Insignias del encabezado integradas. | Verificada |
| **HU-03** | equipo, que el rediseño no rompa nada y quede verificado, para cerrar el sprint con evidencia | T3.1 Pruebas widget de Caja actualizadas y nuevas. T3.2 `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`. T3.3 Reporte y autorización de cierre. | Verificada |

## 7. Criterios de aceptación

- En ancho ≥ 900 px, Capturar muestra catálogo y panel de pedido simultáneamente; en ancho menor, el total y el botón principal son visibles sin desplazarse.
- No hay `ChoiceChip` ni etiquetas con fondo naranja en Capturar; el filtro de categoría sigue funcionando.
- Las tres pestañas conservan sus operaciones reales y la suite frontend queda en verde.
- Sin desbordes en 360, 430, 600, 900 y 1200 px.
- Ninguna tarea figura como verificada sin su prueba ejecutada.

## 8. Pruebas y verificación

- **Frontend:** pruebas widget de encabezado azul, catálogo por nombre, ausencia de chips, filtro por categoría, suma de cantidades y total, dos paneles en ancho, barra fija en angosto, agrupación de Cobrar y resumen de Corte; prueba de anchos de referencia sin excepciones de layout.
- **Comandos:** `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`.
- **Backend:** sin cambios de código; no se ejecuta.

## 9. Seguridad

- La autorización sigue verificándose en el backend; el rediseño no altera permisos.
- No se exponen secretos, tokens ni stack traces; mensajes de error en español.
