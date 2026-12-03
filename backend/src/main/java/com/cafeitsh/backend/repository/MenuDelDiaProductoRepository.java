package com.cafeitsh.backend.repository;

import com.cafeitsh.backend.entity.MenuDelDiaProducto;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface MenuDelDiaProductoRepository extends JpaRepository<MenuDelDiaProducto, Long> {

    boolean existsByMenuDelDiaIdAndProductoId(Long menuDelDiaId, Long productoId);

    Optional<MenuDelDiaProducto> findByMenuDelDiaIdAndProductoId(Long menuDelDiaId, Long productoId);

    @Query("""
            SELECT mdp FROM MenuDelDiaProducto mdp
            JOIN FETCH mdp.producto p
            JOIN FETCH p.categoria c
            WHERE mdp.menuDelDia.id = :menuDelDiaId
            ORDER BY c.nombre, p.nombre
            """)
    List<MenuDelDiaProducto> buscarPorMenu(@Param("menuDelDiaId") Long menuDelDiaId);

    @Query("""
            SELECT mdp FROM MenuDelDiaProducto mdp
            JOIN FETCH mdp.producto p
            JOIN FETCH p.categoria c
            WHERE mdp.menuDelDia.id = :menuDelDiaId
              AND mdp.disponible = true
              AND p.activo = true AND p.disponible = true AND c.activa = true
            ORDER BY c.nombre, p.nombre
            """)
    List<MenuDelDiaProducto> buscarDisponiblesPorMenu(@Param("menuDelDiaId") Long menuDelDiaId);
}
