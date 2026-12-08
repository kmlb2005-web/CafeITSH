package com.cafeitsh.backend.service;

import com.cafeitsh.backend.dto.RespuestaCategoriaResumen;
import com.cafeitsh.backend.dto.RespuestaProducto;
import com.cafeitsh.backend.entity.Categoria;
import com.cafeitsh.backend.entity.MenuDelDiaProducto;
import com.cafeitsh.backend.entity.Producto;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.CategoriaRepository;
import com.cafeitsh.backend.repository.ProductoRepository;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Consulta pública del menú: solo categorías activas y productos
 * disponibles, sin exponer estados internos (spec menu §5/§8).
 */
@Service
public class ServicioMenu {

    private static final ZoneId ZONA = ZoneId.of("America/Mexico_City");

    private final CategoriaRepository categorias;
    private final ProductoRepository productos;
    private final ServicioMenuDelDia servicioMenuDelDia;

    public ServicioMenu(CategoriaRepository categorias, ProductoRepository productos,
                        ServicioMenuDelDia servicioMenuDelDia) {
        this.categorias = categorias;
        this.productos = productos;
        this.servicioMenuDelDia = servicioMenuDelDia;
    }

    @Transactional(readOnly = true)
    public List<RespuestaCategoriaResumen> listarCategorias() {
        return categorias.findByActivaTrueOrderByNombreAsc().stream()
                .map(c -> new RespuestaCategoriaResumen(c.getId(), c.getNombre()))
                .toList();
    }

    /**
     * Productos disponibles en categorías activas. Si se indica categoría,
     * debe existir y estar activa (404 si no); una categoría válida sin
     * productos responde 200 con lista vacía.
     */
    @Transactional(readOnly = true)
    public List<RespuestaProducto> listarProductos(Long categoriaId, String nombre) {
        if (categoriaId != null) {
            validarCategoriaPublica(categoriaId);
        }

        String filtro = normalizarFiltro(nombre);
        List<Producto> resultado;
        if (categoriaId == null) {
            resultado = filtro == null
                    ? productos.buscarMenuPublico()
                    : productos.buscarMenuPublicoPorNombre(filtro);
        } else {
            resultado = filtro == null
                    ? productos.buscarMenuPublicoPorCategoria(categoriaId)
                    : productos.buscarMenuPublicoPorCategoriaYNombre(categoriaId, filtro);
        }

        LocalDate fecha = LocalDate.now(ZONA);
        boolean hayMenuPublicado = servicioMenuDelDia.hayMenuPublicado(fecha);
        Map<Long, MenuDelDiaProducto> menuPublicado = hayMenuPublicado
                ? servicioMenuDelDia.productosPublicados(fecha)
                : Map.of();
        return resultado.stream()
                .filter(producto -> !hayMenuPublicado || menuPublicado.containsKey(producto.getId()))
                .map(producto -> aRespuesta(producto, menuPublicado.get(producto.getId())))
                .toList();
    }

    private String normalizarFiltro(String nombre) {
        if (nombre == null || nombre.isBlank()) {
            return null;
        }
        return "%" + nombre.trim().toLowerCase() + "%";
    }

    /** Distingue "categoría inactiva/inexistente" (404) de "sin productos". */
    private void validarCategoriaPublica(Long categoriaId) {
        categorias.findById(categoriaId)
                .filter(Categoria::isActiva)
                .orElseThrow(() -> new ExcepcionNegocio("Categoría no encontrada", 404));
    }

    private RespuestaProducto aRespuesta(Producto producto, MenuDelDiaProducto relacionMenu) {
        Categoria categoria = producto.getCategoria();
        BigDecimal precio = relacionMenu == null ? producto.getPrecio() : relacionMenu.getPrecio();
        boolean especial = relacionMenu != null && relacionMenu.isEspecial();
        boolean disponible = relacionMenu == null || relacionMenu.isDisponible();
        return new RespuestaProducto(
                producto.getId(),
                producto.getNombre(),
                producto.getDescripcion(),
                precio,
                producto.isActivo(),
                especial,
                disponible,
                new RespuestaCategoriaResumen(categoria.getId(), categoria.getNombre()),
                producto.getImagen());
    }
}
