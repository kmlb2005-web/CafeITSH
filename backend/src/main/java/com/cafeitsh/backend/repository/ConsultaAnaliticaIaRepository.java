package com.cafeitsh.backend.repository;

import com.cafeitsh.backend.entity.EstadoPedido;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.Repository;
import org.springframework.data.repository.query.Param;

import com.cafeitsh.backend.entity.Pedido;

public interface ConsultaAnaliticaIaRepository extends Repository<Pedido, Long> {

    @Query("""
            SELECT COALESCE(COUNT(p), 0)
            FROM Pedido p
            WHERE p.estado IN :estados
              AND p.creadoEn >= :inicio AND p.creadoEn < :fin
            """)
    long contarPedidosPorEstadosYRango(@Param("estados") Collection<EstadoPedido> estados,
                                       @Param("inicio") LocalDateTime inicio,
                                       @Param("fin") LocalDateTime fin);

    @Query("""
            SELECT COALESCE(SUM(p.total), 0)
            FROM Pedido p
            WHERE p.estado IN :estados
              AND p.creadoEn >= :inicio AND p.creadoEn < :fin
            """)
    BigDecimal sumarTotalPorEstadosYRango(@Param("estados") Collection<EstadoPedido> estados,
                                          @Param("inicio") LocalDateTime inicio,
                                          @Param("fin") LocalDateTime fin);

    @Query("""
            SELECT COALESCE(COUNT(p), 0)
            FROM Pedido p
            WHERE p.estado = com.cafeitsh.backend.entity.EstadoPedido.CANCELADO
              AND p.creadoEn >= :inicio AND p.creadoEn < :fin
            """)
    long contarCanceladosPorRango(@Param("inicio") LocalDateTime inicio,
                                  @Param("fin") LocalDateTime fin);

    @Query("""
            SELECT COALESCE(SUM(p.total), 0)
            FROM Pedido p
            WHERE p.estado = com.cafeitsh.backend.entity.EstadoPedido.CANCELADO
              AND p.creadoEn >= :inicio AND p.creadoEn < :fin
            """)
    BigDecimal sumarMontoCanceladoPorRango(@Param("inicio") LocalDateTime inicio,
                                           @Param("fin") LocalDateTime fin);

    @Query("""
            SELECT pr.nombre, COALESCE(SUM(i.cantidad), 0), COALESCE(SUM(i.subtotal), 0)
            FROM PedidoItem i
            JOIN i.pedido p
            JOIN i.producto pr
            WHERE p.estado IN :estados
              AND p.creadoEn >= :inicio AND p.creadoEn < :fin
            GROUP BY pr.id, pr.nombre
            ORDER BY SUM(i.cantidad) DESC, SUM(i.subtotal) DESC, pr.nombre ASC
            """)
    List<Object[]> topProductosPorEstadosYRango(@Param("estados") Collection<EstadoPedido> estados,
                                                @Param("inicio") LocalDateTime inicio,
                                                @Param("fin") LocalDateTime fin);

    @Query("""
            SELECT HOUR(p.creadoEn), COUNT(p)
            FROM Pedido p
            WHERE p.estado IN :estados
              AND p.creadoEn >= :inicio AND p.creadoEn < :fin
            GROUP BY HOUR(p.creadoEn)
            ORDER BY COUNT(p) DESC, HOUR(p.creadoEn) ASC
            """)
    List<Object[]> horasPicoPorEstadosYRango(@Param("estados") Collection<EstadoPedido> estados,
                                             @Param("inicio") LocalDateTime inicio,
                                             @Param("fin") LocalDateTime fin);
}
