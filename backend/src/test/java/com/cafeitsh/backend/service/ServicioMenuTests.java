package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.cafeitsh.backend.dto.RespuestaProducto;
import com.cafeitsh.backend.entity.Categoria;
import com.cafeitsh.backend.entity.MenuDelDia;
import com.cafeitsh.backend.entity.MenuDelDiaProducto;
import com.cafeitsh.backend.entity.Producto;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.CategoriaRepository;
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
class ServicioMenuTests {

    @Mock
    private CategoriaRepository categorias;
    @Mock
    private ProductoRepository productos;
    @Mock
    private ServicioMenuDelDia servicioMenuDelDia;

    private ServicioMenu servicio;

    @BeforeEach
    void configurar() {
        servicio = new ServicioMenu(categorias, productos, servicioMenuDelDia);
    }

    @Test
    void menuPublicadoAplicaPrecioEspecialYDisponibilidad() {
        Producto producto = producto(3L, "Café del día", "18.00");
        when(productos.buscarMenuPublico()).thenReturn(List.of(producto));
        when(servicioMenuDelDia.hayMenuPublicado(any(LocalDate.class))).thenReturn(true);
        when(servicioMenuDelDia.productosPublicados(any(LocalDate.class)))
                .thenReturn(Map.of(3L, relacion(producto, "12.50", true, true)));

        List<RespuestaProducto> respuesta = servicio.listarProductos(null, null);

        assertThat(respuesta).hasSize(1);
        assertThat(respuesta.get(0).precio()).isEqualByComparingTo("12.50");
        assertThat(respuesta.get(0).especial()).isTrue();
        assertThat(respuesta.get(0).disponible()).isTrue();
    }

    @Test
    void sinMenuPublicadoUsaPrecioGlobal() {
        Producto producto = producto(3L, "Café", "18.00");
        when(productos.buscarMenuPublico()).thenReturn(List.of(producto));
        when(servicioMenuDelDia.hayMenuPublicado(any(LocalDate.class))).thenReturn(false);

        List<RespuestaProducto> respuesta = servicio.listarProductos(null, null);

        assertThat(respuesta).hasSize(1);
        assertThat(respuesta.get(0).precio()).isEqualByComparingTo("18.00");
        assertThat(respuesta.get(0).especial()).isFalse();
    }

    @Test
    void menuPublicadoOcultaProductosFueraDelMenu() {
        when(productos.buscarMenuPublico()).thenReturn(List.of(producto(3L, "Café", "18.00")));
        when(servicioMenuDelDia.hayMenuPublicado(any(LocalDate.class))).thenReturn(true);
        when(servicioMenuDelDia.productosPublicados(any(LocalDate.class)))
                .thenReturn(Map.of(4L, relacion(producto(4L, "Pan", "10.00"), "8.00", false, true)));

        assertThat(servicio.listarProductos(null, null)).isEmpty();
    }

    @Test
    void menuPublicadoVacioOcultaElCatalogoGeneral() {
        when(productos.buscarMenuPublico()).thenReturn(List.of(producto(3L, "Café", "18.00")));
        when(servicioMenuDelDia.hayMenuPublicado(any(LocalDate.class))).thenReturn(true);
        when(servicioMenuDelDia.productosPublicados(any(LocalDate.class))).thenReturn(Map.of());

        assertThat(servicio.listarProductos(null, null)).isEmpty();
    }

    @Test
    void busquedaPorNombreNormalizaFiltro() {
        when(productos.buscarMenuPublicoPorNombre("%café%")).thenReturn(List.of());
        when(servicioMenuDelDia.hayMenuPublicado(any(LocalDate.class))).thenReturn(false);

        assertThat(servicio.listarProductos(null, "  CAFÉ  ")).isEmpty();
        verify(productos).buscarMenuPublicoPorNombre(eq("%café%"));
    }

    @Test
    void filtroPorCategoriaInactivaDevuelve404() {
        Categoria categoria = new Categoria();
        categoria.setActiva(false);
        when(categorias.findById(9L)).thenReturn(Optional.of(categoria));

        assertThatThrownBy(() -> servicio.listarProductos(9L, null))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(404));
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
        producto.setPrecio(new BigDecimal(precio));
        producto.setDisponible(true);
        producto.setActivo(true);
        return producto;
    }

    private MenuDelDiaProducto relacion(Producto producto, String precio,
                                        boolean especial, boolean disponible) {
        MenuDelDia menu = new MenuDelDia();
        menu.setFecha(LocalDate.now());
        MenuDelDiaProducto relacion = new MenuDelDiaProducto();
        relacion.setMenuDelDia(menu);
        relacion.setProducto(producto);
        relacion.setPrecio(new BigDecimal(precio));
        relacion.setEspecial(especial);
        relacion.setDisponible(disponible);
        return relacion;
    }
}
