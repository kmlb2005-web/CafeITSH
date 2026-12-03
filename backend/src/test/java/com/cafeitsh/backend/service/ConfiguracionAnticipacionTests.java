package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.cafeitsh.backend.exception.ExcepcionNegocio;
import java.time.LocalDateTime;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest
class ConfiguracionAnticipacionTests {

    @Autowired
    private ServicioPedido servicio;

    @Test
    void configuracionUsaDiezMinutosDeAnticipacion() {
        assertThat(servicio.getTiempoPreparacionMinutos()).isEqualTo(10);
    }

    @Test
    void ventanaAceptaDiezMinutosYRechazaNueve() {
        LocalDateTime ahora = LocalDateTime.of(2026, 11, 20, 12, 0);

        servicio.validarVentanaEntrega(ahora.plusMinutes(10), ahora);

        assertThatThrownBy(() -> servicio.validarVentanaEntrega(ahora.plusMinutes(9), ahora))
                .isInstanceOf(ExcepcionNegocio.class)
                .satisfies(error -> assertThat(((ExcepcionNegocio) error).getEstadoHttp()).isEqualTo(400));
    }
}
