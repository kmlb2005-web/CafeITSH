# Especificación 011 — Disposición por rol (cliente móvil / internos escritorio)

- **Estado:** aprobada por el usuario el 01/12/2026.
- **Prevalencia:** sustituye a `specs/007-ui-redesign/spec.md` y a `docs/DESIGN.md` §4 (Navegación) en la regla de alternancia por ancho para toda la UI; en lo demás prevalecen `specs/009-operacion-por-rol/spec.md` y los documentos vigentes salvo lo indicado aquí.
- **Alcance:** exclusivamente frontend Flutter (`frontend/`). No se modifican backend, API, base de datos, autenticación ni reglas de negocio.

## 1. Objetivo

Aplicar una disposición fija por rol, sin excepción en la interfaz operativa:

- **CLIENTE:** interfaz siempre **móvil** (barra inferior, una columna, patrones de app móvil) incluso si la ventana del navegador es ancha.
- **ADMIN, CAJA, COCINA:** interfaz siempre **de escritorio** (rótulo de navegación lateral, barra lateral o rail, contenido en varias columnas cuando corresponda) incluso si la ventana es estrecha.

La regla **no** aplica a la **pantalla de bienvenida/login** mientras no se conozca el rol del usuario: se mantiene la disposición **responsiva por ancho** (umbral histórico 900 px) hasta iniciar sesión.

## 2. Regla de decisión

- Si `rol == CLIENTE` → modo **móvil**.
- Si `rol` es `ADMIN`, `CAJA` o `COCINA` → modo **escritorio**.
- Si no hay sesión o rol desconocido (p. ej. bienvenida) → modo según ancho: escritorio si `ancho >= 900 px`, móvil si no.

Esta decisión se aplica al **shell de navegación** (`NavegacionPrincipal`) y a los marcos de las pantallas empujadas del cliente.

## 3. Cliente en ventana ancha

Cuando el modo móvil aplica por rol pero la ventana es más ancha que el ancho de una app móvil, el contenido visible del cliente se **centra en una columna con ancho máximo aproximado de 480 px** y el fondo circundante conserva el color de fondo del sistema (`TemaCafeteria.fondo`). El objetivo es parecer una app móvil en el escritorio, sin ampliar rejillas a dos columnas como lo hacía la rama de escritorio previa para cliente.

Excepciones acordadas: pantallas **compartidas** (`Perfil`, `Mis pedidos` cuando la usa ADMIN) siguen usando el ancho disponible de su contenedor (modo escritorio para internas) y, si conservan bifurcaciones internas propias, esas adaptaciones **solo** son para evitar desbordes; la regla principal es la del shell/marcos.

## 4. Efectos en código (referencia)

- `frontend/lib/ui/modo_interfaz.dart` (nuevo): función/enum para el modo según rol.
- `frontend/lib/ui/pantallas/navegacion_principal.dart`: elección de `NavigationBar` vs `NavigationRail` por rol, no por ancho.
- Pantallas empujadas solo del cliente (`detalle`, `carrito`, `pago`, `estado`, `pedido listo`): envoltura con ancho máximo en marco de cliente.
- Tests `frontend/test/ui/rediseno_test.dart`: expectativas actualizadas (ADMIN/roles internos siempre rail; cliente siempre barra inferior). 

## 5. Pruebas y verificación

- `dart format .`, `flutter analyze`, `flutter test`, `flutter build web` y HTTP 200 en `:5173` tras cambios. Sin modificar backend.

## 6. Criterios de aceptación

- Con rol **CLIENTE**, independientemente del ancho de ventana en pruebas/widget test, se muestra `NavigationBar` y no `NavigationRail`; las pantallas del flujo de cliente no muestran la variante de escritorio de dos columnas en el resumen lateral.
- Con rol **ADMIN**, **CAJA** o **COCINA**, independientemente del ancho, se muestra `NavigationRail` y no `NavigationBar` en el shell.
- `PantallaBienvenida` mantiene su comportamiento responsivo por ancho existente.
