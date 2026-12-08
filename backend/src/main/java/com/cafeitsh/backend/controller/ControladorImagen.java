package com.cafeitsh.backend.controller;

import com.cafeitsh.backend.dto.ContenidoImagen;
import com.cafeitsh.backend.service.ServicioImagenProducto;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

/**
 * Servido de imágenes de productos para el menú público (spec 013).
 * Ruta pública declarada en {@code ConfiguracionSeguridad}
 * ({@code GET /api/imagenes/**}); la subida es de ADMIN y vive en
 * {@link ControladorProducto}.
 */
@RestController
public class ControladorImagen {

    private final ServicioImagenProducto servicioImagen;

    public ControladorImagen(ServicioImagenProducto servicioImagen) {
        this.servicioImagen = servicioImagen;
    }

    /** Imagen del producto; 404 si el producto no existe o no tiene imagen. */
    @GetMapping("/api/imagenes/productos/{id}")
    public ResponseEntity<byte[]> obtenerProducto(@PathVariable Long id) {
        ContenidoImagen imagen = servicioImagen.obtenerImagen(id);
        return ResponseEntity.ok()
                .contentType(org.springframework.http.MediaType.parseMediaType(
                        imagen.tipoContenido()))
                .body(imagen.contenido());
    }
}
