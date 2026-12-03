package com.cafeitsh.backend.dto;

import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;

public record SolicitudMenuDelDia(
        @NotNull(message = "La fecha es obligatoria")
        LocalDate fecha
) {
}
