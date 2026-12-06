package com.cafeitsh.backend.controller;

import com.cafeitsh.backend.dto.RespuestaChatIa;
import com.cafeitsh.backend.dto.RespuestaResumenIa;
import com.cafeitsh.backend.dto.SolicitudChatIa;
import com.cafeitsh.backend.service.ServicioAsistenteIaAdmin;
import jakarta.validation.Valid;
import java.time.LocalDate;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/administracion/ia")
public class ControladorAsistenteIaAdmin {

    private final ServicioAsistenteIaAdmin servicio;

    public ControladorAsistenteIaAdmin(ServicioAsistenteIaAdmin servicio) {
        this.servicio = servicio;
    }

    @GetMapping("/resumen")
    public RespuestaResumenIa resumen(
            @AuthenticationPrincipal UserDetails detalles,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta) {
        return servicio.obtenerResumen(detalles.getUsername(), desde, hasta);
    }

    @PostMapping("/chat")
    public RespuestaChatIa chat(
            @AuthenticationPrincipal UserDetails detalles,
            @Valid @RequestBody SolicitudChatIa solicitud) {
        return servicio.conversar(detalles.getUsername(), solicitud);
    }
}
