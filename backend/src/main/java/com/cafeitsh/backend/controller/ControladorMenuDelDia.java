package com.cafeitsh.backend.controller;

import com.cafeitsh.backend.dto.RespuestaMenuDelDia;
import com.cafeitsh.backend.dto.RespuestaProducto;
import com.cafeitsh.backend.dto.SolicitudActualizacionMenuDelDiaProducto;
import com.cafeitsh.backend.dto.SolicitudMenuDelDia;
import com.cafeitsh.backend.dto.SolicitudMenuDelDiaProducto;
import com.cafeitsh.backend.service.ServicioMenuDelDia;
import jakarta.validation.Valid;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/menu/dia")
public class ControladorMenuDelDia {

    private static final ZoneId ZONA_MEXICO = ZoneId.of("America/Mexico_City");

    private final ServicioMenuDelDia servicioMenuDelDia;

    public ControladorMenuDelDia(ServicioMenuDelDia servicioMenuDelDia) {
        this.servicioMenuDelDia = servicioMenuDelDia;
    }

    @GetMapping
    public RespuestaMenuDelDia consultar(@RequestParam(name = "fecha", required = false)
                                         @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
                                         LocalDate fecha) {
        LocalDate fechaConsulta = fecha != null ? fecha : LocalDate.now(ZONA_MEXICO);
        return servicioMenuDelDia.consultarPublicado(fechaConsulta);
    }

    @PostMapping
    public ResponseEntity<RespuestaMenuDelDia> crear(
            @Valid @RequestBody SolicitudMenuDelDia solicitud) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(servicioMenuDelDia.crear(solicitud));
    }

    @PostMapping("/{id}/publicar")
    public RespuestaMenuDelDia publicar(@PathVariable Long id) {
        return servicioMenuDelDia.publicar(id);
    }

    @GetMapping("/{id}/productos")
    public List<RespuestaProducto> listarProductos(@PathVariable Long id) {
        return servicioMenuDelDia.listarProductos(id);
    }

    @PostMapping("/{id}/productos")
    public ResponseEntity<RespuestaProducto> agregarProducto(
            @PathVariable Long id, @Valid @RequestBody SolicitudMenuDelDiaProducto solicitud) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(servicioMenuDelDia.agregarProducto(id, solicitud));
    }

    @PutMapping("/{id}/productos/{productoId}")
    public RespuestaProducto actualizarProducto(
            @PathVariable Long id, @PathVariable Long productoId,
            @Valid @RequestBody SolicitudActualizacionMenuDelDiaProducto solicitud) {
        return servicioMenuDelDia.actualizarProducto(id, productoId, solicitud);
    }
}
