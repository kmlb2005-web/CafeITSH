package com.cafeitsh.backend.service;

import com.cafeitsh.backend.dto.RespuestaHoraPicoIa;
import com.cafeitsh.backend.dto.RespuestaProductoVendidoIa;
import com.cafeitsh.backend.dto.RespuestaResumenIa;
import com.cafeitsh.backend.entity.EstadoPedido;
import com.cafeitsh.backend.repository.ConsultaAnaliticaIaRepository;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ServicioAnaliticaIa {

    private static final ZoneId ZONA_MEXICO = ZoneId.of("America/Mexico_City");
    private static final Set<EstadoPedido> ESTADOS_VENTA = EnumSet.of(
            EstadoPedido.PAGADO,
            EstadoPedido.EN_PREPARACION,
            EstadoPedido.LISTO,
            EstadoPedido.ENTREGADO);

    private final ConsultaAnaliticaIaRepository consultas;

    public ServicioAnaliticaIa(ConsultaAnaliticaIaRepository consultas) {
        this.consultas = consultas;
    }

    @Transactional(readOnly = true)
    public RespuestaResumenIa obtenerResumen(LocalDate desde, LocalDate hasta) {
        LocalDate hoy = LocalDate.now(ZONA_MEXICO);
        LocalDate finFecha = hasta == null ? hoy : hasta;
        LocalDate inicioFecha = desde == null ? finFecha.minusDays(29) : desde;
        if (inicioFecha.isAfter(finFecha)) {
            LocalDate temporal = inicioFecha;
            inicioFecha = finFecha;
            finFecha = temporal;
        }
        LocalDateTime inicio = inicioFecha.atStartOfDay();
        LocalDateTime fin = finFecha.plusDays(1).atStartOfDay();

        long pedidosVenta = consultas.contarPedidosPorEstadosYRango(ESTADOS_VENTA, inicio, fin);
        BigDecimal totalVentas = escalar(consultas.sumarTotalPorEstadosYRango(ESTADOS_VENTA, inicio, fin));
        BigDecimal ticketPromedio = pedidosVenta == 0
                ? BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP)
                : totalVentas.divide(BigDecimal.valueOf(pedidosVenta), 2, RoundingMode.HALF_UP);
        long pedidosCancelados = consultas.contarCanceladosPorRango(inicio, fin);
        BigDecimal montoCancelado = escalar(consultas.sumarMontoCanceladoPorRango(inicio, fin));
        long pedidosPendientes = consultas.contarPedidosPorEstadosYRango(
                EnumSet.of(EstadoPedido.PENDIENTE), inicio, fin);

        List<RespuestaProductoVendidoIa> topProductos = consultas.topProductosPorEstadosYRango(ESTADOS_VENTA, inicio, fin)
                .stream()
                .limit(5)
                .map(fila -> new RespuestaProductoVendidoIa(
                        String.valueOf(fila[0]),
                        ((Number) fila[1]).longValue(),
                        escalar((BigDecimal) fila[2])))
                .toList();

        List<RespuestaHoraPicoIa> horasPico = consultas.horasPicoPorEstadosYRango(ESTADOS_VENTA, inicio, fin)
                .stream()
                .limit(5)
                .map(fila -> new RespuestaHoraPicoIa(
                        ((Number) fila[0]).intValue(),
                        ((Number) fila[1]).longValue()))
                .toList();

        String nota = "Ventas realizadas incluyen estados PAGADO, EN_PREPARACION, LISTO y ENTREGADO; "
                + "incluyen pedidos archivados y no archivados; los cancelados se reportan aparte y no se suman a ventas.";

        return new RespuestaResumenIa(
                inicioFecha.toString(),
                finFecha.toString(),
                ZONA_MEXICO.getId(),
                pedidosVenta,
                totalVentas,
                ticketPromedio,
                pedidosCancelados,
                montoCancelado,
                pedidosPendientes,
                topProductos,
                horasPico,
                nota);
    }

    private BigDecimal escalar(BigDecimal valor) {
        if (valor == null) {
            return BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP);
        }
        return valor.setScale(2, RoundingMode.HALF_UP);
    }
}
