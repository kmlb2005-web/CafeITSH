package com.cafeitsh.backend.dto;

/**
 * Contenido binario de una imagen de producto listo para servirse
 * (spec 013): los bytes y su tipo MIME derivado del nombre almacenado.
 */
public record ContenidoImagen(
        byte[] contenido,
        String tipoContenido
) {
}
