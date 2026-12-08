package com.cafeitsh.backend.service;

import com.cafeitsh.backend.dto.RespuestaCategoriaResumen;
import com.cafeitsh.backend.dto.RespuestaMenuDelDia;
import com.cafeitsh.backend.dto.RespuestaProducto;
import com.cafeitsh.backend.dto.SolicitudActualizacionMenuDelDiaProducto;
import com.cafeitsh.backend.dto.SolicitudMenuDelDia;
import com.cafeitsh.backend.dto.SolicitudMenuDelDiaProducto;
import com.cafeitsh.backend.entity.Categoria;
import com.cafeitsh.backend.entity.MenuDelDia;
import com.cafeitsh.backend.entity.MenuDelDiaProducto;
import com.cafeitsh.backend.entity.Producto;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.MenuDelDiaProductoRepository;
import com.cafeitsh.backend.repository.MenuDelDiaRepository;
import com.cafeitsh.backend.repository.ProductoRepository;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ServicioMenuDelDia {

    private final MenuDelDiaRepository menus;
    private final MenuDelDiaProductoRepository relaciones;
    private final ProductoRepository productos;

    public ServicioMenuDelDia(MenuDelDiaRepository menus,
                              MenuDelDiaProductoRepository relaciones,
                              ProductoRepository productos) {
        this.menus = menus;
        this.relaciones = relaciones;
        this.productos = productos;
    }

    @Transactional
    public RespuestaMenuDelDia crear(SolicitudMenuDelDia solicitud) {
        if (menus.existsByFecha(solicitud.fecha())) {
            throw new ExcepcionNegocio("Ya existe un menú para la fecha indicada", 409);
        }

        MenuDelDia menu = new MenuDelDia();
        menu.setFecha(solicitud.fecha());
        menu.setPublicado(false);
        return aRespuesta(menus.save(menu), false);
    }

    @Transactional
    public RespuestaMenuDelDia publicar(Long id) {
        MenuDelDia menu = obtener(id);
        menu.setPublicado(true);
        return aRespuesta(menus.save(menu), false);
    }

    @Transactional
    public RespuestaProducto agregarProducto(Long id, SolicitudMenuDelDiaProducto solicitud) {
        MenuDelDia menu = obtener(id);
        Producto producto = obtenerProducto(solicitud.productoId());

        if (relaciones.existsByMenuDelDiaIdAndProductoId(id, solicitud.productoId())) {
            throw new ExcepcionNegocio("El producto ya está registrado en el menú", 409);
        }

        MenuDelDiaProducto relacion = new MenuDelDiaProducto();
        relacion.setMenuDelDia(menu);
        relacion.setProducto(producto);
        relacion.setPrecio(solicitud.precio());
        relacion.setEspecial(Boolean.TRUE.equals(solicitud.especial()));
        relacion.setDisponible(solicitud.disponible() == null || solicitud.disponible());
        return aRespuesta(relaciones.save(relacion));
    }

    @Transactional
    public RespuestaProducto actualizarProducto(Long id, Long productoId,
                                                 SolicitudActualizacionMenuDelDiaProducto solicitud) {
        obtener(id);
        MenuDelDiaProducto relacion = relaciones
                .findByMenuDelDiaIdAndProductoId(id, productoId)
                .orElseThrow(() -> new ExcepcionNegocio(
                        "El producto no está registrado en el menú", 404));

        relacion.setPrecio(solicitud.precio());
        relacion.setEspecial(solicitud.especial());
        relacion.setDisponible(solicitud.disponible());
        return aRespuesta(relaciones.save(relacion));
    }

    @Transactional(readOnly = true)
    public List<RespuestaProducto> listarProductos(Long id) {
        obtener(id);
        return relaciones.buscarPorMenu(id).stream().map(this::aRespuesta).toList();
    }

    @Transactional(readOnly = true)
    public Optional<MenuDelDia> obtenerMenuPublicado(LocalDate fecha) {
        return menus.findByFecha(fecha).filter(MenuDelDia::isPublicado);
    }

    @Transactional(readOnly = true)
    public boolean hayMenuPublicado(LocalDate fecha) {
        return menus.existsByFechaAndPublicadoTrue(fecha);
    }

    @Transactional(readOnly = true)
    public Map<Long, MenuDelDiaProducto> productosPublicados(LocalDate fecha) {
        return obtenerMenuPublicado(fecha)
                .map(menu -> relaciones.buscarDisponiblesPorMenu(menu.getId()).stream()
                        .collect(Collectors.toMap(relacion -> relacion.getProducto().getId(),
                                Function.identity())))
                .orElse(Map.of());
    }

    @Transactional(readOnly = true)
    public RespuestaMenuDelDia consultarPublicado(LocalDate fecha) {
        return menus.findByFecha(fecha)
                .filter(MenuDelDia::isPublicado)
                .map(menu -> aRespuesta(menu, true))
                .orElseThrow(() -> new ExcepcionNegocio("Menú del día no encontrado", 404));
    }

    @Transactional(readOnly = true)
    public BigDecimal precioVigente(Producto producto, LocalDate fecha) {
        Optional<MenuDelDia> menu = menus.findByFecha(fecha).filter(MenuDelDia::isPublicado);
        if (menu.isEmpty()) {
            return producto.getPrecio();
        }

        return relaciones.findByMenuDelDiaIdAndProductoId(menu.get().getId(), producto.getId())
                .filter(MenuDelDiaProducto::isDisponible)
                .map(MenuDelDiaProducto::getPrecio)
                .orElseThrow(() -> new ExcepcionNegocio(
                        "El producto no está incluido o disponible en el menú del día", 400,
                        Map.of("productoId", "El producto no está disponible en el menú de la fecha")));
    }

    private MenuDelDia obtener(Long id) {
        return menus.findById(id)
                .orElseThrow(() -> new ExcepcionNegocio("Menú del día no encontrado", 404));
    }

    private Producto obtenerProducto(Long id) {
        return productos.findById(id)
                .orElseThrow(() -> new ExcepcionNegocio("Producto no encontrado", 404));
    }

    private RespuestaMenuDelDia aRespuesta(MenuDelDia menu, boolean soloDisponibles) {
        List<MenuDelDiaProducto> items = soloDisponibles
                ? relaciones.buscarDisponiblesPorMenu(menu.getId())
                : relaciones.buscarPorMenu(menu.getId());
        return new RespuestaMenuDelDia(menu.getId(), menu.getFecha(), menu.isPublicado(),
                items.stream().map(this::aRespuesta).toList());
    }

    private RespuestaProducto aRespuesta(MenuDelDiaProducto relacion) {
        return aRespuesta(relacion.getProducto(), relacion.getPrecio(),
                relacion.isEspecial(), relacion.isDisponible());
    }

    private RespuestaProducto aRespuesta(Producto producto, BigDecimal precio,
                                         boolean especial, boolean disponible) {
        Categoria categoria = producto.getCategoria();
        return new RespuestaProducto(producto.getId(), producto.getNombre(),
                producto.getDescripcion(), precio, producto.isActivo(), especial, disponible,
                new RespuestaCategoriaResumen(categoria.getId(), categoria.getNombre()),
                producto.getImagen());
    }
}
