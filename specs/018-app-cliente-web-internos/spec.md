# Especificación 018 — App para el CLIENTE y web para los roles internos

- **Estado:** aprobada por el usuario el 07/12/2026 (plan presentado en el chat; implementación autorizada con «implementa los cambios»).
- **Sprint:** Sprint 11 — *App del cliente y panel web interno*.
- **Prevalencia:** no altera reglas de negocio ni la matriz de roles de `specs/009-operacion-por-rol/spec.md`. Mantiene la disposición por rol de `specs/011-disposicion-interfaz-por-rol/spec.md`: CLIENTE ve interfaz móvil y ADMIN/CAJA/COCINA interfaz de escritorio. La regla nueva es de **plataforma de acceso**, no de permisos: el backend sigue siendo la autoridad de autorización.
- **Alcance:** exclusivamente frontend Flutter (`frontend/`), configuración de compilación Android y documentación. Sin cambios en backend, API, base de datos, autenticación ni reglas de negocio.

## 1. Objetivo

Separar la experiencia por plataforma con un solo proyecto Flutter:

- **CLIENTE:** usa la app instalable de Android (APK) y, como respaldo, la PWA instalable.
- **ADMIN, CAJA y COCINA:** usan la web interna del panel.
- Cada plataforma rechaza, con un mensaje claro, los roles que no le corresponden.

## 2. Decisiones aprobadas

1. El artefacto del cliente es **APK Android + PWA**; la web interna se conserva para el personal.
2. **Acceso estricto por plataforma:** la app del cliente solo admite CLIENTE y el panel web solo admite ADMIN, CAJA y COCINA.
3. **Un solo proyecto Flutter** con builds distintos; no se duplica el código en dos aplicaciones.
4. La app Android usa **orientación vertical fija**.

## 3. Modo de aplicación

Se define en tiempo de compilación con `--dart-define=MODO_APP=cliente|panel`:

| Build | Comando | Modo por defecto |
|---|---|---|
| APK del cliente | `flutter build apk` | `cliente` (plataforma nativa) |
| PWA del cliente | `flutter build web --dart-define=MODO_APP=cliente` | `cliente` (explícito) |
| Panel interno | `flutter build web --dart-define=MODO_APP=panel` | `panel` (web sin define) |

Sin `MODO_APP`, la web se comporta como panel y la app nativa como cliente, de modo que el uso actual de desarrollo no cambia.

## 4. Matriz de acceso

| Modo | Roles permitidos | Roles rechazados |
|---|---|---|
| `cliente` | CLIENTE | ADMIN, CAJA, COCINA |
| `panel` | ADMIN, CAJA, COCINA | CLIENTE |

La validación se ejecuta **después de un login correcto y antes de abrir el shell**. Si el rol no corresponde, se cierra la sesión local y se muestra el mensaje de rechazo; el token del backend no se conserva.

## 5. Requisitos

### 5.1 Modo de aplicación
- `frontend/lib/config/modo_aplicacion.dart`: enum `ModoAplicacion { cliente, panel }` y resolución por `MODO_APP`, `kIsWeb` y plataforma.

### 5.2 Regla de acceso
- `frontend/lib/core/acceso/acceso_por_plataforma.dart`: `puedeEntrar(rol, modo)` y `mensajeRechazo(modo)`.
- Rol nulo o desconocido se trata como CLIENTE (comportamiento vigente de `ExperienciasPorRol.normalizar`).

### 5.3 Bienvenida
- `frontend/lib/ui/pantallas/pantalla_bienvenida.dart` recibe un `modo` opcional (por defecto el actual) para poder probarse.
- En modo `panel` se oculta el registro de cuentas: los usuarios internos los da de alta ADMIN.
- En modo `cliente` se mantiene el registro de alumnos y docentes.

### 5.4 URL de la API por plataforma
- `frontend/lib/config/configuracion_api.dart`:
  - `--dart-define=API_BASE_URL=...` siempre gana.
  - Web: `http://localhost:8081`.
  - Emulador Android: `http://10.0.2.2:8081`.
  - Resto: `http://localhost:8081`.
- Dispositivo físico: `--dart-define=API_BASE_URL=http://IP_LOCAL:8081`.

### 5.5 Android
- Permiso `INTERNET` en el manifest principal (hoy solo está en debug).
- Etiqueta visible `Cafetería ITSH`.
- `android:screenOrientation="portrait"` en la actividad principal.
- HTTP en claro permitido en debug y, **de forma temporal**, en release para el backend local (red privada); se retirará al desplegar con HTTPS.
- Sin cambios en `applicationId` ni en la firma (el APK de pruebas usa la firma debug).

### 5.6 PWA
- Se reutiliza el manifest web existente; la PWA del cliente es el build web con `MODO_APP=cliente` y el panel es el build con `MODO_APP=panel`.
- La PWA conserva `orientation: any` porque comparte manifest con el panel de escritorio; la orientación vertical fija aplica al APK.

## 6. Validaciones

- Si el login devuelve un rol no permitido para el modo, no se navega y se muestra el mensaje correspondiente.
- Los mensajes son distintos según el modo:
  - Cliente: «Esta app es para clientes. Si eres caja, cocina o administrador, usa la versión web del panel.»
  - Panel: «La versión web es para el personal de la cafetería. Si eres cliente, usa la app móvil.»
- La URL base nunca queda vacía.

## 7. Criterios de aceptación

1. En modo `cliente`, un login de ADMIN, CAJA o COCINA se rechaza, la sesión local queda cerrada y no se abre el shell.
2. En modo `cliente`, un login de CLIENTE entra normalmente.
3. En modo `panel`, un login de CLIENTE se rechaza y la sesión local queda cerrada.
4. En modo `panel`, ADMIN, CAJA y COCINA entran normalmente.
5. En modo `panel` no se muestra el registro de cuentas; en modo `cliente` sí.
6. La web por defecto (sin define) es `panel` y la app nativa por defecto es `cliente`.
7. En Android, la URL por defecto del emulador es `10.0.2.2:8081`; en web, `localhost:8081`; un `API_BASE_URL` explícito siempre gana.
8. El APK compila con orientación vertical fija y el permiso de Internet.
9. `dart format .`, `flutter analyze`, `flutter test`, ambos builds web y el APK pasan sin errores (o se documenta el bloqueo externo, como licencias del SDK).

## 8. Seguridad

- El bloqueo por plataforma es una medida de producto: no sustituye la autorización por rol del backend, que se mantiene intacta.
- No se almacena el token de un rol rechazado.
- En release se exige HTTPS; no se habilita tráfico en claro fuera de desarrollo.
- No se agregan secretos ni credenciales al repositorio.

## 9. Pruebas necesarias

- Matriz rol × modo en `frontend/test/core/acceso_por_plataforma_test.dart`.
- Resolución de la URL base en `frontend/test/config/configuracion_api_test.dart`.
- Widget tests de bienvenida en `frontend/test/ui/acceso_plataforma_test.dart`: rechazo cruzado, acceso correcto, sesión cerrada y registro visible/oculto.
- Pruebas existentes del frontend sin regresiones.

## 10. Fuera de alcance

- Backend, endpoints, contratos, migraciones, autenticación o reglas de pedidos.
- Separar el proyecto en dos aplicaciones o añadir dependencias nuevas.
- Firma de producción, iconos, splash, publicación en Play Store o despliegue real de los builds web.
- Persistencia de la sesión entre cierres de la app (el token sigue solo en memoria).
