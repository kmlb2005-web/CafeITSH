package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.cafeitsh.backend.dto.ContenidoImagen;
import com.cafeitsh.backend.dto.RespuestaProducto;
import com.cafeitsh.backend.entity.Categoria;
import com.cafeitsh.backend.entity.Producto;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.ProductoRepository;
import java.math.BigDecimal;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.api.io.TempDir;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockMultipartFile;

/**
 * Pruebas unitarias de la carga de imagen de producto (spec 013):
 * validación de tipo y tamaño, guardado con nombre generado, reemplazo
 * del archivo anterior y servido. Sin base de datos (Mockito + @TempDir).
 */
@ExtendWith(MockitoExtension.class)
class ServicioImagenProductoTests {

    @Mock
    private ProductoRepository repositorioProductos;

    @TempDir
    private Path directorioTemporal;

    private ServicioImagenProducto servicio;

    @BeforeEach
    void configurar() {
        servicio = new ServicioImagenProducto(
                repositorioProductos, directorioTemporal.toString());
    }

    private Producto producto(String imagenActual) {
        Producto producto = new Producto();
        producto.setNombre("Café de prueba");
        producto.setDescripcion("De grano");
        producto.setPrecio(new BigDecimal("25.00"));
        Categoria categoria = new Categoria();
        categoria.setNombre("Bebidas");
        producto.setCategoria(categoria);
        producto.setImagen(imagenActual);
        return producto;
    }

    private MockMultipartFile archivo(String nombre, String tipo, byte[] contenido) {
        return new MockMultipartFile("archivo", nombre, tipo, contenido);
    }

    // ------------------------------------------------------------------
    // Subida
    // ------------------------------------------------------------------

    @Test
    void subirImagenGuardaElArchivoGeneradoYActualizaElProducto() throws Exception {
        Producto existente = producto(null);
        when(repositorioProductos.findById(7L)).thenReturn(Optional.of(existente));
        when(repositorioProductos.save(any())).thenAnswer(inv -> inv.getArgument(0));

        RespuestaProducto respuesta = servicio.subirImagen(7L,
                archivo("cafe.png", "image/png", "png-de-prueba".getBytes()));

        assertThat(respuesta.imagen()).isNotBlank();
        assertThat(existente.getImagen()).isEqualTo(respuesta.imagen());
        Path guardado = directorioTemporal.resolve("productos").resolve(respuesta.imagen());
        assertThat(Files.exists(guardado)).isTrue();
        assertThat(Files.readString(guardado)).isEqualTo("png-de-prueba");
        verify(repositorioProductos).save(existente);
    }

    @Test
    void rechazaTipoDeArchivoNoPermitido() {
        when(repositorioProductos.findById(7L)).thenReturn(Optional.of(producto(null)));

        assertThatThrownBy(() -> servicio.subirImagen(7L,
                archivo("nota.txt", "text/plain", "contenido".getBytes())))
                .isInstanceOf(ExcepcionNegocio.class)
                .hasMessageContaining("Tipo de archivo no permitido")
                .satisfies(ex -> assertThat(((ExcepcionNegocio) ex).getEstadoHttp())
                        .isEqualTo(400));
    }

    @Test
    void rechazaArchivoVacio() {
        when(repositorioProductos.findById(7L)).thenReturn(Optional.of(producto(null)));

        assertThatThrownBy(() -> servicio.subirImagen(7L,
                archivo("vacio.png", "image/png", new byte[0])))
                .isInstanceOf(ExcepcionNegocio.class)
                .hasMessageContaining("vacío")
                .satisfies(ex -> assertThat(((ExcepcionNegocio) ex).getEstadoHttp())
                        .isEqualTo(400));
    }

    @Test
    void rechazaArchivoMayorADosMegabytes() {
        when(repositorioProductos.findById(7L)).thenReturn(Optional.of(producto(null)));

        byte[] grande = new byte[(int) ServicioImagenProducto.TAMANO_MAXIMO_BYTES + 1];

        assertThatThrownBy(() -> servicio.subirImagen(7L,
                archivo("grande.png", "image/png", grande)))
                .isInstanceOf(ExcepcionNegocio.class)
                .hasMessageContaining("2 MB")
                .satisfies(ex -> assertThat(((ExcepcionNegocio) ex).getEstadoHttp())
                        .isEqualTo(400));
    }

    @Test
    void productoInexistenteDevuelve404() {
        when(repositorioProductos.findById(999L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> servicio.subirImagen(999L,
                archivo("cafe.png", "image/png", "x".getBytes())))
                .isInstanceOf(ExcepcionNegocio.class)
                .hasMessageContaining("Producto no encontrado")
                .satisfies(ex -> assertThat(((ExcepcionNegocio) ex).getEstadoHttp())
                        .isEqualTo(404));
    }

    @Test
    void reemplazarLaImagenBorraElArchivoAnterior() throws Exception {
        Path carpeta = directorioTemporal.resolve("productos");
        Files.createDirectories(carpeta);
        Path anterior = carpeta.resolve("anterior.png");
        Files.writeString(anterior, "viejo");

        Producto existente = producto("anterior.png");
        when(repositorioProductos.findById(7L)).thenReturn(Optional.of(existente));
        when(repositorioProductos.save(any())).thenAnswer(inv -> inv.getArgument(0));

        RespuestaProducto respuesta = servicio.subirImagen(7L,
                archivo("nuevo.png", "image/png", "nuevo".getBytes()));

        assertThat(respuesta.imagen()).isNotEqualTo("anterior.png");
        assertThat(Files.exists(anterior)).isFalse();
        assertThat(Files.exists(carpeta.resolve(respuesta.imagen()))).isTrue();
    }

    // ------------------------------------------------------------------
    // Servido
    // ------------------------------------------------------------------

    @Test
    void obtenerImagenDevuelveLosBytesYElTipoCorrecto() throws Exception {
        Path carpeta = directorioTemporal.resolve("productos");
        Files.createDirectories(carpeta);
        Files.writeString(carpeta.resolve("foto.jpg"), "jpeg-de-prueba");

        Producto existente = producto("foto.jpg");
        when(repositorioProductos.findById(7L)).thenReturn(Optional.of(existente));

        ContenidoImagen imagen = servicio.obtenerImagen(7L);

        assertThat(new String(imagen.contenido())).isEqualTo("jpeg-de-prueba");
        assertThat(imagen.tipoContenido()).isEqualTo("image/jpeg");
    }

    @Test
    void obtenerImagenSinImagenAsignadaDevuelve404() {
        when(repositorioProductos.findById(7L)).thenReturn(Optional.of(producto(null)));

        assertThatThrownBy(() -> servicio.obtenerImagen(7L))
                .isInstanceOf(ExcepcionNegocio.class)
                .hasMessageContaining("Imagen no encontrada")
                .satisfies(ex -> assertThat(((ExcepcionNegocio) ex).getEstadoHttp())
                        .isEqualTo(404));
    }

    @Test
    void obtenerImagenConArchivoPerdidoDevuelve404() {
        when(repositorioProductos.findById(7L))
                .thenReturn(Optional.of(producto("perdida.png")));

        assertThatThrownBy(() -> servicio.obtenerImagen(7L))
                .isInstanceOf(ExcepcionNegocio.class)
                .hasMessageContaining("Imagen no encontrada");
    }
}
