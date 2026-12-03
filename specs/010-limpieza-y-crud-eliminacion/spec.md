# Especificación 010 — Limpieza física, eliminación ADMIN y cierre de preparación

- **Estado:** aprobada por el usuario (29/11/2026).
- **Sprint:** ampliación correctiva posterior a la 009.
- **Prevalencia:** sustituye a `specs/009-operacion-por-rol/spec.md`, `specs/menu/spec.md`, `specs/autenticacion-usuarios/spec.md` y `specs/cocina/spec.md` únicamente en los puntos explícitos de esta spec. Lo demás se rige por la 009 y las specs anteriores.
- **Fuentes relacionadas:** `.specify/memory/contitution.md`, `AGENTS.md`, `docs/AGENTS.md`, `specs/009-operacion-por-rol/spec.md`, `docs/endpoints-api.md`, `docs/bitacora-desarrollo.md`.

## 1. Objetivo

Reducir el volumen de datos de prueba de la base de datos, completar el CRUD ADMIN con eliminación física controlada y ajustar el texto del botón de cocina para que el cierre de preparación sea claro y el pedido quede listo para entrega con el aviso local vigente al cliente.

## 2. Decisiones aprobadas

- El borrado solicitado es **físico real**, no el borrado lógico de la ampliación 009.
- La limpieza inicial elimina pedidos, ítems, pagos, menús del día, relaciones de menú, productos, categorías y usuarios no protegidos.
- Se conservan exactamente las cuentas `admin@cafeitsh.mx`, `caja@cafeitsh.mx`, `cocina@cafeitsh.mx` y `cliente@cafeitsh.mx`; ninguna de ellas puede eliminarse desde la interfaz ni desde la API.
- ADMIN conserva alta, lectura, edición, activación/desactivación y ahora **eliminación** de categorías, productos y usuarios.
- En cocina, el botón `Marcar listo` pasa a llamarse **`Terminado`** y conserva la transición `EN_PREPARACION → LISTO`.
- No se crea el estado `TERMINADO`. Después de `Terminado`, el pedido queda `LISTO`, cocina ofrece `Marcar entregado`, CAJA lo ve en entregas y el cliente recibe el aviso local actual por sondeo.
- No se agregan notificaciones push, correo, WebSocket/SSE ni dependencias nuevas.

## 3. Alcance permitido

- Modificar `backend/`, `frontend/`, `docs/`, `AGENTS.md` y las specs relacionadas.
- Agregar tres endpoints `DELETE` protegidos por ADMIN.
- Agregar un procedimiento operativo de limpieza con respaldo previo; no se ejecutará como migración Flyway.
- Actualizar contratos, pantallas, repositorios, textos y pruebas.

## 4. Fuera de alcance

- `DROP`, `TRUNCATE`, borrado de volúmenes Docker, cambios en `database/.env` ni edición de migraciones aplicadas.
- Borrar las cuatro cuentas protegidas ni permitir que ADMIN borre su propia cuenta.
- Nuevos estados de pedido, saltos de estado, edición de pedidos ni cambio del mecanismo JWT.
- Notificación externa al cliente.
- Commits o pushes.

## 5. Reglas de eliminación individual

- `DELETE /api/categorias/{id}`: solo ADMIN; 404 si no existe; 409 si todavía tiene productos referenciados.
- `DELETE /api/productos/{id}`: solo ADMIN; 404 si no existe; 409 si aparece en ítems de pedido o en menús del día.
- `DELETE /api/usuarios/{id}`: solo ADMIN; 404 si no existe; 403 si es cuenta protegida o la propia cuenta autenticada; 409 si tiene pedidos, pagos o cancelaciones asociadas.
- Las eliminaciones se ejecutan en transacción y devuelven `204` sin cuerpo.
- La eliminación individual no sustituye a la limpieza inicial: si hay historial que depende de la fila, debe usarse el procedimiento de limpieza completo.

## 6. Procedimiento de limpieza inicial

- Respaldar `cafeitsh_db` antes de borrar y conservar el respaldo fuera del repositorio.
- Borrar en este orden: `pagos`, `pedido_items`, `pedidos`, `menu_del_dia_producto`, `menu_del_dia`, `productos`, `categorias`, usuarios cuyo correo no esté en la lista protegida.
- No tocar `flyway_schema_history`.
- Verificar después de la limpieza que las cuatro cuentas protegidas siguen existiendo y que las tablas operativas quedan vacías.
- Registrar en la bitácora la fecha, el respaldo y los conteos posteriores.

## 7. Frontend

- `PantallaAdministracion` muestra `Eliminar` en cada tarjeta de categoría, producto y usuario, con diálogo de confirmación.
- Las cuatro cuentas protegidas no muestran `Eliminar`; el backend también lo rechaza.
- `RepositorioAdministracion` expone `eliminarCategoria`, `eliminarProducto` y `eliminarUsuario`.
- `PantallaCocina` muestra `Iniciar preparación`, `Terminado` y `Marcar entregado` según el estado, sin cambiar los estados del pedido.

## 8. Seguridad

- La autorización sigue verificándose en el backend.
- ADMIN no cobra, cancela ni ejecuta transiciones; solo administra catálogos, cuentas y eliminación permitida.
- CAJA, COCINA y CLIENTE reciben 403 en los endpoints `DELETE`.

## 9. Pruebas

- Backend: éxito 204, 403, 404, 409 por dependencias, cuentas protegidas y autoborrado ADMIN.
- Frontend: confirmación y llamada `DELETE` en las tres tarjetas; cuenta protegida sin botón; texto `Terminado` y continuación a `Marcar entregado`.
- Verificación: `mvnw.cmd test`, `mvnw.cmd package`, `dart format .`, `flutter analyze`, `flutter test`, `flutter build web`, HTTP 200 en `:5173` y conteos de la limpieza.
