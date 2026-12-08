# Especificación 019 — Restricción de temas del asistente IA

- **Estado:** aprobada por el usuario el 08/12/2026 (filtro determinista + prompt reforzado; spec nueva).
- **Sprint:** ampliación funcional sobre la spec 012 (asistente IA de ADMIN).
- **Prevalencia:** complementa `specs/012-agente-ia-admin/spec.md`; no cambia reglas de negocio operativas ni la matriz de roles de `specs/009-operacion-por-rol/spec.md`. Sigue vigente que el asistente solo lo puede invocar ADMIN.
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `specs/012-agente-ia-admin/spec.md`, `.specify/memory/contitution.md`.

## 1. Objetivo

Limitar el asistente IA de ADMIN a preguntas **con contexto de la app**: ventas, pedidos, productos, cancelaciones, horarios, usuarios y operación de la cafetería. Si la pregunta no tiene relación, el asistente debe decirlo con un mensaje claro en lugar de responder temas generales.

## 2. Decisiones aprobadas

- **Doble barrera:** filtro determinista en el backend **más** prompt de sistema reforzado. El filtro decide; el prompt cubre lo que el léxico no detecte (por ejemplo, una tarea creativa que incluya una palabra del negocio).
- **Mensaje fijo de rechazo**, mostrado como burbuja normal del asistente (no como error HTTP):
  > «Solo puedo responder preguntas con contexto de la app: ventas, pedidos, productos, cancelaciones, horarios y demás información del negocio de la Cafetería ITSH.»
- Si el filtro rechaza la pregunta, **no se llama a OpenRouter** ni se calcula el resumen agregado del pedido.
- Se conserva el comportamiento vigente para preguntas válidas: resumen agregado inyectado al prompt y respuesta del modelo.

## 3. Requisitos

### 3.1 Filtro determinista (`FiltroTemaAsistenteIa`)

- Normaliza el texto: minúsculas y sin acentos (`Normalizer` NFD).
- Acepta la pregunta si contiene al menos una palabra del dominio de la cafetería usando un léxico de raíces (prefijos de 4 o más letras, p. ej. `vent`, `pedid`, `product`, `cancel`, `ingres`, `horar`) y palabras exactas para términos cortos o ambiguos (`caja`, `menu`, `top`, `hoy`, `mes`, `día`).
- Acepta saludos y frases de ayuda cortas («hola», «gracias», «¿qué puedes hacer?», «¿quién eres?»).
- **Seguimiento conversacional:** si el mensaje actual no tiene tema pero es corto (máximo 6 palabras), lo acepta cuando el historial reciente (últimas 4 entradas de rol `usuario`) sí trata del negocio; así funciona «¿y eso por qué?» después de una respuesta de ventas.
- **Tema ajeno evidente:** rechaza aunque mencione el negocio cuando la petición es claramente de otra tarea (poema, chiste, cuento, ensayo, traducción, programa/código, algoritmo, capital, presidente, fútbol, partido).

### 3.2 Servicio

- `ServicioAsistenteIaAdmin.conversar` valida el rol ADMIN y el mensaje como hoy; después aplica el filtro.
- Si la pregunta está fuera de tema, devuelve `RespuestaChatIa` con el mensaje fijo, `resumenContexto` nulo y `generadoEn` con la fecha y hora actual de `America/Mexico_City`.

### 3.3 Prompt

- El prompt de sistema declara el alcance permitido y ordena rechazar con el mismo mensaje fijo cualquier pregunta ajena, sin aportar la respuesta general ni resolver tareas generales (poemas, código, traducciones, cultura general).

## 4. Fuera de alcance

- Cambiar el modelo, el proveedor OpenRouter, los endpoints o los DTO existentes.
- Persistencia de historial de chat en base de datos.
- Clasificación por LLM (segunda llamada): el filtro es determinista.
- Garantizar al 100 % que el modelo no divague: el prompt es una barrera secundaria, no una validación de la respuesta.

## 5. Criterios de aceptación

- Una pregunta sin contexto de la app devuelve el mensaje fijo y **no** invoca a OpenRouter.
- Preguntas del negocio (ventas, productos, cancelaciones, horarios, pedidos, resumen) siguen funcionando igual que antes.
- El rechazo llega al frontend como respuesta normal del chat (HTTP 200), sin requerir cambios en el widget.
- Solo ADMIN puede invocar el chat (sin cambios).
- Pruebas unitarias del filtro, del servicio y del controlador en verde; `mvnw.cmd test` y `mvnw.cmd package` ejecutados.

## 6. Pruebas

- `FiltroTemaAsistenteIaTests`: acepta preguntas del negocio con acentos y mayúsculas, seguimientos con historial del negocio; rechaza cultura general, tareas creativas, cálculos genéricos y seguimientos tras una conversación ajena.
- `ServicioAsistenteIaAdminTests`: fuera de tema devuelve el mensaje fijo con `resumenContexto` nulo y `verifyNoInteractions(clienteOpenRouter)`.
- `ControladorAsistenteIaAdminTests`: el chat fuera de tema responde 200 con el mensaje fijo.
