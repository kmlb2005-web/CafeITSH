# Especificación del módulo frontend — Sprint 6

## Objetivo

Crear la aplicación móvil Flutter de la cafetería ITSH a partir de la guía
`Cafetería ITSH – Guía de pantallas de la app móvil` (12 páginas, archivo compartido
en Google Drive). La app debe consumir la API REST existente del backend y
reconstruir las pantallas con widgets propios, sin usar las capturas como fondo.

## Fuentes y decisiones aprobadas

- `specs/009-operacion-por-rol/spec.md` prevalece sobre este documento donde haya contradicción.
- Fuente visual: PDF de Google Drive compartido por el equipo. Los archivos
  locales `docs/pantallas-web.pdf` y `docs/pantallas-movil.pdf` están invertidos
  respecto a su nombre; no se usan como referencia principal.
- Autenticación: JWT propio del backend (`POST /api/auth/login`,
  `POST /api/auth/registro`, `GET /api/auth/me`). No se implementa Keycloak,
  OAuth 2.0 ni PKCE.
- Pago: el cliente crea el pedido con intención `EFECTIVO_EN_CAJA`; el cobro real
  lo registra caja. No se muestran tarjetas ni pasarela de pago.
- Funciones sin soporte en el backend se muestran deshabilitadas y no envían datos:
  búsqueda por texto, calificaciones, tiempos de preparación estimados, tamaños,
  extras, favoritos, promociones, IVA, notificaciones push, QR, avisos, carrera,
  métodos de pago y contadores de perfil.
- Sin dependencias nuevas. Se usa `dart:io HttpClient` y el SDK de Flutter.
- El token se conserva solo en memoria durante la sesión de la app. No se añade
  almacenamiento seguro sin autorización explícita.
- Idioma de código, mensajes y documentación: español.

## Alcance

Se implementan diez pantallas:

1. Bienvenida
2. Inicio
3. Detalle de producto
4. Carrito
5. Pago y recogida
6. Estado del pedido
7. Pedido listo
8. Mis pedidos
9. Avisos
10. Perfil

La navegación inferior contiene Inicio, Pedidos, Avisos y Perfil. El flujo
principal es Bienvenida → Inicio → Detalle de producto → Carrito → Pago y
recogida → Estado del pedido → Pedido listo.

## Reglas de negocio aplicadas en el cliente

- La hora de entrega se calcula en `America/Mexico_City`.
- Anticipación mínima: 15 minutos; cierre: 20:00 con margen de 15 minutos.
- No se exige alineación a franjas; el selector ofrece sugerencias, pero cualquier
  hora válida dentro del rango es aceptada.
- El pedido se crea en `PENDIENTE` y no se edita después.
- estados mostrados: `PENDIENTE`, `PAGADO`, `EN_PREPARACION`, `LISTO`,
  `ENTREGADO` y `CANCELADO`.
- El total del carrito es la suma de `precio * cantidad`, sin IVA.
- El estado del pedido se consulta por polling; no se simula push.

## Datos consumidos

| Pantalla | API real |
|---|---|
| Bienvenida | `POST /api/auth/registro`, `POST /api/auth/login` |
| Inicio | `GET /api/menu/categorias`, `GET /api/menu/productos?categoria={id}` |
| Detalle de producto | objeto del catálogo ya cargado |
| Carrito | estado local |
| Pago y recogida | `POST /api/pedidos` |
| Estado del pedido | `GET /api/pedidos/{id}` |
| Pedido listo | `GET /api/pedidos/{id}` |
| Mis pedidos | `GET /api/pedidos` |
| Avisos | sin backend; estado deshabilitado |
| Perfil | `GET /api/auth/me` |

La URL base se centraliza en `lib/config/configuracion_api.dart` y no se
escribe en cada pantalla.

## Validaciones

- Correo y contraseña obligatorios en login y registro.
- Registro solo crea usuarios `CLIENTE`.
- El carrito debe tener al menos un producto antes de continuar.
- La hora elegida debe ser válida según la ventana del backend; ante 400 se muestra
  el mensaje devuelto en `campos.fechaHoraEntrega`.
- Las peticiones autenticadas envían `Authorization: Bearer <token>`.
- Ante 401 se vuelve a Bienvenida; ante otros errores se muestra mensaje claro.

## Criterios de aceptación

- Las diez pantallas existen y son navegables.
- Los colores, jerarquía visual, botones, tarjetas y barra inferior siguen la guía.
- Las funciones deshabilitadas se ven pero no aceptan interacción ni envían datos.
- El flujo completo permite registrarse o iniciar sesión, explorar el menú, armar
  un carrito, crear un pedido en caja y consultar su estado.
- No se modifica el backend, la base de datos ni las migraciones.
- `flutter analyze`, `flutter test` y `dart format .` terminan sin errores.
- `flutter run -d chrome` abre la app y permite recorrer las pantallas.

## Seguridad

- No se guardan contraseñas en la app.
- El token no se escribe en disco ni en logs.
- La autorización real permanece en el backend.
- No se muestran errores internos ni stack traces al usuario.

## Pruebas

- Pruebas de widgets para Bienvenida, Inicio, Carrito, Avisos y navegación.
- Pruebas de validación de hora y de cálculo del total.
- Verificación manual de las diez pantallas con `flutter run -d chrome`.
