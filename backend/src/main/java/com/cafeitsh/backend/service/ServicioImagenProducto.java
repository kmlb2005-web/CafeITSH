package com.cafeitsh.backend.service;

import com.cafeitsh.backend.dto.ContenidoImagen;
import com.cafeitsh.backend.dto.RespuestaCategoriaResumen;
import com.cafeitsh.backend.dto.RespuestaProducto;
import com.cafeitsh.backend.entity.Categoria;
import com.cafeitsh.backend.entity.Producto;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.ProductoRepository;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

/**
 * Carga y servido de imágenes de producto (spec 013). El ADMIN sube un
 * archivo (multipart, campo `archivo`); el backend valida tipo y tamaño,
 * guarda el archivo con nombre generado (UUID, sin rutas del cliente) y
 * lo sirve públicamente para el menú. La autorización (solo ADMIN en la
 * subida) se verifica en {@code ConfiguracionSeguridad}.
 */
@Service
public class ServicioImagenProducto {

    /** Límite de negocio: 2 MB; se valida aquí para responder 400. */
    public static final long TAMANO_MAXIMO_BYTES = 2L * 1024 * 1024;

    private static final Set<String> TIPOS_PERMITIDOS =
            Set.of("image/jpeg", "image/png", "image/webp", "image/gif");

    private static final Map<String, String> EXTENSION_POR_TIPO = Map.of(
            "image/jpeg", "jpg",
            "image/png", "png",
            "image/webp", "webp",
            "image/gif", "gif");

    private static final Map<String, String> TIPO_POR_EXTENSION = Map.of(
            "jpg", "image/jpeg",
            "jpeg", "image/jpeg",
            "png", "image/png",
            "webp", "image/webp",
            "gif", "image/gif");

    private final ProductoRepository productos;
    private final Path directorio;

    public ServicioImagenProducto(
            ProductoRepository productos,
            @Value("${cafeitsh.imagenes.directorio:imagenes}") String directorio) {
        this.productos = productos;
        this.directorio = Path.of(directorio, "productos");
    }

    /**
     * Sube o reemplaza la imagen del producto. Valida tipo (JPG, PNG,
     * WebP, GIF) y tamaño (máx. 2 MB), guarda el archivo con nombre
     * generado y borra el anterior si existía.
     */
    @Transactional
    public RespuestaProducto subirImagen(Long productoId, MultipartFile archivo) {
        Producto producto = productos.findById(productoId)
                .orElseThrow(() -> new ExcepcionNegocio("Producto no encontrado", 404));

        String tipo = archivo.getContentType() == null
                ? ""
                : archivo.getContentType().toLowerCase(Locale.ROOT);
        if (!TIPOS_PERMITIDOS.contains(tipo)) {
            throw new ExcepcionNegocio(
                    "Tipo de archivo no permitido. Usa JPG, PNG, WebP o GIF", 400,
                    Map.of("archivo", "Formato de imagen no soportado"));
        }
        if (archivo.isEmpty()) {
            throw new ExcepcionNegocio("El archivo de imagen está vacío", 400,
                    Map.of("archivo", "Selecciona una imagen"));
        }
        if (archivo.getSize() > TAMANO_MAXIMO_BYTES) {
            throw new ExcepcionNegocio("La imagen no puede superar 2 MB", 400,
                    Map.of("archivo", "Tamaño máximo de 2 MB"));
        }

        String nombreAnterior = producto.getImagen();
        String nombreGuardado = UUID.randomUUID() + "." + EXTENSION_POR_TIPO.get(tipo);

        try {
            Files.createDirectories(directorio);
            Path destino = directorio.resolve(nombreGuardado).normalize();
            if (!destino.startsWith(directorio.normalize())) {
                throw new ExcepcionNegocio("Nombre de archivo no válido", 400);
            }
            try (InputStream flujo = archivo.getInputStream()) {
                Files.copy(flujo, destino, StandardCopyOption.REPLACE_EXISTING);
            }
        } catch (IOException e) {
            throw new ExcepcionNegocio("No se pudo guardar la imagen", 500);
        }

        producto.setImagen(nombreGuardado);
        RespuestaProducto respuesta = aRespuesta(productos.save(producto));
        if (nombreAnterior != null && !nombreAnterior.isBlank()) {
            borrarArchivo(nombreAnterior);
        }
        return respuesta;
    }

    /** Contenido binario de la imagen del producto para el menú público. */
    @Transactional(readOnly = true)
    public ContenidoImagen obtenerImagen(Long productoId) {
        Producto producto = productos.findById(productoId)
                .orElseThrow(() -> new ExcepcionNegocio("Imagen no encontrada", 404));
        String nombre = producto.getImagen();
        if (nombre == null || nombre.isBlank()) {
            throw new ExcepcionNegocio("Imagen no encontrada", 404);
        }
        Path ruta = directorio.resolve(nombre).normalize();
        if (!ruta.startsWith(directorio.normalize()) || !Files.exists(ruta)) {
            throw new ExcepcionNegocio("Imagen no encontrada", 404);
        }
        try {
            String tipo = TIPO_POR_EXTENSION.getOrDefault(
                    extensionDe(nombre), "application/octet-stream");
            return new ContenidoImagen(Files.readAllBytes(ruta), tipo);
        } catch (IOException e) {
            throw new ExcepcionNegocio("Imagen no encontrada", 404);
        }
    }

    /**
     * Borra el archivo de imagen de un producto eliminado (best-effort):
     * un fallo de borrado no debe romper la operación principal.
     */
    public void borrarImagen(String nombre) {
        if (nombre == null || nombre.isBlank()) {
            return;
        }
        borrarArchivo(nombre);
    }

    private void borrarArchivo(String nombre) {
        try {
            Path ruta = directorio.resolve(nombre).normalize();
            if (ruta.startsWith(directorio.normalize())) {
                Files.deleteIfExists(ruta);
            }
        } catch (IOException ignorada) {
            // Best-effort: el archivo huérfano no afecta la operación principal.
        }
    }

    private String extensionDe(String nombre) {
        int punto = nombre.lastIndexOf('.');
        return punto >= 0 ? nombre.substring(punto + 1).toLowerCase(Locale.ROOT) : "";
    }

    private RespuestaProducto aRespuesta(Producto producto) {
        Categoria categoria = producto.getCategoria();
        return new RespuestaProducto(
                producto.getId(),
                producto.getNombre(),
                producto.getDescripcion(),
                producto.getPrecio(),
                producto.isActivo(),
                producto.isEspecial(),
                producto.isDisponible(),
                new RespuestaCategoriaResumen(categoria.getId(), categoria.getNombre()),
                producto.getImagen());
    }
}
