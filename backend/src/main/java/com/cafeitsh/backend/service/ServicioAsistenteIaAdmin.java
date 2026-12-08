package com.cafeitsh.backend.service;

import com.cafeitsh.backend.dto.MensajeChatIa;
import com.cafeitsh.backend.dto.RespuestaChatIa;
import com.cafeitsh.backend.dto.RespuestaResumenIa;
import com.cafeitsh.backend.dto.SolicitudChatIa;
import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.UsuarioRepository;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.databind.ObjectMapper;

@Service
public class ServicioAsistenteIaAdmin {

    /** Respuesta fija cuando la pregunta no tiene contexto de la app (spec 019). */
    public static final String MENSAJE_FUERA_DE_TEMA =
            "Solo puedo responder preguntas con contexto de la app: ventas, pedidos, productos, "
                    + "cancelaciones, horarios y demás información del negocio de la Cafetería ITSH.";

    private static final ZoneId ZONA_MEXICO = ZoneId.of("America/Mexico_City");
    private static final DateTimeFormatter FORMATO_FECHA_HORA = DateTimeFormatter.ISO_LOCAL_DATE_TIME;

    private final ServicioAnaliticaIa analiticaIa;
    private final ClienteOpenRouter clienteOpenRouter;
    private final UsuarioRepository usuarios;
    private final ObjectMapper objectMapper;
    private final FiltroTemaAsistenteIa filtroTema;
    private final int maxHistorial;
    private final int maxCaracteresMensaje;

    public ServicioAsistenteIaAdmin(
            ServicioAnaliticaIa analiticaIa,
            ClienteOpenRouter clienteOpenRouter,
            UsuarioRepository usuarios,
            ObjectMapper objectMapper,
            FiltroTemaAsistenteIa filtroTema,
            @Value("${openrouter.max-historial:10}") int maxHistorial,
            @Value("${openrouter.max-caracteres-mensaje:1200}") int maxCaracteresMensaje) {
        this.analiticaIa = analiticaIa;
        this.clienteOpenRouter = clienteOpenRouter;
        this.usuarios = usuarios;
        this.objectMapper = objectMapper;
        this.filtroTema = filtroTema;
        this.maxHistorial = Math.max(0, maxHistorial);
        this.maxCaracteresMensaje = Math.max(200, maxCaracteresMensaje);
    }

    @Transactional(readOnly = true)
    public RespuestaResumenIa obtenerResumen(String correo, LocalDate desde, LocalDate hasta) {
        validarAdmin(correo);
        return analiticaIa.obtenerResumen(desde, hasta);
    }

    @Transactional(readOnly = true)
    public RespuestaChatIa conversar(String correo, SolicitudChatIa solicitud) {
        validarAdmin(correo);
        if (solicitud == null || solicitud.mensaje() == null || solicitud.mensaje().isBlank()) {
            throw new ExcepcionNegocio("El mensaje es obligatorio.", 400);
        }
        String mensaje = solicitud.mensaje().trim();
        if (mensaje.length() > maxCaracteresMensaje) {
            throw new ExcepcionNegocio(
                    "El mensaje no debe exceder " + maxCaracteresMensaje + " caracteres.", 400);
        }
        if (!filtroTema.esDelNegocio(mensaje, solicitud.historial())) {
            return new RespuestaChatIa(
                    MENSAJE_FUERA_DE_TEMA,
                    null,
                    LocalDateTime.now(ZONA_MEXICO).format(FORMATO_FECHA_HORA));
        }

        RespuestaResumenIa resumen = analiticaIa.obtenerResumen(null, null);
        String sistema = construirPromptSistema(resumen);
        List<Map<String, String>> mensajes = construirMensajes(solicitud.historial(), mensaje);
        String respuesta = clienteOpenRouter.generarRespuesta(sistema, mensajes);

        return new RespuestaChatIa(
                respuesta,
                resumen,
                LocalDateTime.now(ZONA_MEXICO).format(FORMATO_FECHA_HORA));
    }

    private void validarAdmin(String correo) {
        Usuario usuario = usuarios.findByCorreo(correo)
                .orElseThrow(() -> new ExcepcionNegocio("Usuario no encontrado", 404));
        if (usuario.getRol() != Rol.ADMIN) {
            throw new ExcepcionNegocio("No tienes permisos para realizar esta acción", 403);
        }
    }

    private List<Map<String, String>> construirMensajes(List<MensajeChatIa> historial, String mensaje) {
        List<Map<String, String>> mensajes = new ArrayList<>();
        List<MensajeChatIa> historialSeguro = historial == null ? List.of() : historial;
        int inicio = Math.max(0, historialSeguro.size() - maxHistorial);
        for (MensajeChatIa item : historialSeguro.subList(inicio, historialSeguro.size())) {
            if (item == null || item.rol() == null || item.contenido() == null) {
                continue;
            }
            String rol = "asistente".equals(item.rol()) ? "assistant" : "user";
            String contenido = item.contenido().trim();
            if (contenido.isBlank()) {
                continue;
            }
            if (contenido.length() > 2000) {
                contenido = contenido.substring(0, 2000);
            }
            mensajes.add(Map.of("role", rol, "content", contenido));
        }
        mensajes.add(Map.of("role", "user", "content", mensaje));
        return mensajes;
    }

    private String construirPromptSistema(RespuestaResumenIa resumen) {
        String contexto;
        try {
            contexto = objectMapper.writeValueAsString(resumen);
        } catch (Exception e) {
            contexto = "{}";
        }
        return "Eres el asistente de negocio de Cafetería ITSH para el rol ADMIN. "
                + "Tu alcance está limitado al contexto de la aplicación: ventas, pedidos, productos, "
                + "cancelaciones, horarios, usuarios y operación de la cafetería. "
                + "Solo respondes preguntas sobre ese contexto; si la pregunta es de otro tema, responde exactamente: \""
                + MENSAJE_FUERA_DE_TEMA + "\", sin agregar nada más. "
                + "No resuelvas tareas generales (poemas, código, traducciones, cultura general) aunque mencionen "
                + "una palabra del negocio. "
                + "Responde en español, de forma clara y breve. "
                + "Usa únicamente los datos agregados proporcionados por el backend; no inventes cifras. "
                + "Si falta un dato, indícalo explícitamente. "
                + "No menciones ni solicites información personal de clientes, correos, IDs internos ni secretos. "
                + "No ejecutes ni propongas ejecutar acciones de escritura automáticas; solo da sugerencias. "
                + "Reglas de negocio: ventas realizadas = estados PAGADO, EN_PREPARACION, LISTO, ENTREGADO; "
                + "CANCELADO se reporta aparte y nunca se suma a ventas; PENDIENTE no es venta cerrada; "
                + "la analítica incluye pedidos archivados y no archivados. "
                + "Contexto agregado JSON: " + contexto;
    }
}
