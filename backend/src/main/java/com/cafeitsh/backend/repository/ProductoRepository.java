package com.cafeitsh.backend.repository;

import com.cafeitsh.backend.entity.Producto;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/**
 * Acceso a datos de productos del menú.
 */
public interface ProductoRepository extends JpaRepository<Producto, Long> {

    /**
     * Menú público: solo productos disponibles en categorías activas.
     * El fetch une la categoría para evitar consultas N+1.
     */
    @Query("""
            SELECT p FROM Producto p
            JOIN FETCH p.categoria c
            WHERE p.disponible = true AND p.activo = true AND c.activa = true
            ORDER BY c.nombre, p.nombre
            """)
    List<Producto> buscarMenuPublico();

    /** Menú público filtrado por categoría. */
    @Query("""
            SELECT p FROM Producto p
            JOIN FETCH p.categoria c
            WHERE p.disponible = true AND p.activo = true AND c.activa = true AND c.id = :categoriaId
            ORDER BY p.nombre
            """)
    List<Producto> buscarMenuPublicoPorCategoria(@Param("categoriaId") Long categoriaId);

    @Query("""
            SELECT p FROM Producto p
            JOIN FETCH p.categoria c
            WHERE p.disponible = true AND p.activo = true AND c.activa = true
              AND LOWER(p.nombre) LIKE :nombre
            ORDER BY c.nombre, p.nombre
            """)
    List<Producto> buscarMenuPublicoPorNombre(@Param("nombre") String nombre);

    @Query("""
            SELECT p FROM Producto p
            JOIN FETCH p.categoria c
            WHERE p.disponible = true AND p.activo = true AND c.activa = true
              AND c.id = :categoriaId AND LOWER(p.nombre) LIKE :nombre
            ORDER BY p.nombre
            """)
    List<Producto> buscarMenuPublicoPorCategoriaYNombre(@Param("categoriaId") Long categoriaId,
                                                        @Param("nombre") String nombre);

    @Query("""
            SELECT p FROM Producto p
            JOIN FETCH p.categoria c
            WHERE LOWER(p.nombre) LIKE :nombre
            ORDER BY p.nombre
            """)
    List<Producto> buscarPorNombre(@Param("nombre") String nombre);

    /** Regla de negocio: categoría con productos activos y disponibles no se desactiva. */
    boolean existsByCategoriaIdAndDisponibleTrueAndActivoTrue(Long categoriaId);

    boolean existsByCategoriaId(Long categoriaId);

    @Query("SELECT COUNT(i) > 0 FROM PedidoItem i WHERE i.producto.id = :productoId")
    boolean existeEnPedidos(@Param("productoId") Long productoId);

    @Query("SELECT COUNT(m) > 0 FROM MenuDelDiaProducto m WHERE m.producto.id = :productoId")
    boolean existeEnMenuDelDia(@Param("productoId") Long productoId);
}
