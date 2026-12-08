package com.cafeitsh.backend.service;

import com.cafeitsh.backend.exception.ExcepcionNegocio;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

@Component
public class ClienteOpenRouter {

    private static final Logger bitacora = LoggerFactory.getLogger(ClienteOpenRouter.class);
    private static final int ESPERA_POR_DEFECTO_SEGUNDOS = 5;
    private static final int ESPERA_MAXIMA_SEGUNDOS = 30;

    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;
    private final String apiKey;
    private final String baseUrl;
    private final String modelo;
    private final int timeoutSegundos;
    private final int maxTokens;

    public ClienteOpenRouter(
            ObjectMapper objectMapper,
            @Value("${openrouter.api-key:}") String apiKey,
            @Value("${openrouter.base-url:https://openrouter.ai/api/v1}") String baseUrl,
            @Value("${openrouter.modelo:google/gemma-4-26b-a4b-it:free}") String modelo,
            @Value("${openrouter.timeout-segundos:30}") int timeoutSegundos,
            @Value("${openrouter.max-tokens:1500}") int maxTokens) {
        this.objectMapper = objectMapper;
        this.apiKey = apiKey == null ? "" : apiKey.trim();
        this.baseUrl = baseUrl == null ? "https://openrouter.ai/api/v1" : baseUrl.trim();
        this.modelo = modelo == null || modelo.isBlank() ? "google/gemma-4-26b-a4b-it:free" : modelo.trim();
        this.timeoutSegundos = Math.max(5, timeoutSegundos);
        this.maxTokens = Math.max(200, maxTokens);
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(this.timeoutSegundos))
                .build();
    }

    public String generarRespuesta(String sistema, List<Map<String, String>> mensajes) {
        if (apiKey.isBlank()) {
            throw new ExcepcionNegocio(
                    "El asistente IA no está configurado. Define OPENROUTER_API_KEY en el entorno del backend.", 503);
        }

        List<Map<String, String>> mensajesCompletos = new ArrayList<>();
        mensajesCompletos.add(Map.of("role", "system", "content", sistema));
        mensajesCompletos.addAll(mensajes);

        Map<String, Object> cuerpo = Map.of(
                "model", modelo,
                "messages", mensajesCompletos,
                "temperature", 0.2,
                "max_tokens", maxTokens);

        try {
            String json = objectMapper.writeValueAsString(cuerpo);
            HttpRequest solicitud = crearSolicitud(json);
            HttpResponse<String> respuesta = httpClient.send(solicitud, HttpResponse.BodyHandlers.ofString());
            if (respuesta.statusCode() == 429) {
                int espera = esperaAntesDeReintentar(respuesta);
                bitacora.warn(
                        "OpenRouter 429. modelo={}, esperaSegundos={}, retryAfter={}, xRateLimitLimit={}, "
                                + "xRateLimitRemaining={}, xRateLimitReset={}, cuerpo={}",
                        modelo, espera, cabecera(respuesta, "Retry-After"),
                        cabecera(respuesta, "X-RateLimit-Limit"),
                        cabecera(respuesta, "X-RateLimit-Remaining"),
                        cabecera(respuesta, "X-RateLimit-Reset"),
                        recortar(respuesta.body(), 300));
                esperar(espera);
                respuesta = httpClient.send(crearSolicitud(json), HttpResponse.BodyHandlers.ofString());
            }
            String contenido = interpretarRespuesta(respuesta, true);
            if (contenido == null) {
                esperarReintento();
                HttpResponse<String> segundoIntento = httpClient.send(
                        crearSolicitud(json), HttpResponse.BodyHandlers.ofString());
                contenido = interpretarRespuesta(segundoIntento, false);
            }
            if (contenido == null || contenido.isBlank()) {
                throw new ExcepcionNegocio(
                        "El asistente IA no devolvió contenido. Intenta nuevamente en unos segundos.", 502);
            }
            return contenido;
        } catch (ExcepcionNegocio e) {
            throw e;
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new ExcepcionNegocio("La solicitud al asistente IA fue interrumpida.", 503);
        } catch (IOException e) {
            bitacora.warn("No se pudo contactar OpenRouter: {}", e.getMessage());
            throw new ExcepcionNegocio("No se pudo contactar al servicio de IA. Intenta nuevamente.", 503);
        } catch (Exception e) {
            bitacora.warn("Error inesperado al consultar OpenRouter", e);
            throw new ExcepcionNegocio("No se pudo obtener respuesta del asistente IA.", 503);
        }
    }

    private HttpRequest crearSolicitud(String json) {
        return HttpRequest.newBuilder()
                .uri(URI.create(baseUrl.replaceAll("/$", "") + "/chat/completions"))
                .timeout(Duration.ofSeconds(timeoutSegundos))
                .header("Authorization", "Bearer " + apiKey)
                .header("Content-Type", "application/json")
                .header("Accept", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(json))
                .build();
    }

    private String interpretarRespuesta(HttpResponse<String> respuesta, boolean permiteReintento) {
        int codigo = respuesta.statusCode();
        String cuerpo = respuesta.body() == null ? "" : respuesta.body();
        if (codigo >= 200 && codigo < 300) {
            try {
                JsonNode raiz = objectMapper.readTree(cuerpo);
                JsonNode eleccion = raiz.path("choices").path(0);
                String finishReason = eleccion.path("finish_reason").asText("");
                String contenido = extraerContenido(eleccion.path("message").path("content"));
                if (contenido != null && !contenido.isBlank()) {
                    return contenido.trim();
                }
                if (fuePorLimiteTokens(raiz, eleccion, finishReason)) {
                    bitacora.warn(
                            "OpenRouter sin contenido por límite de tokens. modelo={}, finish_reason={}, usage={}",
                            raiz.path("model").asText(modelo),
                            finishReason,
                            raiz.path("usage").toString());
                    throw new ExcepcionNegocio(
                            "El asistente IA agotó el límite de tokens antes de responder. Intenta con una pregunta más corta.",
                            502);
                }
                bitacora.warn(
                        "OpenRouter respondió sin contenido. modelo={}, finish_reason={}, id={}, permiteReintento={}",
                        raiz.path("model").asText(modelo),
                        finishReason,
                        raiz.path("id").asText(""),
                        permiteReintento);
                return permiteReintento ? null : "";
            } catch (ExcepcionNegocio e) {
                throw e;
            } catch (Exception e) {
                throw new ExcepcionNegocio("La respuesta del asistente IA no tuvo el formato esperado.", 502);
            }
        }

        String mensajeProveedor = extraerMensajeError(cuerpo);
        if (codigo == 401 || codigo == 403) {
            throw new ExcepcionNegocio("La clave de OpenRouter no es válida o no tiene permisos.", 502);
        }
        if (codigo == 402) {
            throw new ExcepcionNegocio("OpenRouter rechazó la solicitud por créditos o límites de la cuenta.", 502);
        }
        if (codigo == 429) {
            boolean limiteDeCuenta = respuesta.headers().firstValue("X-RateLimit-Limit").isPresent();
            bitacora.warn(
                    "OpenRouter 429 persistente. modelo={}, limiteDeCuenta={}, retryAfter={}, cuerpo={}",
                    modelo, limiteDeCuenta, cabecera(respuesta, "Retry-After"),
                    recortar(cuerpo, 300));
            if (limiteDeCuenta) {
                throw new ExcepcionNegocio(
                        "El asistente IA alcanzó el límite de solicitudes de modelos gratuitos de la cuenta. "
                                + "Intenta más tarde.",
                        503);
            }
            throw new ExcepcionNegocio(
                    "El modelo gratuito del asistente IA está saturado en este momento. "
                            + "Intenta de nuevo en unos segundos.",
                    503);
        }
        if (codigo >= 500) {
            throw new ExcepcionNegocio("El servicio de IA no está disponible temporalmente.", 503);
        }
        if (mensajeProveedor != null && !mensajeProveedor.isBlank()) {
            throw new ExcepcionNegocio("OpenRouter rechazó la solicitud: " + mensajeProveedor, 502);
        }
        throw new ExcepcionNegocio("No se pudo obtener respuesta del asistente IA.", 502);
    }

    private String extraerContenido(JsonNode contenido) {
        if (contenido == null || contenido.isMissingNode() || contenido.isNull()) {
            return null;
        }
        if (contenido.isTextual()) {
            return contenido.asText();
        }
        if (contenido.isArray()) {
            StringBuilder texto = new StringBuilder();
            for (JsonNode parte : contenido) {
                JsonNode valor = parte.path("text");
                if (valor.isTextual()) {
                    texto.append(valor.asText());
                }
            }
            return texto.isEmpty() ? null : texto.toString();
        }
        return null;
    }

    private boolean fuePorLimiteTokens(JsonNode raiz, JsonNode eleccion, String finishReason) {
        if ("length".equalsIgnoreCase(finishReason)) {
            return true;
        }
        JsonNode usage = raiz.path("usage");
        int completion = usage.path("completion_tokens").asInt(0);
        int reasoning = usage.path("completion_tokens_details").path("reasoning_tokens").asInt(0);
        boolean tieneRazonamiento = !eleccion.path("message").path("reasoning").isMissingNode()
                || !eleccion.path("message").path("reasoning_content").isMissingNode();
        return completion > 0 && reasoning >= completion && tieneRazonamiento;
    }

    private int esperaAntesDeReintentar(HttpResponse<String> respuesta) {
        String retryAfter = respuesta.headers().firstValue("Retry-After").orElse(null);
        if (retryAfter != null) {
            try {
                int segundos = Integer.parseInt(retryAfter.trim());
                return Math.min(ESPERA_MAXIMA_SEGUNDOS, Math.max(2, segundos));
            } catch (NumberFormatException ignorada) {
                // Retry-After puede venir como fecha HTTP; se usa la espera por defecto.
            }
        }
        return ESPERA_POR_DEFECTO_SEGUNDOS;
    }

    private void esperar(int segundos) throws InterruptedException {
        Thread.sleep(segundos * 1000L);
    }

    private String cabecera(HttpResponse<?> respuesta, String nombre) {
        return respuesta.headers().firstValue(nombre).orElse("-");
    }

    private String recortar(String texto, int maximo) {
        if (texto == null) {
            return "";
        }
        String limpio = texto.replaceAll("\\s+", " ").trim();
        return limpio.length() <= maximo ? limpio : limpio.substring(0, maximo) + "...";
    }

    private void esperarReintento() throws InterruptedException {
        Thread.sleep(600);
    }

    private String extraerMensajeError(String cuerpo) {
        try {
            JsonNode raiz = objectMapper.readTree(cuerpo);
            JsonNode mensaje = raiz.path("error").path("message");
            if (mensaje.isTextual()) {
                String texto = mensaje.asText().trim();
                return texto.length() > 180 ? texto.substring(0, 180) : texto;
            }
        } catch (Exception ignorada) {
            return null;
        }
        return null;
    }
}
