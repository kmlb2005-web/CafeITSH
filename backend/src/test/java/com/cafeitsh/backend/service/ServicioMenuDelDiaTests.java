package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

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
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

@ExtendWith(MockitoExtension.class)
class ServicioMenuDelDiaTests {

    private static final LocalDate FECHA = LocalDate.of(2030, 5, 15);

    @Mock
    private MenuDelDiaRepository menus;
    @Mock
    private MenuDelDiaProductoRepository relaciones;
    @Mock
    private ProductoRepository productos;

    private ServicioMenuDelDia servicio;

    @BeforeEach
    void configurar() {
        servicio = new ServicioMenuDelDia(menus, relaciones, productos);
    }

    @Test
    void crearMenuDelDiaNoPublicado() {
        when(menus.existsByFecha(FECHA)).thenReturn(false);
        when(menus.save(any(MenuDelDia.class))).thenAnswer(invocacion -> {
            MenuDelDia menu = invocacion.getArgument(0);
            ReflectionTestUtils.setField(menu, "id", 1L);
            return menu;
        });
        when(relaciones.buscarPorMenu(1L)).thenReturn(List.of());

        RespuestaMenuDelDia respuesta = servicio.crear(new SolicitudMenuDelDia(FECHA));

        assertThat(respuesta.id()).isEqualTo(1L);
        assertThat(respuesta.fecha()).isEqualTo(FECHA);
        assertThat(respuesta.publicado()).isFalse();
        assertThat(respuesta.productos()).isEmpty();
    }

    @Test
    void crearMenuConFechaRepetidaDevuelve409() {
        when(menus.existsByFecha(FECHA)).thenReturn(true);

        assertThatThrownBy(() -> servicio.crear(new SolicitudMenuDelDia(FECHA)))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(409));
    }

    @Test
    void publicarMenuLoMarcaComoPublicado() {
        MenuDelDia menu = menu(1L, false);
        when(menus.findById(1L)).thenReturn(Optional.of(menu));
        when(menus.save(menu)).thenReturn(menu);
        when(relaciones.buscarPorMenu(1L)).thenReturn(List.of());

        RespuestaMenuDelDia respuesta = servicio.publicar(1L);

        assertThat(respuesta.publicado()).isTrue();
        verify(menus).save(menu);
    }

    @Test
    void hayMenuPublicadoConsultaLaExistenciaPublicada() {
        when(menus.existsByFechaAndPublicadoTrue(FECHA)).thenReturn(true, false);

        assertThat(servicio.hayMenuPublicado(FECHA)).isTrue();
        assertThat(servicio.hayMenuPublicado(FECHA)).isFalse();
        verify(menus, times(2)).existsByFechaAndPublicadoTrue(FECHA);
    }

    @Test
    void agregarProductoAplicaPrecioEspecialYDisponibilidadDelMenu() {
        MenuDelDia menu = menu(1L, false);
        Producto producto = producto(3L, "Café", "18.00");
        MenuDelDiaProducto relacion = relacion(menu, producto, "15.00", true, true);
        when(menus.findById(1L)).thenReturn(Optional.of(menu));
        when(productos.findById(3L)).thenReturn(Optional.of(producto));
        when(relaciones.existsByMenuDelDiaIdAndProductoId(1L, 3L)).thenReturn(false);
        when(relaciones.save(any(MenuDelDiaProducto.class))).thenReturn(relacion);

        RespuestaProducto respuesta = servicio.agregarProducto(1L,
                new SolicitudMenuDelDiaProducto(3L, new BigDecimal("15.00"), true, true));

        assertThat(respuesta.precio()).isEqualByComparingTo("15.00");
        assertThat(respuesta.especial()).isTrue();
        assertThat(respuesta.disponible()).isTrue();
        assertThat(respuesta.activo()).isTrue();
    }

    @Test
    void agregarProductoRepetidoDevuelve409() {
        MenuDelDia menu = menu(1L, false);
        Producto producto = producto(3L, "Café", "18.00");
        when(menus.findById(1L)).thenReturn(Optional.of(menu));
        when(productos.findById(3L)).thenReturn(Optional.of(producto));
        when(relaciones.existsByMenuDelDiaIdAndProductoId(1L, 3L)).thenReturn(true);

        assertThatThrownBy(() -> servicio.agregarProducto(1L,
                new SolicitudMenuDelDiaProducto(3L, new BigDecimal("15.00"), false, true)))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(409));
    }

    @Test
    void actualizarProductoDelMenuCambiaCondiciones() {
        MenuDelDia menu = menu(1L, true);
        Producto producto = producto(3L, "Café", "18.00");
        MenuDelDiaProducto relacion = relacion(menu, producto, "15.00", true, true);
        when(menus.findById(1L)).thenReturn(Optional.of(menu));
        when(relaciones.findByMenuDelDiaIdAndProductoId(1L, 3L)).thenReturn(Optional.of(relacion));
        when(relaciones.save(relacion)).thenReturn(relacion);

        RespuestaProducto respuesta = servicio.actualizarProducto(1L, 3L,
                new SolicitudActualizacionMenuDelDiaProducto(
                        new BigDecimal("14.00"), false, false));

        assertThat(respuesta.precio()).isEqualByComparingTo("14.00");
        assertThat(respuesta.especial()).isFalse();
        assertThat(respuesta.disponible()).isFalse();
    }

    @Test
    void actualizarProductoInexistenteEnMenuDevuelve404() {
        when(menus.findById(1L)).thenReturn(Optional.of(menu(1L, true)));
        when(relaciones.findByMenuDelDiaIdAndProductoId(1L, 3L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> servicio.actualizarProducto(1L, 3L,
                new SolicitudActualizacionMenuDelDiaProducto(
                        new BigDecimal("14.00"), false, true)))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(404));
    }

    @Test
    void consultarPublicadoOmiteProductosNoDisponibles() {
        MenuDelDia menu = menu(1L, true);
        Producto visible = producto(3L, "Café", "18.00");
        when(menus.findByFecha(FECHA)).thenReturn(Optional.of(menu));
        when(relaciones.buscarDisponiblesPorMenu(1L)).thenReturn(List.of(
                relacion(menu, visible, "15.00", true, true)));

        RespuestaMenuDelDia respuesta = servicio.consultarPublicado(FECHA);

        assertThat(respuesta.publicado()).isTrue();
        assertThat(respuesta.productos()).hasSize(1);
        assertThat(respuesta.productos().get(0).nombre()).isEqualTo("Café");
    }

    @Test
    void consultarMenuNoPublicadoDevuelve404() {
        when(menus.findByFecha(FECHA)).thenReturn(Optional.of(menu(1L, false)));

        assertThatThrownBy(() -> servicio.consultarPublicado(FECHA))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(404));
    }

    @Test
    void productosPublicadosDevuelveSoloDisponiblesDelMenuPublicado() {
        MenuDelDia menu = menu(1L, true);
        Producto producto = producto(3L, "Café", "18.00");
        when(menus.findByFecha(FECHA)).thenReturn(Optional.of(menu));
        when(relaciones.buscarDisponiblesPorMenu(1L))
                .thenReturn(List.of(relacion(menu, producto, "15.00", true, true)));

        Map<Long, MenuDelDiaProducto> publicados = servicio.productosPublicados(FECHA);

        assertThat(publicados).containsOnlyKeys(3L);
        assertThat(publicados.get(3L).getPrecio()).isEqualByComparingTo("15.00");
    }

    @Test
    void precioVigenteUsaPrecioDelProductoSiNoHayMenuPublicado() {
        Producto producto = producto(3L, "Café", "18.00");
        when(menus.findByFecha(FECHA)).thenReturn(Optional.empty());

        assertThat(servicio.precioVigente(producto, FECHA)).isEqualByComparingTo("18.00");
    }

    @Test
    void precioVigenteUsaPrecioDelMenuPublicado() {
        MenuDelDia menu = menu(1L, true);
        Producto producto = producto(3L, "Café", "18.00");
        when(menus.findByFecha(FECHA)).thenReturn(Optional.of(menu));
        when(relaciones.findByMenuDelDiaIdAndProductoId(1L, 3L))
                .thenReturn(Optional.of(relacion(menu, producto, "15.00", true, true)));

        assertThat(servicio.precioVigente(producto, FECHA)).isEqualByComparingTo("15.00");
    }

    @Test
    void precioVigenteRechazaProductoNoDisponibleEnMenu() {
        MenuDelDia menu = menu(1L, true);
        Producto producto = producto(3L, "Café", "18.00");
        when(menus.findByFecha(FECHA)).thenReturn(Optional.of(menu));
        when(relaciones.findByMenuDelDiaIdAndProductoId(1L, 3L))
                .thenReturn(Optional.of(relacion(menu, producto, "15.00", true, false)));

        assertThatThrownBy(() -> servicio.precioVigente(producto, FECHA))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(400));
    }

    private MenuDelDia menu(Long id, boolean publicado) {
        MenuDelDia menu = new MenuDelDia();
        ReflectionTestUtils.setField(menu, "id", id);
        menu.setFecha(FECHA);
        menu.setPublicado(publicado);
        return menu;
    }

    private Producto producto(Long id, String nombre, String precio) {
        Categoria categoria = new Categoria();
        ReflectionTestUtils.setField(categoria, "id", 1L);
        categoria.setNombre("Bebidas");
        categoria.setActiva(true);

        Producto producto = new Producto();
        ReflectionTestUtils.setField(producto, "id", id);
        producto.setCategoria(categoria);
        producto.setNombre(nombre);
        producto.setDescripcion("Prueba");
        producto.setPrecio(new BigDecimal(precio));
        producto.setDisponible(true);
        producto.setActivo(true);
        return producto;
    }

    private MenuDelDiaProducto relacion(MenuDelDia menu, Producto producto, String precio,
                                        boolean especial, boolean disponible) {
        MenuDelDiaProducto relacion = new MenuDelDiaProducto();
        relacion.setMenuDelDia(menu);
        relacion.setProducto(producto);
        relacion.setPrecio(new BigDecimal(precio));
        relacion.setEspecial(especial);
        relacion.setDisponible(disponible);
        return relacion;
    }
}
