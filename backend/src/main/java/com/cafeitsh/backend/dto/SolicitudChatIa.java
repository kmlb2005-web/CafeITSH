package com.cafeitsh.backend.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.List;

public record SolicitudChatIa(
        @NotBlank(message = "El mensaje es obligatorio")
        @Size(max = 1200, message = "El mensaje no debe exceder 1200 caracteres")
        String mensaje,
        @Valid
        @Size(max = 10, message = "El historial no debe exceder 10 mensajes")
        List<MensajeChatIa> historial
) {
    public SolicitudChatIa {
        historial = historial == null ? List.of() : List.copyOf(historial);
    }
}
