package com.cafeitsh.backend.dto;

import java.math.BigDecimal;

public record RespuestaProductoVendidoIa(
        String nombre,
        long cantidadVendida,
        BigDecimal montoVendido
) {
}
