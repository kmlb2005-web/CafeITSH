package com.cafeitsh.backend.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;

public record SolicitudPedidoMostrador(
        @Size(max = 100, message = "El nombre del cliente no puede exceder 100 caracteres")
        String clienteNombre,

        @NotEmpty(message = "El pedido debe incluir al menos un producto")
        List<@Valid SolicitudItemPedido> items
) {
}
