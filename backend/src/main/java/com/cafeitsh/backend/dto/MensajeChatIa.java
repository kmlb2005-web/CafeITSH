package com.cafeitsh.backend.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record MensajeChatIa(
        @NotBlank(message = "El rol es obligatorio")
        @Pattern(regexp = "usuario|asistente", message = "El rol debe ser usuario o asistente")
        String rol,
        @NotBlank(message = "El contenido es obligatorio")
        @Size(max = 2000, message = "El contenido no debe exceder 2000 caracteres")
        String contenido
) {
}
