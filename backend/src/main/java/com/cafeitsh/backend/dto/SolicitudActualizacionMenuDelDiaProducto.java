package com.cafeitsh.backend.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;

public record SolicitudActualizacionMenuDelDiaProducto(
        @NotNull(message = "El precio es obligatorio")
        @DecimalMin(value = "0.00", message = "El precio no puede ser negativo")
        @Digits(integer = 8, fraction = 2, message = "El precio admite máximo 2 decimales")
        BigDecimal precio,

        @NotNull(message = "El campo especial es obligatorio")
        Boolean especial,

        @NotNull(message = "El campo disponible es obligatorio")
        Boolean disponible
) {
}
