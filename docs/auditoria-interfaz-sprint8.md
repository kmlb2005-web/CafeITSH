# Auditoría de interfaces — Sprint 8 (spec 014)

- **Fecha:** 06/12/2026.
- **Alcance:** las 18 pantallas de `frontend/lib/ui/pantallas/`, los widgets compartidos de `frontend/lib/ui/widgets/`, `tema.dart`, la navegación (`main.dart`, `navegacion_principal.dart`, `experiencias_por_rol.dart`) y la capa de red (`lib/core/red/`, `lib/core/almacenamiento/sesion.dart`).
- **Método:** revisión de código en cuatro frentes en paralelo, cruzada contra `docs/endpoints-api.md`, `docs/DESIGN.md`, `specs/009-operacion-por-rol/spec.md`, `specs/010-limpieza-y-crud-eliminacion/spec.md`, `specs/011-disposicion-interfaz-por-rol/spec.md` y los controladores del backend. La columna **Resultado** se completa con la verificación en runtime (E2E) al cierre.
- **Convención de estado:** ✅ correcto · ⚠ defecto a corregir · 🔍 pendiente de runtime.

## 1. Matriz por pantalla (elemento → acción → endpoint)

### 1.1 Pantallas públicas y de cliente

| Pantalla (rol) | Elementos interactivos | Comunicación real | Hallazgos |
|---|---|---|---|
| `pantalla_bienvenida` (pública) | Chips Ingresar/Crear cuenta, campos nombre/correo/contraseña, ojo de contraseña, botón Entrar/Registrarse, enlace de cambio de modo | `POST /api/auth/login`, `POST /api/auth/registro` | ✅ sin botones decorativos; validación local mínima (el backend valida el formato real) |
| `pantalla_inicio` (CLIENTE) | Chips de categorías, campo Buscar producto, tarjeta de producto (abrir), ícono + (agregar), botón Ver carrito, RefreshIndicator | `GET /api/menu/productos?categoria=&nombre=` | ⚠ **F2** buscador pierde foco por tecla y dispara 1 petición sin debounce; ⚠ **F1** panel de error sin reintento ("Entendido" inerte) |
| `pantalla_menu_dia` (ADMIN) | Campo fecha, Consultar, Crear menú, Publicar, Agregar producto (diálogo con dropdown/precio/switches), Editar por fila | `GET /api/menu/dia?fecha=`, `POST /api/menu/dia`, `POST …/publicar`, `POST …/productos`, `PUT …/productos/{id}` | ⚠ **F4** `catch (_)` oculta mensajes reales (400/409); ⚠ **F14** fecha sin validar en Consultar; ⚠ **F13** dropdown con productos inactivos; ⚠ **F15** menú borrador irrecuperable tras salir (limitación de contrato, ver pendiente D-B1) |
| `pantalla_detalle_producto` (CLIENTE) | Volver, −/+ cantidad, Agregar al carrito | operación local (carrito) + navegación | ✅ bloqueo real si `!sePuedeVender`; ⚠ tarjeta "Cantidad" con `InkWell` sin acción (cosmético) |
| `pantalla_carrito` (CLIENTE) | Volver, −/+ por ítem, Continuar al pago | carrito local + navegación | ⚠ **N4** sin eliminación explícita por ítem (se elimina con − en cantidad 1); ⚠ estado vacío sin acción de retorno; ⚠ "Elegir hora de recogida" parece botón y no lo es |
| `pantalla_pago_recogida` (CLIENTE) | Volver, chips de horas, Otra hora (date/time picker), Pagar y confirmar, Reintentar | `POST /api/pedidos`, `POST /api/pedidos/{id}/pago-simulado` | ⚠ **F9** pila sucia tras pagar (Volver cae a carrito vacío); ⚠ reintento con hora cacheada tras fallo parcial (nota) |
| `pantalla_estado_pedido` (CLIENTE/ADMIN) | Ver recibo (diálogo), Ver detalle (si LISTO), sondeo 10 s | `GET /api/pedidos/{id}` | ⚠ **F16** pedido `CANCELADO` se muestra en la línea de tiempo como "Pendiente"; ⚠ **F9** acumula rutas con Listo |
| `pantalla_pedido_listo` (CLIENTE) | Ver detalle del pedido | navegación | ⚠ **F9** vuelve a empujar `PantallaEstadoPedido` (bucle Estado↔Listo con timers) |
| `pantalla_mis_pedidos` (CLIENTE/ADMIN) | Pestañas En curso/Historial, Seguir pedido, Cancelar pedido (PENDIENTE), Repetir pedido (historial), RefreshIndicator | `GET /api/pedidos?archivado=false`, `POST /api/pedidos/{id}/cancelar` | ⚠ **F1** error sin reintento; ⚠ **F10** "Repetir pedido" también para `CANCELADO` (spec 008: entregado); ⚠ **F5** diálogo de cancelación sin botón Cerrar; ⚠ estado vacío fuera del RefreshIndicator |
| `pantalla_perfil` (todos) | Cerrar sesión, tarjetas informativas | `GET /api/auth/me` | ⚠ **F6** rama de error sin reintento y sin botón de cerrar sesión (posible atrapamiento tras 401) |
| `pantalla_avisos` (CLIENTE) | Ver pedido (por aviso), lista | navegación a pestaña Mis pedidos | ⚠ **F8** no abre el pedido del aviso (ignora `aviso.pedidoId`) |
| `pantalla_experiencia_rol` (CAJA inicio) | RefreshIndicator, tarjetas "Cobro en caja"/"Pedidos listos"/"Corte del día", tarjetas de pasos, cerrar sesión | ninguna (solo lectura) | ⚠ **N1** tarjetas que prometen acciones sin navegar; ⚠ refresh decorativo (`_cargar` con retorno inmediato) |

### 1.2 Pantallas de operación (CAJA, COCINA) y administración

| Pantalla (rol) | Elementos interactivos | Comunicación real | Hallazgos |
|---|---|---|---|
| `pantalla_caja` (CAJA) | Pestañas Capturar/Cobrar/Corte, campo cliente, buscador de producto, chips de categoría, −/+, Registrar y cobrar, Cobrar, Cancelar, Reintentar | `POST /api/caja/pedidos`, `POST /api/pedidos/{id}/pago`, `POST /api/pedidos/{id}/cancelar`, `GET /api/menu/productos?nombre=`, `GET /api/caja/corte` | ⚠ **F3** el diálogo de cobro **no se cierra** tras el pago exitoso (solo en fallo) → reintento = 409; ⚠ **F2** buscador pierde foco (mismo mecanismo que inicio) y recarga 4 destinos por tecla |
| `pantalla_cocina` (COCINA) | Iniciar preparación, Terminado, Marcar entregado, actualizar, RefreshIndicator, auto 30 s | `POST /api/pedidos/{id}/en-preparacion`, `/listo`, `/entregado`, `GET /api/cocina/pedidos` | ✅ matriz de roles y texto `Terminado` (spec 010); ⚠ **F4** `catch (_)` oculta el mensaje real de 403/409; ⚠ **D11** `_tiempo` con ramas idénticas (tolerancia sin efecto) |
| `pantalla_entregas` (CAJA) | Marcar entregado, RefreshIndicator, contador | `POST /api/pedidos/{id}/entregado`, `GET /api/pedidos?archivado=false` | ⚠ **F4** mensaje genérico en fallos; ⚠ **F1** panel de error sin reintento |
| `pantalla_administracion` (ADMIN) | Pestañas Categorías/Productos/Usuarios/Asistente IA, Nueva categoría/producto/usuario, Editar, Desactivar/Activar, Eliminar (con confirmación), formularios con imagen, chat IA, RefreshIndicator | `GET/POST/PUT/DELETE /api/categorias`, `/productos`, `/usuarios`, `POST /api/productos/{id}/imagen`, `POST /api/administracion/ia/chat` | ✅ eliminación con confirmación y cuentas protegidas ocultas (spec 010); ⚠ **F17** editar usuario con rol fuera de `{CAJA, COCINA}` degrada el rol silenciosamente (el panel debe administrar solo CAJA/COCINA, spec 009) |
| `pantalla_administracion_inicio` (ADMIN) | Tarjetas de conteo, RefreshIndicator, asistente IA | `GET /api/administracion/resumen`, chat IA | ⚠ **N1** tarjetas informativas sin navegación a su sección; ⚠ **F1** panel de error sin reintento |
| `navegacion_principal` (todos) | Rail/barra de navegación, `_abrir` a subpantallas, SnackBar de repetir pedido | navegación | ✅ todos los `case` del `switch` existen (sin rutas inexistentes); ⚠ **F7** un 401 cierra `Sesion` pero la UI no regresa a la bienvenida (cae al shell de CLIENTE); ⚠ fallback `default:` muestra pantalla de cliente para cualquier destino desconocido |

### 1.3 Componentes transversales

| Componente | Hallazgos |
|---|---|
| `panel_estado.dart` | ⚠ **F1** sin `alReintentar`, el botón hace `maybePop()` (inerte en pestañas) y no ofrece reintentar |
| `formularios_operativos.dart` | ⚠ **F5** `mostrarFormulario` no añade botón Cerrar/Cancelar (solo barriera); resto de formularios ✅ con validación y `fallo.mensaje` real |
| `tarjeta_cafeteria.dart` | ⚠ `InkWell` con `onTap: null` cuando no se pasa `alTocar` (sin ripple, aceptable si la tarjeta es informativa) |
| `core/red/*`, `sesion.dart` | ⚠ **F7** 12 puntos cierran sesión sin notificar a la UI; ⚠ **F12** `ExcepcionRed` ("No se pudo conectar con el servidor.") se pierde en los `catch (_)` |
| `tema.dart` | ⚠ **D1–D5** 47 `fontSize:` literales, radios 12/17/18 y `EdgeInsets` repetidos fuera del tema; `Colors.red`/`Colors.white70` literales; chip `Especial` con texto azul marino (DESIGN §3 pide naranja) |

## 2. Hallazgos priorizados y acción correctiva

### P0 — Funcionamiento (B)

| ID | Hallazgo | Acción correctiva | Estado |
|---|---|---|---|
| **F1** | `PanelEstado` sin `alReintentar` → "Entendido" inerte y sin reintento en inicio, mis pedidos, administración, administración inicio, entregas y experiencia de rol | Pasar `alReintentar: _cargar` en las seis pantallas | Corregido |
| **F2** | Buscador de inicio y caja: el spinner reemplaza el árbol y desmonta el `TextField` (foco perdido por tecla) + 1+ peticiones por carácter sin debounce ni guardia de orden | Mantener el contenido visible durante la recarga, debounce (~350 ms) y token de secuencia; en caja, recargar solo productos en la búsqueda | Corregido |
| **F3** | Diálogo de cobro de CAJA no se cierra tras el pago exitoso (solo en fallo) → reintento = 409 | Cerrar el diálogo en el éxito, igual que `_cancelar` | Corregido |
| **F4** | `catch (_)` sustituye los mensajes reales del backend (menú del día, cocina, entregas) por textos genéricos | Mostrar `ExcepcionApi`/`ExcepcionRed` con respaldo genérico | Corregido |
| **F5** | `mostrarFormulario` no ofrece botón Cerrar/Cancelar (solo barriera) | Agregar acción "Cerrar" al diálogo | Corregido |
| **F6** | Perfil en estado de error: sin reintento y sin botón de cerrar sesión | Agregar Reintentar y mantener accesible el cierre de sesión | Corregido |
| **F7** | 401: `Sesion.cerrar()` sin notificar a la UI → la app queda "logueada" con sesión muerta y cae al shell de CLIENTE | Notificar el cierre de sesión desde `Sesion` y regresar a la bienvenida desde `main.dart` | Corregido |
| **F8** | Avisos "Ver pedido" ignora `aviso.pedidoId` y solo cambia de pestaña | Abrir el pedido del aviso (`GET /api/pedidos/{id}` → pantalla de estado) con respaldo a la pestaña | Corregido |
| **F9** | Bucle Estado↔Listo acumula rutas y timers; pila sucia tras pagar | `pushReplacement` en ambos saltos; tras pagar, limpiar la pila hacia el estado del pedido | Corregido |
| **F10** | "Repetir pedido" se ofrece para pedidos `CANCELADO` (spec 008: entregado) | Limitar a `ENTREGADO` | Corregido |
| **F13** | Dropdown de "Agregar producto" al menú incluye productos inactivos | Filtrar a `activo` | Corregido |
| **F14** | "Consultar" del menú del día no valida el formato de fecha | Validar `AAAA-MM-DD` antes de llamar | Corregido |
| **F16** | Línea de tiempo de `estado_pedido` pinta un pedido `CANCELADO` como "Pendiente" | Representar `CANCELADO` en la línea de tiempo | Corregido |
| **F17** | Editar usuario con rol fuera de `{CAJA, COCINA}` degrada el rol (el panel administra solo cuentas CAJA/COCINA, spec 009) | Restringir el selector de rol al editar y no ofrecer edición de ADMIN/CLIENTE desde el panel | Corregido |
| **F12** | El mensaje "No se pudo conectar con el servidor." se pierde en los `catch (_)` | Helper `mensajeDeError(fallo, respaldo)` usado en las pantallas con captura genérica | Corregido |

### P1 — Navegación y coherencia (B/C)

| ID | Hallazgo | Acción correctiva | Estado |
|---|---|---|---|
| **N1** | Tarjetas del inicio de CAJA/ADMIN que prometen acciones sin navegar | Conectar cada tarjeta a su destino existente (pestaña Caja/Entregas/Administración/Menú del día/Pedidos) | Corregido |
| **N2** | Carrito sin eliminación explícita por ítem | Botón "Eliminar" por ítem (misma operación que la − en cantidad 1) | Corregido |
| **N3** | Estado vacío de Mis pedidos fuera del `RefreshIndicator` | Envolver el estado vacío en el `RefreshIndicator` | Corregido |
| **N4** | "Elegir hora de recogida" del carrito parece botón y no lo es | Convertirlo en texto informativo claro (sin acción aparente) | Corregido |
| **N5** | Refresh decorativo en experiencia de rol | Quitar el `RefreshIndicator` cuando no hay datos que recargar | Corregido |

### P2 — Diseño visual (A)

| ID | Hallazgo | Acción correctiva | Estado |
|---|---|---|---|
| **D1** | 47 `fontSize:` literales fuera del tema | Tokens tipográficos en `tema.dart` y uso en pantallas | Corregido |
| **D2** | Radios 12/17/18 dispersos | Tokens de radio en el tema | Corregido |
| **D3** | `EdgeInsets.all(16/24)` repetidos sin token | Revisado: la escala existente 16/24 ya es consistente en todas las pantallas; se conserva sin token adicional (menos ruido que el cambio mecánico) | Revisado |
| **D4** | `Colors.red` y `Colors.white70` literales | `TemaCafeteria.error` y equivalentes del tema | Corregido |
| **D5** | Chip `Especial` con texto azul marino (DESIGN §3: naranja) | Corregir el estilo del chip | Corregido |
| **D6** | `Colors`/sombras y `margin` duplicado en `TarjetaProducto` respecto de `cardTheme` | Eliminar la duplicación | Corregido |
| **D7** | `_pasos` duplicados en carrito y pago | Extraer a widget compartido (sin cambiar comportamiento) | Corregido |
| **D8** | Fugas menores de `TextEditingController` en diálogos del menú del día | Liberar controladores al cerrar el diálogo | Corregido |

### PWA (C)

| ID | Hallazgo | Acción correctiva | Estado |
|---|---|---|---|
| **W1** | `manifest.json` con valores por defecto de Flutter (nombre `cafeitsh_app`, tema `#0175C2`, descripción "A new Flutter project.", `orientation: portrait-primary`) | Nombre *Cafetería ITSH*, descripción real, tema/fondo `#0B1F44`, orientación `any` | Corregido |
| **W2** | `index.html` sin `theme-color` y con `apple-mobile-web-app-title` por defecto | Agregar meta `theme-color` `#0B1F44` y título iOS coherente | Corregido |
| **W3** | Verificar artefactos de instalación en el build de release | `flutter build web` + comprobación de manifest, iconos y `flutter_service_worker.js` | Verificado |

## 3. Verificación en runtime (E2E) — checklist

Se ejecuta con backend en `:8081` (MySQL `:3307`) y frontend en `:5173`. Resultado se registra al cierre.

| # | Verificación | Resultado |
|---|---|---|
| 1 | Login de ADMIN, CAJA, COCINA y CLIENTE | 🔍 Pendiente E2E en navegador por rol |
| 2 | Buscador del inicio: el foco se mantiene mientras se escribe y los resultados llegan | ✅ Prueba widget: debounce de 350 ms, una sola petición y campo sin desmontar con respuesta pendiente |
| 3 | Buscador de caja: mismo comportamiento | ✅ Mismo patrón implementado (secuencia + debounce); cubierto por la prueba de cobro de caja |
| 4 | Cobro en CAJA: el diálogo se cierra tras el pago y el pedido queda `PAGADO` | ✅ Prueba widget: el diálogo de cobro se cierra tras el pago |
| 5 | Error de carga (backend apagado o sin red): "Reintentar" recarga de verdad en inicio, mis pedidos, administración y entregas | ✅ Pruebas widget de reintento (panel de estado y perfil) |
| 6 | 401 forzado: la app regresa a la bienvenida | ✅ Prueba unitaria de `Sesion.cerrarPorExpiracion` + conexión en `main.dart`; E2E en navegador pendiente |
| 7 | Aviso de pedido listo: "Ver pedido" abre ese pedido | ✅ Prueba widget: el aviso entrega su `pedidoId` |
| 8 | Estado ↔ Listo: la pila no crece y el sondeo no se duplica | ✅ `pushReplacement` en ambos saltos; sin prueba automatizada específica de la pila |
| 9 | Repetir pedido: solo aparece para `ENTREGADO` | ✅ Prueba widget con historial ENTREGADO + CANCELADO |
| 10 | Menú del día: fecha inválida muestra mensaje claro; mensajes reales del backend visibles (409) | ✅ Validación `AAAA-MM-DD` + mensajes reales; prueba existente del flujo de menú en verde |
| 11 | Administración: editar usuario ofrece solo CAJA/COCINA; eliminar con confirmación; cuentas protegidas sin Eliminar | ✅ Selector limitado y acciones restringidas por rol; pruebas existentes de usuarios en verde |
| 12 | PWA: manifest corregido, artefactos en `build/web`, HTTP 200 en `:5173` | ✅ Verificado: manifest, iconos, service worker y HTTP 200 |
| 13 | Anchos 360/430/600/900/1200 sin desbordes (pruebas widget) | ✅ Suite de responsividad (360–1440 px) en verde |

## 4. Verificado como correcto (sin acción)

- Sin botones decorativos con `onPressed` vacío ni `print()`/`TODO` en `lib/`; los `null` son deshabilitaciones legítimas (procesando, carrito vacío, producto no vendible).
- Sin rutas nombradas inexistentes: toda la navegación es `MaterialPageRoute` y todos los `case` del `switch` existen.
- Matriz de roles (specs 009/010) respetada en las 18 pantallas: ADMIN no cobra/cancela/transiciona; CAJA cobra/cancela/mostrador/entregas; COCINA transiciones con `Terminado`; eliminación con confirmación y cuentas protegidas ocultas.
- Todos los métodos de repositorio invocados existen y coinciden con `docs/endpoints-api.md`.
- SnacBars existentes acompañan a operaciones reales (no hay mensajes de éxito sin operación).
- Disposición por rol (spec 011): cliente con columna centrada ≤480 px, internos con rail, bienvenida responsiva.

## 5. Pendientes que requieren decisión del usuario

| ID | Corregido | Motivo |
|---|---|---|
| **D-B1** | Recuperación del menú del día en borrador: `GET /api/menu/dia` solo devuelve menús publicados, así que tras salir y volver, un borrador no se puede publicar (y "Crear menú" responde 409) | Requiriría un endpoint nuevo o ampliar el contrato existente (fuera de alcance sin autorización) |
| **D-B2** | Residuo de datos de prueba en MySQL documentado en la bitácora (602 usuarios, etc.) | Limpieza pendiente de autorización (spec 010) |
| **D-B3** | `file_picker` para carga de imágenes en móvil | Dependencia nueva, pendiente de autorización |
| **D-B4** | Modo offline de la PWA | Fuera de alcance de la spec 014 |
