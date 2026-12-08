package com.cafeitsh.backend.service;

import com.cafeitsh.backend.dto.MensajeChatIa;
import java.text.Normalizer;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import org.springframework.stereotype.Component;

/**
 * Filtro determinista del alcance del asistente IA (spec 019): solo deja pasar
 * preguntas con contexto de la aplicación de la cafetería.
 *
 * <p>La normalización quita acentos y signos para comparar palabras sin
 * distinguir mayúsculas. El léxico usa raíces de cuatro o más letras para
 * cubrir plurales y conjugaciones (por ejemplo {@code vent} acepta «venta» y
 * «vendido»).</p>
 */
@Component
public class FiltroTemaAsistenteIa {

    /** Raíces de palabras propias del negocio (cada prefijo tiene 4+ letras). */
    private static final List<String> RAICES_NEGOCIO = List.of(
            "vent", "vend", "pedid", "product", "cancel", "ingres", "diner",
            "ticket", "promedi", "horar", "seman", "fech", "period", "compar",
            "tendenc", "resum", "estadistic", "report", "archiv", "pendient",
            "prepar", "entreg", "cobr", "preci", "categor", "cafeter", "bebid",
            "comid", "platill", "inventari", "client", "usuari", "administra",
            "sistem", "aplicac", "demand", "cociner", "gananc", "gast", "factur",
            "movimient");

    /** Palabras cortas o ambiguas que se comparan completas. */
    private static final Set<String> PALABRAS_EXACTAS = Set.of(
            "cafe", "cafes", "menu", "menus", "pan", "panes", "top", "hora",
            "horas", "caja", "cajas", "cajero", "cajera", "rol", "roles", "app",
            "ia", "listo", "listos", "estado", "estados", "orden", "ordenes",
            "pago", "pagos", "paga", "pagas", "pagado", "pagados", "pagaron",
            "pague", "turno", "turnos", "corte", "cortes", "cierre", "stock",
            "postre", "postres", "negocio", "hola", "buenas", "buenos", "tarde",
            "tardes", "noches", "gracias", "ayuda");

    /** Frases de cortesía o ayuda que también son parte del contexto de la app. */
    private static final List<String> FRASES_CONOCIDAS = List.of(
            "que puedes hacer", "quien eres", "como funcionas", "que sabes hacer");

    /** Peticiones claramente ajenas que se rechazan aunque nombren el negocio. */
    private static final Set<String> TEMAS_AJENOS = Set.of(
            "poema", "poemas", "chiste", "chistes", "cuento", "cuentos", "ensayo",
            "traduce", "traduccion", "traducir", "programa", "programar", "codigo",
            "algoritmo", "capital", "presidente", "futbol", "partido");

    private static final int MAXIMO_MENSAJES_HISTORIAL = 4;
    private static final int MAXIMO_PALABRAS_SEGUIMIENTO = 6;

    /** Evalúa el mensaje sin historial. */
    public boolean esDelNegocio(String mensaje) {
        String normalizado = normalizar(mensaje);
        return !tieneTemaAjeno(normalizado) && tieneTemaDelNegocio(normalizado);
    }

    /**
     * Evalúa el mensaje con el historial: un seguimiento corto se acepta si la
     * conversación reciente del usuario ya trataba del negocio.
     */
    public boolean esDelNegocio(String mensaje, List<MensajeChatIa> historial) {
        String normalizado = normalizar(mensaje);
        if (tieneTemaAjeno(normalizado)) {
            return false;
        }
        if (tieneTemaDelNegocio(normalizado)) {
            return true;
        }
        if (!esSeguimientoCorto(normalizado)) {
            return false;
        }
        return historialRecienteDelNegocio(historial);
    }

    private boolean historialRecienteDelNegocio(List<MensajeChatIa> historial) {
        if (historial == null || historial.isEmpty()) {
            return false;
        }
        int inicio = Math.max(0, historial.size() - MAXIMO_MENSAJES_HISTORIAL);
        for (MensajeChatIa item : historial.subList(inicio, historial.size())) {
            if (item == null || item.contenido() == null || !"usuario".equals(item.rol())) {
                continue;
            }
            if (tieneTemaDelNegocio(normalizar(item.contenido()))) {
                return true;
            }
        }
        return false;
    }

    private boolean esSeguimientoCorto(String normalizado) {
        return normalizado.split(" ").length <= MAXIMO_PALABRAS_SEGUIMIENTO;
    }

    private boolean tieneTemaDelNegocio(String normalizado) {
        if (normalizado.isBlank()) {
            return false;
        }
        for (String frase : FRASES_CONOCIDAS) {
            if (normalizado.contains(frase)) {
                return true;
            }
        }
        for (String palabra : normalizado.split(" ")) {
            if (PALABRAS_EXACTAS.contains(palabra)) {
                return true;
            }
            for (String raiz : RAICES_NEGOCIO) {
                if (palabra.startsWith(raiz)) {
                    return true;
                }
            }
        }
        return false;
    }

    private boolean tieneTemaAjeno(String normalizado) {
        for (String palabra : normalizado.split(" ")) {
            if (TEMAS_AJENOS.contains(palabra)) {
                return true;
            }
        }
        return false;
    }

    private String normalizar(String texto) {
        String sinAcentos = Normalizer.normalize(texto == null ? "" : texto, Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "")
                .toLowerCase(Locale.ROOT);
        return sinAcentos.replaceAll("[^a-z0-9]+", " ").trim();
    }
}
