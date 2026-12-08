package com.cafeitsh.backend.dto;

import java.math.BigDecimal;

public record RespuestaProducto(
        Long id,
        String nombre,
        String descripcion,
        BigDecimal precio,
        boolean activo,
        boolean especial,
        boolean disponible,
        RespuestaCategoriaResumen categoria,
        /** Nombre del archivo de imagen subido (spec 013); null si no tiene. */
        String imagen
) {
}
