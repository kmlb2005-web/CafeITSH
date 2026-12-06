package com.cafeitsh.backend.dto;

import java.math.BigDecimal;
import java.util.List;

public record RespuestaResumenIa(
        String fechaInicio,
        String fechaFin,
        String zonaHoraria,
        long pedidosConsideradosVenta,
        BigDecimal totalVentas,
        BigDecimal ticketPromedio,
        long pedidosCancelados,
        BigDecimal montoCancelado,
        long pedidosPendientes,
        List<RespuestaProductoVendidoIa> topProductos,
        List<RespuestaHoraPicoIa> horasPico,
        String nota
) {
}
