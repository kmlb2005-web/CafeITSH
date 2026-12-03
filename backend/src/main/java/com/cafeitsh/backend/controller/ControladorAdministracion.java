package com.cafeitsh.backend.controller;

import com.cafeitsh.backend.dto.RespuestaPedido;
import com.cafeitsh.backend.dto.RespuestaResumenAdministracion;
import com.cafeitsh.backend.service.ServicioAdministracion;
import com.cafeitsh.backend.service.ServicioPedido;
import java.util.List;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/administracion")
public class ControladorAdministracion {

    private final ServicioAdministracion servicioAdministracion;
    private final ServicioPedido servicioPedido;

    public ControladorAdministracion(ServicioAdministracion servicioAdministracion,
                                     ServicioPedido servicioPedido) {
        this.servicioAdministracion = servicioAdministracion;
        this.servicioPedido = servicioPedido;
    }

    @GetMapping("/resumen")
    public RespuestaResumenAdministracion resumen(@AuthenticationPrincipal UserDetails detalles) {
        return servicioAdministracion.resumen(detalles.getUsername());
    }

    @GetMapping("/pedidos")
    public List<RespuestaPedido> pedidos(@AuthenticationPrincipal UserDetails detalles,
                                         @RequestParam(name = "archivado", required = false)
                                         Boolean archivado) {
        return servicioPedido.listar(detalles.getUsername(), archivado);
    }
}
