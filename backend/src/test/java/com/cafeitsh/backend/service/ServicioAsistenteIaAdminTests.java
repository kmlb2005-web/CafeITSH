package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import com.cafeitsh.backend.dto.MensajeChatIa;
import com.cafeitsh.backend.dto.RespuestaChatIa;
import com.cafeitsh.backend.dto.RespuestaResumenIa;
import com.cafeitsh.backend.dto.SolicitudChatIa;
import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.exception.ExcepcionNegocio;
import com.cafeitsh.backend.repository.UsuarioRepository;
import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import tools.jackson.databind.ObjectMapper;

@ExtendWith(MockitoExtension.class)
class ServicioAsistenteIaAdminTests {

    @Mock
    private ServicioAnaliticaIa analiticaIa;
    @Mock
    private ClienteOpenRouter clienteOpenRouter;
    @Mock
    private UsuarioRepository usuarios;

    private ServicioAsistenteIaAdmin servicio;

    @BeforeEach
    void preparar() {
        servicio = new ServicioAsistenteIaAdmin(analiticaIa, clienteOpenRouter, usuarios, new ObjectMapper(), new FiltroTemaAsistenteIa(), 10, 1200);
    }

    @Test
    void resumenRechazaNoAdmin() {
        Usuario usuario = new Usuario();
        usuario.setRol(Rol.CAJA);
        when(usuarios.findByCorreo("caja@cafeitsh.mx")).thenReturn(Optional.of(usuario));

        assertThatThrownBy(() -> servicio.obtenerResumen("caja@cafeitsh.mx", null, null))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(e -> assertThat(((ExcepcionNegocio) e).getEstadoHttp()).isEqualTo(403));
    }

    @Test
    void chatUsaContextoAgregadoYDevuelveRespuesta() {
        Usuario admin = new Usuario();
        admin.setRol(Rol.ADMIN);
        when(usuarios.findByCorreo("admin@cafeitsh.mx")).thenReturn(Optional.of(admin));
        RespuestaResumenIa resumen = new RespuestaResumenIa(
                "2026-11-01", "2026-11-30", "America/Mexico_City",
                5, new BigDecimal("100.00"), new BigDecimal("20.00"),
                1, new BigDecimal("15.00"), 2, List.of(), List.of(),
                "nota");
        when(analiticaIa.obtenerResumen(any(), any())).thenReturn(resumen);
        when(clienteOpenRouter.generarRespuesta(any(), anyList())).thenReturn("Respuesta IA");

        SolicitudChatIa solicitud = new SolicitudChatIa("¿Cómo van las ventas?", List.of(new MensajeChatIa("usuario", "hola")));
        RespuestaChatIa respuesta = servicio.conversar("admin@cafeitsh.mx", solicitud);

        assertThat(respuesta.respuesta()).isEqualTo("Respuesta IA");
        assertThat(respuesta.resumenContexto().pedidosConsideradosVenta()).isEqualTo(5);
        verify(clienteOpenRouter).generarRespuesta(any(), anyList());
    }

    @Test
    void chatFueraDeTemaDevuelveMensajeFijoSinLlamarAlModelo() {
        adminConectado();

        RespuestaChatIa respuesta = servicio.conversar(
                "admin@cafeitsh.mx",
                new SolicitudChatIa("¿Quién descubrió América?", List.of()));

        assertThat(respuesta.respuesta()).isEqualTo(ServicioAsistenteIaAdmin.MENSAJE_FUERA_DE_TEMA);
        assertThat(respuesta.resumenContexto()).isNull();
        assertThat(respuesta.generadoEn()).isNotBlank();
        verifyNoInteractions(clienteOpenRouter, analiticaIa);
    }

    @Test
    void chatDelNegocioRefuerzaElAlcanceEnElPrompt() {
        adminConectado();
        when(analiticaIa.obtenerResumen(any(), any())).thenReturn(resumenDePrueba());
        when(clienteOpenRouter.generarRespuesta(any(), anyList())).thenReturn("Respuesta IA");

        servicio.conversar("admin@cafeitsh.mx", new SolicitudChatIa("¿Cómo van las ventas?", List.of()));

        ArgumentCaptor<String> sistema = ArgumentCaptor.forClass(String.class);
        verify(clienteOpenRouter).generarRespuesta(sistema.capture(), anyList());
        assertThat(sistema.getValue())
                .contains("contexto de la aplicación")
                .contains(ServicioAsistenteIaAdmin.MENSAJE_FUERA_DE_TEMA);
    }

    private void adminConectado() {
        Usuario admin = new Usuario();
        admin.setRol(Rol.ADMIN);
        when(usuarios.findByCorreo("admin@cafeitsh.mx")).thenReturn(Optional.of(admin));
    }

    private RespuestaResumenIa resumenDePrueba() {
        return new RespuestaResumenIa(
                "2026-11-01", "2026-11-30", "America/Mexico_City",
                5, new BigDecimal("100.00"), new BigDecimal("20.00"),
                1, new BigDecimal("15.00"), 2, List.of(), List.of(),
                "nota");
    }
}
