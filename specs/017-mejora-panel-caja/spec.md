# Especificación 017 — Mejora integral del panel Caja

- **Estado:** aprobada por el usuario el 07/12/2026 (respuesta «hazlo» al plan recomendado en el chat). **Cerrada el 07/12/2026** con la autorización de cierre del usuario; verificada con `flutter analyze` sin issues, la suite del frontend en verde (122 pruebas a la fecha, incluidas las 11 de `caja_sprint10_test.dart` y la de `PestanasAzules`) y `flutter build web` OK.
- **Sprint:** Sprint 10 — *Mejora integral del panel Caja* (registrado en `docs/sprints.md`).
- **Prevalencia:** no altera reglas de negocio. Refina la presentación de `specs/015-rediseno-modulo-caja/spec.md` y `specs/016-rediseno-visual-caja/spec.md`; siguen vigentes `specs/009-operacion-por-rol/spec.md`, `specs/010-limpieza-y-crud-eliminacion/spec.md`, `specs/011-disposicion-interfaz-por-rol/spec.md` y `specs/014-correccion-mejora-integral-interfaces/spec.md`.
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `docs/DESIGN.md`, `docs/sprints.md`, `docs/bitacora-desarrollo.md`, `docs/endpoints-api.md`, `specs/caja/spec.md`.

## 1. Objetivo

Convertir el rediseño visual de Caja (spec 016) en un panel de cajero confiable y completo: corregir la inconsistencia del total frente al pedido enviado, mostrar siempre el pedido real, mejorar búsqueda y reintentos, agregar búsqueda/orden y detalle a Cobrar, permitir consultar el Corte por fecha y mostrar la imagen del producto en el catálogo.

## 2. Decisiones aprobadas

1. **Alcance autorizado:** Fase A completa (A1–A4), B1, B2, B3 y C1 del plan presentado en el chat el 07/12/2026.
2. **A1 autoriza corregir el total mostrado** para que coincida con lo que se envía al registrar el pedido, sin tocar el backend ni los contratos.
3. **Solo frontend:** sin cambios de repositorios, backend, migraciones ni reglas de negocio; sin dependencias nuevas.
4. **Sin commits ni pushes** sin autorización.
5. **Cierre con autorización:** al terminar y verificar se entrega el reporte y se solicita autorización para cerrar el sprint.

## 3. Alcance permitido

- `frontend/lib/ui/pantallas/pantalla_caja.dart`.
- `frontend/lib/ui/widgets/iconos_cafeteria.dart` (solo iconos usados por Caja).
- `frontend/lib/ui/widgets/pestanas_azules.dart` (banda compartida para pestañas).
- `frontend/lib/ui/pantallas/pantalla_administracion.dart` y `frontend/lib/ui/pantallas/pantalla_mis_pedidos.dart` (aplicación de la banda azul).
- `frontend/lib/ui/tema.dart` (solo si hace falta un token nuevo).
- `frontend/test/**`: pruebas de Caja del sprint.
- Documentación: esta spec y `docs/sprints.md`. Al cerrar: `docs/bitacora-desarrollo.md`, `docs/DESIGN.md`, `docs/guia-colaborador.md` y `AGENTS.md`.

## 4. Fuera de alcance

- Backend, endpoints, contratos, migraciones, autenticación o datos de MySQL.
- Reglas de negocio de pedidos, estados/transiciones y matriz de roles.
- B4 (atajos de teclado), B5 (clientes frecuentes) y C2–C5 del plan original.
- Dependencias nuevas, commits o pushes.

## 5. Requisitos

### 5.1 Fase A — confiabilidad

- **A1:** el total mostrado en Capturar suma todas las cantidades seleccionadas usando el precio conocido de cada producto, aunque el filtro o la búsqueda lo oculten. Es el mismo conjunto que envía `Registrar y cobrar`.
- **A2:** el panel del pedido lista todas las líneas seleccionadas (no solo las visibles con el filtro) y se elimina la nota de “artículos fuera del filtro”.
- **A3:** la búsqueda de productos ofrece botón para limpiar, un indicador sutil mientras llegan resultados del debounce y un mensaje vacío que cita el texto buscado cuando no hay coincidencias.
- **A4:** la cancelación de un pedido conserva la misma solicitud para reintento ante fallo, igual que el cobro y el registro.

### 5.2 Fase B — operación

- **B1:** Cobrar incluye búsqueda por folio o cliente, selector de orden (hora de entrega, folio, total) y contadores por grupo; los grupos se conservan (*Por cobrar*, *Pagados*).
- **B2:** cada pedido de Cobrar se puede expandir para ver sus productos (cantidad, nombre y subtotal) antes de cobrar o cancelar, con estado vacío honesto si el contrato no trae ítems.
- **B3:** Corte permite consultar otra fecha con un selector (el endpoint ya acepta `?fecha=`), muestra la fecha consultada y ofrece volver a hoy; el error de consulta se informa sin perder el corte visible.

### 5.3 Fase C — pulido

- **C1:** el catálogo muestra la imagen del producto cuando existe, reutilizando `ImagenProducto` (con su respaldo actual ante error); los productos sin imagen conservan su presentación actual.

### 5.4 Funcionalidad conservada y responsividad

- Se conservan búsqueda con debounce, filtro por categoría, cantidades, registro de mostrador, cobro, cancelación y corte.
- Sin desbordes en 360–430, 600–900 y ≥ 1200 px en las tres pestañas.

### 5.5 Banda azul de pestañas en todos los roles (ampliación aprobada el 07/12/2026)

- Las pestañas de los módulos internos usan el mismo fondo azul del encabezado de Caja (`TemaCafeteria.azulCaja`) con etiquetas blancas e indicador naranja, como en la referencia visual del usuario.
- Se aplica a `Administración` (TabBar), a `Pedidos`/`Mis pedidos` (píldoras En curso/Historial) y se conserva en `Caja` (ya lo tiene en su encabezado).
- La banda se centraliza en `PestanasAzules`; no cambia la navegación ni las pestañas existentes, solo su presentación.
- Los paneles sin pestañas (por ejemplo Cocina) no se modifican.

## 6. Historias de usuario y tareas

| ID | Como… quiero… para… | Tareas | Estado |
|---|---|---|---|
| **HU-01** | cajero, que el total y el pedido coincidan aunque filtre el catálogo, para cobrar sin errores | A1 total desde todas las cantidades. A2 panel con todas las líneas. A3 búsqueda con limpiar e indicador. A4 reintento en cancelación. | Verificada |
| **HU-02** | cajero, que Cobrar y Corte se puedan consultar con precisión, para decidir con datos completos | B1 búsqueda y orden en Cobrar. B2 detalle expandible. B3 corte por fecha. | Verificada |
| **HU-03** | cajero, que el catálogo identifique cada producto de un vistazo, para elegir más rápido | C1 imagen del producto con respaldo. | Verificada |
| **HU-04** | equipo, que las mejoras queden probadas y sin regresiones, para cerrar el sprint con evidencia | T4.1 pruebas widget nuevas. T4.2 `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`. T4.3 reporte y autorización de cierre. | Verificada |
| **HU-05** | usuario de cualquier rol, que las pestañas tengan la misma franja azul del módulo Caja, para reconocerlas de un vistazo | D1 banda compartida `PestanasAzules`. D2 Administración con la TabBar sobre la banda. D3 píldoras de Pedidos/Historial sobre la banda con indicador naranja. | Verificada |

## 7. Criterios de aceptación

- Con un producto seleccionado y luego oculto por búsqueda o categoría, el total sigue incluyendo su importe y la línea sigue en el pedido.
- La búsqueda de productos se puede limpiar y muestra indicador y mensaje vacío adecuados.
- Cobrar filtra por folio/cliente, ordena y conserva los grupos; el detalle expandido muestra los ítems reales del pedido.
- Corte consulta la fecha elegida y puede volver a hoy conservando el corte visible si falla.
- La imagen del producto se muestra solo si existe, con respaldo ante error.
- Las pestañas de Administración, Caja y Pedidos comparten la franja azul con etiquetas blancas e indicador naranja.
- Sin desbordes en 360, 430, 600, 900 y 1200 px en las tres pestañas.
- `dart format .`, `flutter analyze`, `flutter test` y `flutter build web` en verde.
- Ninguna tarea figura verificada sin su prueba ejecutada.

## 8. Pruebas y verificación

- **Frontend:** pruebas widget de total con producto oculto, línea persistente, limpiar búsqueda, búsqueda/orden de Cobrar, detalle expandido, apertura del selector de fecha del Corte e imagen del producto; prueba de anchos de referencia en las tres pestañas.
- **Comandos:** `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`.
- **Backend:** sin cambios de código; no se ejecuta.

## 9. Seguridad

- La autorización sigue verificándose en el backend; el rediseño no altera permisos.
- No se exponen secretos, tokens ni stack traces; mensajes de error en español.
