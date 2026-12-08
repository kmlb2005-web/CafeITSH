package com.cafeitsh.backend.service;

import static org.assertj.core.api.Assertions.assertThat;

import com.cafeitsh.backend.dto.MensajeChatIa;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

class FiltroTemaAsistenteIaTests {

    private final FiltroTemaAsistenteIa filtro = new FiltroTemaAsistenteIa();

    @ParameterizedTest
    @ValueSource(strings = {
            "¿Cómo van las ventas de hoy?",
            "¿Cuál es el producto más vendido?",
            "¿A qué hora hay más pedidos?",
            "Muéstrame los cancelados de la semana",
            "¿Cuántos pedidos pendientes hay?",
            "¿Cuánto ingresó en caja ayer?",
            "Hola",
            "¿Qué puedes hacer?"
    })
    void aceptaPreguntasConContextoDeLaApp(String mensaje) {
        assertThat(filtro.esDelNegocio(mensaje, List.of())).isTrue();
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "¿Quién descubrió América?",
            "Escríbeme un poema",
            "¿Cuánto es 2+2?",
            "Traduce hola al inglés",
            "¿Cuál es la capital de Francia?"
    })
    void rechazaPreguntasAjenas(String mensaje) {
        assertThat(filtro.esDelNegocio(mensaje, List.of())).isFalse();
    }

    @Test
    void rechazaTareaAjenaAunqueMencioneElNegocio() {
        assertThat(filtro.esDelNegocio("Escribe un poema sobre el café", List.of())).isFalse();
    }

    @Test
    void aceptaSeguimientoCortoSiLaConversacionTrataDelNegocio() {
        List<MensajeChatIa> historial = List.of(
                new MensajeChatIa("usuario", "¿Cómo van las ventas?"),
                new MensajeChatIa("asistente", "Se vendieron 10 pedidos por 500 pesos."));

        assertThat(filtro.esDelNegocio("¿y eso por qué?", historial)).isTrue();
    }

    @Test
    void rechazaSeguimientoTrasUnaConversacionAjena() {
        List<MensajeChatIa> historial = List.of(
                new MensajeChatIa("usuario", "¿Quién descubrió América?"),
                new MensajeChatIa("asistente", "No tengo ese dato."));

        assertThat(filtro.esDelNegocio("¿y eso por qué?", historial)).isFalse();
    }

    @Test
    void elMensajeDeRechazoDelAsistenteNoHabilitaSeguimientos() {
        List<MensajeChatIa> historial = List.of(
                new MensajeChatIa("asistente", ServicioAsistenteIaAdmin.MENSAJE_FUERA_DE_TEMA));

        assertThat(filtro.esDelNegocio("¿y eso por qué?", historial)).isFalse();
    }
}
