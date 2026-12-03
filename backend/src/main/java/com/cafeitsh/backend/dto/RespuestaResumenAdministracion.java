package com.cafeitsh.backend.dto;

public record RespuestaResumenAdministracion(
        long usuarios,
        long productos,
        long menuDelDia,
        long pedidosArchivados
) {
}
