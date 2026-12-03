package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.when;

import com.cafeitsh.backend.dto.RespuestaResumenAdministracion;
import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.MenuDelDiaRepository;
import com.cafeitsh.backend.repository.PedidoRepository;
import com.cafeitsh.backend.repository.ProductoRepository;
import com.cafeitsh.backend.repository.UsuarioRepository;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class ServicioAdministracionTests {

    @Mock
    private UsuarioRepository usuarios;
    @Mock
    private ProductoRepository productos;
    @Mock
    private MenuDelDiaRepository menus;
    @Mock
    private PedidoRepository pedidos;

    private ServicioAdministracion servicio;

    @BeforeEach
    void configurar() {
        servicio = new ServicioAdministracion(usuarios, productos, menus, pedidos);
    }

    @Test
    void resumenDevuelveTotalesParaAdministrador() {
        when(usuarios.findByCorreo("admin@cafeitsh.mx"))
                .thenReturn(Optional.of(usuario(Rol.ADMIN)));
        when(usuarios.count()).thenReturn(5L);
        when(productos.count()).thenReturn(12L);
        when(menus.count()).thenReturn(2L);
        when(pedidos.countByArchivadoTrue()).thenReturn(7L);

        RespuestaResumenAdministracion respuesta = servicio.resumen("admin@cafeitsh.mx");

        assertThat(respuesta.usuarios()).isEqualTo(5L);
        assertThat(respuesta.productos()).isEqualTo(12L);
        assertThat(respuesta.menuDelDia()).isEqualTo(2L);
        assertThat(respuesta.pedidosArchivados()).isEqualTo(7L);
    }

    @Test
    void resumenRechazaRolQueNoEsAdministrador() {
        when(usuarios.findByCorreo("caja@cafeitsh.mx"))
                .thenReturn(Optional.of(usuario(Rol.CAJA)));

        assertThatThrownBy(() -> servicio.resumen("caja@cafeitsh.mx"))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(403));
    }

    @Test
    void resumenRechazaUsuarioInexistente() {
        when(usuarios.findByCorreo("ausente@cafeitsh.mx")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> servicio.resumen("ausente@cafeitsh.mx"))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(404));
    }

    private Usuario usuario(Rol rol) {
        Usuario usuario = new Usuario();
        usuario.setCorreo("usuario@cafeitsh.mx");
        usuario.setNombre("Usuario");
        usuario.setRol(rol);
        usuario.setActivo(true);
        return usuario;
    }
}
