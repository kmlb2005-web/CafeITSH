package com.cafeitsh.backend.dto;

public record RespuestaChatIa(
        String respuesta,
        RespuestaResumenIa resumenContexto,
        String generadoEn
) {
}
