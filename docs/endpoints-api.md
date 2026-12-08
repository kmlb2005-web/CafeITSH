# Documentación de endpoints — API cafeITSH

Contrato del backend (Spring Boot, puerto `8081`) para el equipo de frontend. Cubre los **44 endpoints** declarados en controladores tras la ampliación 013 (06/12/2026): 43 en `controller/` más `GET /api/prueba`. Fuente de verdad: el código y las specs; `specs/010-limpieza-y-crud-eliminacion/spec.md` prevalece en borrado físico controlado, eliminación ADMIN y texto `Terminado`, y `specs/009-operacion-por-rol/spec.md` prevalece donde contradiga a specs anteriores. Decisión vigente: **ADMIN solo administra**, con eliminación física de catálogos y cuentas no protegidas; no cobra, no cancela y no ejecuta transiciones ni entregas.

## 1. Convenciones

- **Base URL:** `http://localhost:8081` (emulador Android: `http://10.0.2.2:8081`). Centralizar en un solo lugar del frontend.
- **Formato:** JSON (`Content-Type: application/json`), mensajes en español. Las rutas con cuerpo requieren ese `Content-Type`; si no, responden **415**.
- **Autenticación:** `Authorization: Bearer <token>`, obtenido en `POST /api/auth/login` (vigencia 480 minutos). Sin sesiones.
- **Fechas:** `LocalDateTime` ISO sin zona (`2026-11-29T13:30:00`) en `America/Mexico_City`. Fechas de menú, corte y parámetro `fecha`: `yyyy-MM-dd`.
- **Montos:** decimales con 2 posiciones.
- **Roles:** `ADMIN`, `CAJA`, `COCINA`, `CLIENTE`. La autorización se verifica en el backend; el frontend solo oculta pantallas.
- **Anticipación:** los pedidos anticipados exigen `entrega >= ahora + 10 minutos` (`cafeitsh.tiempo-preparacion-minutos: 10`), dentro de 08:00–20:00, con margen de cierre de 15 minutos y sin exigir alineación a franjas. El selector puede ofrecer sugerencias.
- **Menú del día:** si hay menú publicado para la fecha, el menú público y la creación de pedidos usan solo productos incluidos y disponibles en ese menú, con su precio y bandera `especial` del día. Si no hay menú publicado, se usa el catálogo general. Un menú publicado sin productos responde `200` con `productos: []`; `GET /api/menu/dia` sin menú publicado responde `404`.
- **Archivado:** CLIENTE, CAJA y COCINA solo ven pedidos no archivados. ADMIN puede consultar archivados con `?archivado=true|false`.
- **CORS:** orígenes en `cafeitsh.cors.origenes-permitidos` (hoy solo `localhost`). Métodos `GET, POST, PUT, DELETE, OPTIONS`; headers `Authorization` y `Content-Type`. Hay tres endpoints `DELETE`, todos solo ADMIN; no hay `PATCH`.

### Formato de error

```json
{ "mensaje": "Los datos enviados no son válidos", "timestamp": "2026-11-29T19:30:00Z", "campos": { "correo": "El correo no tiene un formato válido" } }
```

`campos` solo aparece en errores de validación. Códigos usados:

| Código | Significado |
|---|---|
| 400 | Datos inválidos o regla de horario/entrega incumplida |
| 401 | Sin token, token inválido o credenciales incorrectas |
| 403 | Rol insuficiente, pedido ajeno o intento de consultar archivados sin ser ADMIN |
| 404 | Recurso inexistente (incluye pedidos archivados para roles operativos) |
| 405 | Método HTTP no soportado para la ruta (p. ej. `GET /api/auth/login`) |
| 406 | Formato de respuesta no soportado (`Accept` distinto de JSON) |
| 409 | Conflicto de estado o duplicado |
| 415 | `Content-Type` distinto de `application/json` |
| 500 | Error interno (sin detalles) |

### Estados y tipos de pedido

`PENDIENTE → PAGADO → EN_PREPARACION → LISTO → ENTREGADO`, más `CANCELADO`. Sin saltos.

`tipo`: `ANTICIPADO` (CLIENTE, nace `PENDIENTE`) o `MOSTRADOR` (CAJA, nace `PAGADO`). El pago simulado del cliente no crea un nuevo estado: solo `PENDIENTE → PAGADO`.

## 2. Resumen por rol

| Grupo | Público | CLIENTE | CAJA | COCINA | ADMIN |
|---|:-:|:-:|:-:|:-:|:-:|
| `POST /api/auth/registro`, `POST /api/auth/login`, `GET /api/prueba` | ✔ | | | | |
| `GET /api/menu/categorias`, `GET /api/menu/productos`, `GET /api/menu/dia`, `GET /api/imagenes/productos/{id}` | ✔ | | | | |
| `GET /api/auth/me` | | ✔ | ✔ | ✔ | ✔ |
| `POST /api/pedidos`, `POST /api/pedidos/{id}/pago-simulado` | | ✔ dueño | | | |
| `GET /api/pedidos`, `GET /api/pedidos/{id}` | | propios | todos | todos | todos; `?archivado=true` solo ADMIN |
| `POST /api/caja/pedidos`, `POST /api/pedidos/{id}/pago`, `GET /api/caja/corte?fecha=` | | | ✔ | | |
| `POST /api/pedidos/{id}/cancelar` | | propio `PENDIENTE` | `PENDIENTE`/`PAGADO` | | |
| `GET /api/cocina/pedidos`, `POST .../en-preparacion`, `POST .../listo` | | | | ✔ | |
| `POST /api/pedidos/{id}/entregado` | | | ✔ | ✔ | |
| `/api/administracion/**`, `GET /api/menu/dia/{id}/productos`, `/api/usuarios`, `/api/categorias`, `/api/productos`, `POST /api/productos/{id}/imagen` | | | | | ✔ |
| `DELETE /api/categorias/{id}`, `DELETE /api/productos/{id}`, `DELETE /api/usuarios/{id}` | | | | | ✔ |

> ADMIN no aparece en cobro, cancelación, transiciones ni entregas. `GET /api/caja/**` exige `CAJA` y las rutas de administración, catálogos y usuarios —incluidos los `DELETE` de la spec 010— exigen `ADMIN` en `ConfiguracionSeguridad`.

## 3. Autenticación

### `POST /api/auth/registro` — público
Crea un usuario con rol `CLIENTE`. Entrada: `{ "nombre": "2–100 car.", "correo": "email, máx. 255", "contrasena": "mín. 8 car." }`. Salida **201**: `RespuestaUsuario`. Errores: 400, 409 correo duplicado, **405** si no es `POST`.

### `POST /api/auth/login` — público
Entrada: `{ "correo", "contrasena" }`. Salida **200**: `{ "token", "tipo": "Bearer", "usuario": RespuestaUsuario }`. Errores: 400, 401 (también para cuenta desactivada), **405** si no es `POST`.

### `GET /api/auth/me` — autenticado
Salida **200**: `RespuestaUsuario` del token.

### `GET /api/prueba` — público
Texto de verificación del backend. No usar en la app.

## 4. Menú público y búsqueda

### `GET /api/menu/categorias` — público
**200**: `[ { "id", "nombre" } ]`, solo categorías activas.

### `GET /api/menu/productos?categoria={id}&nombre={texto}` — público
Ambos parámetros son opcionales y combinables. `nombre` busca por subcadena sin distinguir mayúsculas; `categoria` filtra por id. Salida **200**: `[ RespuestaProducto ]` con precio vigente (precio del menú publicado si aplica), `activo`, `especial` y `disponible` del día. Errores: 400 si `categoria` no es numérica; 404 si la categoría no existe o está inactiva. Sin coincidencias responde `200` con lista vacía.

`RespuestaProducto = { "id", "nombre", "descripcion", "precio", "activo", "especial", "disponible", "imagen", "categoria": { "id", "nombre" } }`. `imagen` es el nombre del archivo subido o `null` si el producto no tiene imagen (la URL de servido se construye como `GET /api/imagenes/productos/{id}`).

### `GET /api/menu/dia?fecha=yyyy-MM-dd` — público
`fecha` opcional; por defecto hoy en `America/Mexico_City`. Salida **200**: `{ "id", "fecha", "publicado": true, "productos": [ RespuestaProducto ] }` con solo productos disponibles del día. Si el menú publicado existe pero no tiene productos, `productos: []`; si no hay menú publicado para esa fecha, **404** `Menú del día no encontrado` y el cliente debe usar el catálogo general.

## 5. Menú del día — solo ADMIN

| Método y ruta | Entrada | Salida | Errores |
|---|---|---|---|
| `POST /api/menu/dia` | `{ "fecha": "yyyy-MM-dd" }` | **201** `RespuestaMenuDelDia` (`publicado: false`, `productos: []`) | 400 validación, 409 fecha duplicada |
| `POST /api/menu/dia/{id}/publicar` | — | **200** `RespuestaMenuDelDia` | 404 |
| `POST /api/menu/dia/{id}/productos` | `{ "productoId", "precio" (>=0, 2 dec.), "especial"?, "disponible"? }` | **201** `RespuestaProducto` con precio/especial/disponible del día | 400 validación, 404 menú o producto, 409 producto ya registrado |
| `PUT /api/menu/dia/{id}/productos/{productoId}` | `{ "precio", "especial", "disponible" }` (obligatorios) | **200** `RespuestaProducto` | 400 validación, 404 menú o relación |
| `GET /api/menu/dia/{id}/productos` | — | **200** `[ RespuestaProducto ]`, incluye no disponibles | 404 |

El precio del menú no modifica el precio global del producto. Los pedidos capturan el precio vigente del menú cuando aplica; si no, usan el global.

## 6. Administración — solo ADMIN

### Categorías (`/api/categorias`)

| Método y ruta | Entrada | Salida | Errores |
|---|---|---|---|
| `GET /api/categorias` | — | **200** lista completa, incluye inactivas | |
| `POST /api/categorias` | `{ "nombre" (2–100) }` | **201** `RespuestaCategoria` | 400, 409 duplicado |
| `PUT /api/categorias/{id}` | `{ "nombre", "activa" }` | **200** `RespuestaCategoria` | 400, 404, 409 |
| `PUT /api/categorias/{id}/desactivar` | — | **200** `RespuestaCategoria` (borrado lógico, idempotente) | 404; 400 si tiene productos disponibles |
| `DELETE /api/categorias/{id}` | — | **204** sin cuerpo (borrado físico) | 403, 404, 409 si tiene productos |

### Productos (`/api/productos`)

| Método y ruta | Entrada | Salida | Errores |
|---|---|---|---|
| `GET /api/productos?nombre={texto}` | `nombre` opcional, subcadena sin distinción de mayúsculas | **200** lista completa, incluye inactivos/no disponibles | |
| `POST /api/productos` | `{ "nombre", "descripcion"?, "precio", "activo"?, "especial"?, "disponible"?, "categoriaId" }` | **201** `RespuestaProducto` | 400; `categoriaId` inexistente/inactiva en `campos` |
| `PUT /api/productos/{id}` | igual, con `activo`, `especial` y `disponible` | **200** `RespuestaProducto` | 400; `categoriaId` inexistente/inactiva en `campos`; 404 |
| `PUT /api/productos/{id}/desactivar` | — | **200** `RespuestaProducto` (borrado lógico) | 404 |
| `POST /api/productos/{id}/imagen` | `multipart/form-data`, campo `archivo` (`image/jpeg`, `image/png`, `image/webp`, `image/gif`; máx. **2 MB**) | **200** `RespuestaProducto` con `imagen`; reemplaza y borra el archivo anterior | 400 tipo/tamaño (mensaje en español), 403 rol distinto de ADMIN, 404 producto |
| `DELETE /api/productos/{id}` | — | **204** sin cuerpo (borrado físico; si tenía imagen, se borra también el archivo) | 403, 404, 409 si está en pedidos o en el menú del día |

`activo` controla existencia operativa; `disponible`, venta temporal; `especial` es la etiqueta del catálogo/día.

### Imágenes de producto

- **Subida (solo ADMIN):** `POST /api/productos/{id}/imagen` es el único endpoint que acepta `multipart/form-data` (el resto de la API exige JSON). El nombre almacenado se genera con `UUID` (el nombre original no se usa en la ruta). Los DTO de alta/edición **no** incluyen `imagen`: la imagen se sube en un paso aparte, después de crear o editar el producto.
- **Servido (público):** `GET /api/imagenes/productos/{id}` devuelve los bytes con su `Content-Type`. **200** con la imagen; **404** si el producto no existe o no tiene imagen. No requiere token para que el menú público la muestre. El directorio de almacenamiento es `cafeitsh.imagenes.directorio` (por defecto `imagenes/`, ignorado por Git).

### Usuarios (`/api/usuarios`)

| Método y ruta | Entrada | Salida | Errores |
|---|---|---|---|
| `GET /api/usuarios` | — | **200** `[ RespuestaUsuario ]` | |
| `POST /api/usuarios` | `{ "nombre", "correo", "contrasena" (mín. 8), "rol" }` | **201** `RespuestaUsuario` | 400, 409 correo duplicado |
| `PUT /api/usuarios/{id}` | `{ "nombre", "correo", "rol", "activo" }` | **200** `RespuestaUsuario` | 400, 404, 409; 400 si el ADMIN desactiva su propia cuenta; 403 si cambia el correo de una cuenta protegida |
| `DELETE /api/usuarios/{id}` | — | **204** sin cuerpo (borrado físico) | 403 si es propia o protegida; 404; 409 si tiene pedidos, cancelaciones o pagos |

El panel ADMIN ofrece alta/edición/desactivación y eliminación física de cuentas `CAJA` y `COCINA`. No elimina cuentas protegidas (`admin@cafeitsh.mx`, `caja@cafeitsh.mx`, `cocina@cafeitsh.mx`, `cliente@cafeitsh.mx`) ni su propia cuenta; `activo = false` sigue siendo el borrado lógico para desactivar.

### Resumen y archivo

#### `GET /api/administracion/resumen` — ADMIN
**200**: `{ "usuarios": 0, "productos": 0, "menuDelDia": 0, "pedidosArchivados": 0 }` (conteos reales). 403 para otros roles.

#### `GET /api/administracion/pedidos?archivado=true|false` — ADMIN
`archivado` opcional (por defecto `false`). **200**: `[ RespuestaPedido ]`. 403 para otros roles.

### Asistente IA (`/api/administracion/ia`)

#### `GET /api/administracion/ia/resumen?desde=yyyy-MM-dd&hasta=yyyy-MM-dd` — ADMIN
**200**: `RespuestaResumenIa` con agregados de ventas realizadas (`PAGADO`, `EN_PREPARACION`, `LISTO`, `ENTREGADO`, incluidos archivados), cancelados aparte, pendientes, ticket promedio, top de productos y horas pico. `desde`/`hasta` son opcionales. 403 para otros roles.

#### `POST /api/administracion/ia/chat` — ADMIN
Entrada: `{ "mensaje": "≤1200 car.", "historial": [ { "rol": "usuario|asistente", "contenido": "..." } ] }` (`historial` opcional, máx. 10). **200**: `{ "respuesta", "resumenContexto", "generadoEn" }`.
El asistente solo atiende preguntas con contexto de la app (spec 019). Si la pregunta es de otro tema, responde **200** con `respuesta` fija («Solo puedo responder preguntas con contexto de la app: ventas, pedidos, productos, cancelaciones, horarios y demás información del negocio de la Cafetería ITSH.»), `resumenContexto: null` y **sin** llamar al modelo. Errores: 400 mensaje inválido, 403, 502/503 si falla OpenRouter o falta la clave. Un **429** de OpenRouter se reintenta una vez con espera (`Retry-After`); si persiste, responde 503 con mensaje que distingue límite de la cuenta de saturación del proveedor.

## 7. Pedidos y pago del cliente

### Objeto `RespuestaPedido`

```json
{
  "id": 1,
  "estado": "PAGADO",
  "tipo": "ANTICIPADO",
  "fechaHoraEntrega": "2026-11-29T13:30:00",
  "metodoPagoPreferido": "EFECTIVO_EN_CAJA",
  "total": 45.00,
  "cliente": { "id": 7, "nombre": "…", "correo": "…" },
  "clienteNombre": "…",
  "items": [ { "productoId": 3, "nombreProducto": "…", "cantidad": 2, "precioUnitario": 22.50, "subtotal": 45.00 } ],
  "creadoEn": "2026-11-29T12:00:00",
  "actualizadoEn": "2026-11-29T12:05:00",
  "archivado": false,
  "pago": null,
  "cancelacion": null
}
```

`pago`: `{ "id", "metodoPago": "EFECTIVO|TRANSFERENCIA|SIMULADO", "monto", "fechaPago", "registradoPor", "referencia" }`. `cancelacion`: `{ "canceladoEn", "canceladoPor", "motivoCancelacion", "requiereReembolso", "reembolsoManualRegistrado", "observacionReembolso" }`.

### `POST /api/pedidos` — CLIENTE
Entrada: `{ "fechaHoraEntrega", "metodoPagoPreferido": "EFECTIVO_EN_CAJA|TRANSFERENCIA" (opcional), "items": [ { "productoId", "cantidad" (≥1) } ] }`. Salida **201**: `RespuestaPedido` en `PENDIENTE`, tipo `ANTICIPADO`, con precios vigentes y total calculado. Es inmutable.

Reglas: mismo día en `America/Mexico_City`; solicitud dentro de 08:00–20:00; entrega ≥ ahora + **10 min** y ≤ cierre − 15 min; sin alineación a franjas. Si hay menú publicado, los productos deben estar incluidos y disponibles en él. Errores: 400 (validación, horario, ventana, producto no disponible), 404 producto.

### `GET /api/pedidos?archivado=true|false` — autenticado
**200** `[ RespuestaPedido ]`. CLIENTE ve solo los suyos; CAJA y COCINA ven todos los no archivados; ADMIN puede pedir archivados. `archivado=true` con rol distinto de ADMIN responde **403**.

### `GET /api/pedidos/{id}?archivado=true|false` — autenticado
**200** `RespuestaPedido`. Errores: 403 si el CLIENTE no es dueño o si pide archivados sin ser ADMIN; 404 si no existe o está archivado para roles operativos.

### `POST /api/pedidos/{id}/pago-simulado` — CLIENTE dueño, sin cuerpo
Pago simulado del anticipado propio en `PENDIENTE`. Crea `Pago` con `metodoPago = SIMULADO`, `monto = total`, `referencia = SIMULADO-{id}` y `registradoPor = cliente`; el pedido pasa a `PAGADO` y es visible de inmediato en cocina y en el desglose `SIMULADO` del corte. Salida **200**: `RespuestaPedido`. Errores: 403 si no es CLIENTE, el pedido es ajeno o es `MOSTRADOR`; 404 si no existe o está archivado; 409 si no está `PENDIENTE`. No captura tarjetas ni datos bancarios; ante fallo de red se reintenta el mismo endpoint.

## 8. Caja — CAJA

### `POST /api/caja/pedidos` — pedido de mostrador
Entrada: `{ "clienteNombre"?: "≤100 car.", "items": [ { "productoId", "cantidad" (≥1) } ] }`. Salida **201**: `RespuestaPedido` con `tipo = MOSTRADOR`, estado `PAGADO`, `fechaHoraEntrega = ahora` en `America/Mexico_City`, sin anticipación, `clienteNombre` por defecto `Mostrador` y pago `EFECTIVO` con referencia `MOSTRADOR-{id}`. Precios vigentes y total calculados por el backend; sin montos manuales. Errores: 400 validación o sin ítems, 403 si no es CAJA, 404 producto.

### `POST /api/pedidos/{id}/pago` — cobro real
Entrada: `{ "metodoPago": "EFECTIVO|TRANSFERENCIA", "referencia"?: "≤100 car." }`. Salida **200**: `RespuestaPedido` en `PAGADO`. Errores: 400, 403, 404, 409 `Solo se puede registrar el pago de un pedido en estado PENDIENTE`. Nunca datos de tarjeta.

### `POST /api/pedidos/{id}/cancelar`
Entrada: `{ "motivoCancelacion": "obligatorio, ≤255", "requiereReembolso"?: bool, "reembolsoManualRegistrado"?: bool, "observacionReembolso"?: "≤255" }`. CAJA puede cancelar en `PENDIENTE` o `PAGADO`; el CLIENTE dueño solo en `PENDIENTE`. ADMIN no cancela. Salida **200**: `RespuestaPedido` en `CANCELADO`. Errores: 400, 403, 404, 409; para CLIENTE en otro estado, **403** `Solo puedes cancelar pedidos en estado PENDIENTE`.

### `GET /api/caja/corte?fecha=yyyy-MM-dd`
`fecha` opcional (por defecto hoy en `America/Mexico_City`). Salida **200**:

```json
{
  "fecha": "2026-11-29",
  "zonaHoraria": "America/Mexico_City",
  "totalCobrado": 120.00,
  "cantidadPagos": 5,
  "desglosePorMetodo": [
    { "metodoPago": "EFECTIVO", "cantidad": 2, "monto": 60.00 },
    { "metodoPago": "TRANSFERENCIA", "cantidad": 1, "monto": 30.00 },
    { "metodoPago": "SIMULADO", "cantidad": 2, "monto": 30.00 }
  ],
  "cancelados": { "cantidad": 1, "montoPagadoCancelado": 25.00 }
}
```

El desglose incluye siempre `EFECTIVO`, `TRANSFERENCIA` y `SIMULADO`, aunque tengan cero. Los pagos de pedidos cancelados no suman al total ni a `cantidadPagos`; solo se informan en `cancelados`.

## 9. Cocina — COCINA

| Método y ruta | Roles | Resultado |
|---|---|---|
| `GET /api/cocina/pedidos` | COCINA | **200** pedidos `PAGADO` (anticipados y de mostrador), ordenados por `fechaHoraEntrega` y `id`; incluye `tipo`, `clienteNombre`, `creadoEn` y `actualizadoEn` |
| `POST /api/pedidos/{id}/en-preparacion` | COCINA | **200** `PAGADO → EN_PREPARACION` |
| `POST /api/pedidos/{id}/listo` | COCINA | **200** `EN_PREPARACION → LISTO` |
| `POST /api/pedidos/{id}/entregado` | COCINA, CAJA | **200** `LISTO → ENTREGADO` |

Las transiciones no llevan cuerpo. El botón de la interfaz de cocina dice **`Terminado`** para `EN_PREPARACION → LISTO`, pero invoca `POST /api/pedidos/{id}/listo`: no existe el estado `TERMINADO` ni un endpoint nuevo. Errores: 403 rol no autorizado, 404 pedido inexistente/archivado, 409 `El pedido no está en el estado requerido para esta operación`. ADMIN no ejecuta transiciones ni entregas. No hay notificaciones push ni correo: el cliente sondea `GET /api/pedidos/{id}` y genera avisos solo en la aplicación.

## 10. Notas para el frontend

- Un 401 en cualquier endpoint protegido significa token vencido o ausente: volver al login. Mostrar `mensaje` y `campos`; 403/404/409 no deben cambiar de pantalla.
- ADMIN: resumen, catálogos, usuarios CAJA/COCINA, menú del día, pedidos archivados y eliminación física con confirmación; sin pantallas de cobro, cancelación, cocina ni flujo de cliente.
- CAJA: búsqueda/filtro del catálogo, captura de mostrador, cobro con reintento, cancelación, corte con `SIMULADO` y entregas desde `LISTO`.
- COCINA: tablero de `PAGADO` de ambos tipos, con retraso, orden por recolección, refresco/aviso de conexión y transiciones; el botón `Terminado` conserva `EN_PREPARACION → LISTO`.
- CLIENTE: `EFECTIVO_EN_CAJA` es solo la intención al crear; el pago simulado es el endpoint separado. Puede cancelar solo su pedido `PENDIENTE` y ver avisos locales cuando su pedido pasa a `LISTO` (sondeo cada 10 segundos mientras ve el seguimiento).
- Los archivados no se exponen a CLIENTE, CAJA ni COCINA. No hay edición ni borrado de pedidos.
- La validación en Flutter es comodidad; el backend repite todas las reglas y es la única fuente de autorización.
