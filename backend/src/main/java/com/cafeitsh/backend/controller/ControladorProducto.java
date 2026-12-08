package com.cafeitsh.backend.controller;

import com.cafeitsh.backend.dto.RespuestaProducto;
import com.cafeitsh.backend.dto.SolicitudActualizacionProducto;
import com.cafeitsh.backend.dto.SolicitudProducto;
import com.cafeitsh.backend.service.ServicioImagenProducto;
import com.cafeitsh.backend.service.ServicioProducto;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/**
 * CRUD de productos. Protegido por rol ADMIN en ConfiguracionSeguridad.
 */
@RestController
@RequestMapping("/api/productos")
public class ControladorProducto {

    private final ServicioProducto servicioProducto;
    private final ServicioImagenProducto servicioImagen;

    public ControladorProducto(ServicioProducto servicioProducto,
                               ServicioImagenProducto servicioImagen) {
        this.servicioProducto = servicioProducto;
        this.servicioImagen = servicioImagen;
    }

    /** Listado completo (incluye no disponibles) para administración. */
    @GetMapping
    public List<RespuestaProducto> listar(@RequestParam(name = "nombre", required = false)
                                          String nombre) {
        return servicioProducto.listar(nombre);
    }

    @PostMapping
    public ResponseEntity<RespuestaProducto> crear(
            @Valid @RequestBody SolicitudProducto solicitud) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(servicioProducto.crear(solicitud));
    }

    @PutMapping("/{id}")
    public RespuestaProducto actualizar(
            @PathVariable Long id, @Valid @RequestBody SolicitudActualizacionProducto solicitud) {
        return servicioProducto.actualizar(id, solicitud);
    }

    /** Desactivación lógica. Idempotente. */
    @PutMapping("/{id}/desactivar")
    public RespuestaProducto desactivar(@PathVariable Long id) {
        return servicioProducto.desactivar(id);
    }

    /**
     * Carga de imagen del producto (spec 013): multipart con el campo
     * `archivo`. Reemplaza la imagen anterior. Solo ADMIN (regla
     * existente de `/api/productos/**` en ConfiguracionSeguridad).
     */
    @PostMapping("/{id}/imagen")
    public RespuestaProducto subirImagen(@PathVariable Long id,
                                         @RequestParam("archivo") MultipartFile archivo) {
        return servicioImagen.subirImagen(id, archivo);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminar(@PathVariable Long id) {
        servicioProducto.eliminar(id);
        return ResponseEntity.noContent().build();
    }
}
