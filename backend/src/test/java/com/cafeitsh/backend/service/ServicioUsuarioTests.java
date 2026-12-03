package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.cafeitsh.backend.dto.SolicitudActualizacionUsuario;
import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.PagoRepository;
import com.cafeitsh.backend.repository.PedidoRepository;
import com.cafeitsh.backend.repository.UsuarioRepository;
import java.util.Optional;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.password.PasswordEncoder;

@ExtendWith(MockitoExtension.class)
class ServicioUsuarioTests {

    @Mock
    private UsuarioRepository repositorioUsuarios;

    @Mock
    private PasswordEncoder codificador;

    @Mock
    private PedidoRepository repositorioPedidos;

    @Mock
    private PagoRepository repositorioPagos;

    private ServicioUsuario servicio;

    @BeforeEach
    void configurar() {
        servicio = new ServicioUsuario(
                repositorioUsuarios, codificador, repositorioPedidos, repositorioPagos);
    }

    @AfterEach
    void limpiarSeguridad() {
        SecurityContextHolder.clearContext();
    }

    private Usuario usuario(String correo) {
        Usuario usuario = new Usuario();
        usuario.setNombre("Usuario de prueba");
        usuario.setCorreo(correo);
        usuario.setContrasena("hash");
        usuario.setRol(Rol.CLIENTE);
        usuario.setActivo(true);
        return usuario;
    }

    private void autenticarComo(String correo) {
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(correo, null, java.util.List.of()));
    }

    private void expectarEstado(Runnable operacion, int estado, String mensaje) {
        assertThatThrownBy(operacion::run)
                .isInstanceOf(ExcepcionNegocio.class)
                .hasMessageContaining(mensaje)
                .satisfies(ex -> assertThat(((ExcepcionNegocio) ex).getEstadoHttp())
                        .isEqualTo(estado));
    }

    @Test
    void eliminarCuentaProtegidaDevuelve403() {
        when(repositorioUsuarios.findById(1L))
                .thenReturn(Optional.of(usuario("admin@cafeitsh.mx")));

        expectarEstado(() -> servicio.eliminar(1L), 403, "cuenta protegida");

        verify(repositorioUsuarios, never()).delete(any());
    }

    @Test
    void eliminarPropiaCuentaDevuelve403() {
        when(repositorioUsuarios.findById(2L))
                .thenReturn(Optional.of(usuario("otro.admin@cafeitsh.mx")));
        autenticarComo("otro.admin@cafeitsh.mx");

        expectarEstado(() -> servicio.eliminar(2L), 403, "tu propia cuenta");

        verify(repositorioUsuarios, never()).delete(any());
    }

    @Test
    void eliminarUsuarioConPedidosDevuelve409() {
        when(repositorioUsuarios.findById(3L))
                .thenReturn(Optional.of(usuario("cliente.con.pedido@cafeitsh.mx")));
        when(repositorioPedidos.existsByUsuario_Id(3L)).thenReturn(true);

        expectarEstado(() -> servicio.eliminar(3L), 409, "pedidos o pagos registrados");

        verify(repositorioUsuarios, never()).delete(any());
    }

    @Test
    void eliminarUsuarioQueCanceloPedidosDevuelve409() {
        when(repositorioUsuarios.findById(4L))
                .thenReturn(Optional.of(usuario("caja.con.cancelacion@cafeitsh.mx")));
        when(repositorioPedidos.existsByUsuario_Id(4L)).thenReturn(false);
        when(repositorioPedidos.existsByCanceladoPor_Id(4L)).thenReturn(true);

        expectarEstado(() -> servicio.eliminar(4L), 409, "pedidos o pagos registrados");

        verify(repositorioUsuarios, never()).delete(any());
    }

    @Test
    void eliminarUsuarioQueRegistroPagosDevuelve409() {
        when(repositorioUsuarios.findById(5L))
                .thenReturn(Optional.of(usuario("caja.con.pago@cafeitsh.mx")));
        when(repositorioPedidos.existsByUsuario_Id(5L)).thenReturn(false);
        when(repositorioPedidos.existsByCanceladoPor_Id(5L)).thenReturn(false);
        when(repositorioPagos.existsByRegistradoPor_Id(5L)).thenReturn(true);

        expectarEstado(() -> servicio.eliminar(5L), 409, "pedidos o pagos registrados");

        verify(repositorioUsuarios, never()).delete(any());
    }

    @Test
    void eliminarUsuarioSinDependenciasBorraLaFila() {
        Usuario usuario = usuario("cuenta.eliminable@cafeitsh.mx");
        when(repositorioUsuarios.findById(6L)).thenReturn(Optional.of(usuario));
        when(repositorioPedidos.existsByUsuario_Id(6L)).thenReturn(false);
        when(repositorioPedidos.existsByCanceladoPor_Id(6L)).thenReturn(false);
        when(repositorioPagos.existsByRegistradoPor_Id(6L)).thenReturn(false);
        autenticarComo("admin@cafeitsh.mx");

        servicio.eliminar(6L);

        verify(repositorioUsuarios).delete(usuario);
    }

    @Test
    void eliminarUsuarioInexistenteDevuelve404() {
        when(repositorioUsuarios.findById(99L)).thenReturn(Optional.empty());

        expectarEstado(() -> servicio.eliminar(99L), 404, "Usuario no encontrado");
    }

    @Test
    void cambiarCorreoDeCuentaProtegidaDevuelve403() {
        Usuario protegida = usuario("caja@cafeitsh.mx");
        when(repositorioUsuarios.findById(7L)).thenReturn(Optional.of(protegida));
        when(repositorioUsuarios.existsByCorreo("otra.caja@cafeitsh.mx")).thenReturn(false);

        expectarEstado(() -> servicio.actualizar(7L, new SolicitudActualizacionUsuario(
                "Caja", "otra.caja@cafeitsh.mx", Rol.CAJA, true)),
                403, "cuenta protegida");

        verify(repositorioUsuarios, never()).save(any());
    }
}
