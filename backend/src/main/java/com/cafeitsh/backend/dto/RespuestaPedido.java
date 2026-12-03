package com.cafeitsh.backend.dto;

import com.cafeitsh.backend.entity.EstadoPedido;
import com.cafeitsh.backend.entity.MetodoPagoPreferido;
import com.cafeitsh.backend.entity.TipoPedido;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

public record RespuestaPedido(
        Long id,
        EstadoPedido estado,
        TipoPedido tipo,
        LocalDateTime fechaHoraEntrega,
        MetodoPagoPreferido metodoPagoPreferido,
        BigDecimal total,
        RespuestaClientePedido cliente,
        String clienteNombre,
        List<RespuestaItemPedido> items,
        LocalDateTime creadoEn,
        LocalDateTime actualizadoEn,
        boolean archivado,
        RespuestaPago pago,
        RespuestaCancelacionPedido cancelacion
) {
}
