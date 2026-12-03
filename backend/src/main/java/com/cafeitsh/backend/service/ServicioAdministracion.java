package com.cafeitsh.backend.service;

import com.cafeitsh.backend.dto.RespuestaResumenAdministracion;
import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.MenuDelDiaRepository;
import com.cafeitsh.backend.repository.PedidoRepository;
import com.cafeitsh.backend.repository.ProductoRepository;
import com.cafeitsh.backend.repository.UsuarioRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ServicioAdministracion {

    private final UsuarioRepository usuarios;
    private final ProductoRepository productos;
    private final MenuDelDiaRepository menus;
    private final PedidoRepository pedidos;

    public ServicioAdministracion(UsuarioRepository usuarios, ProductoRepository productos,
                                  MenuDelDiaRepository menus, PedidoRepository pedidos) {
        this.usuarios = usuarios;
        this.productos = productos;
        this.menus = menus;
        this.pedidos = pedidos;
    }

    @Transactional(readOnly = true)
    public RespuestaResumenAdministracion resumen(String correo) {
        Usuario usuario = usuarios.findByCorreo(correo)
                .orElseThrow(() -> new ExcepcionNegocio("Usuario no encontrado", 404));
        if (usuario.getRol() != Rol.ADMIN) {
            throw new ExcepcionNegocio("No tienes permisos para realizar esta acción", 403);
        }

        return new RespuestaResumenAdministracion(
                usuarios.count(),
                productos.count(),
                menus.count(),
                pedidos.countByArchivadoTrue());
    }
}
