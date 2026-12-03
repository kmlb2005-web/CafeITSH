package com.cafeitsh.backend.dto;

import java.time.LocalDate;
import java.util.List;

public record RespuestaMenuDelDia(
        Long id,
        LocalDate fecha,
        boolean publicado,
        List<RespuestaProducto> productos
) {
}
