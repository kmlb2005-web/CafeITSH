package com.cafeitsh.backend.controller;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Pruebas del manejo de errores por método y formato HTTP.
 *
 * Antes de este arreglo, un método no soportado caía en el manejador genérico
 * de {@code ManejadorErrores} y se respondía 500 "Error interno del servidor".
 * Ahora debe responder el código real (405 o 406) con mensaje en español.
 */
@SpringBootTest
@AutoConfigureMockMvc
class ControladorMetodosTests {

    private static final String MENSAJE_METODO =
            "Método HTTP no soportado para este recurso";

    @Autowired
    private MockMvc mockMvc;

    @Test
    void getEnLoginRespondeMetodoNoPermitido() throws Exception {
        mockMvc.perform(get("/api/auth/login"))
                .andExpect(status().isMethodNotAllowed())
                .andExpect(jsonPath("$.mensaje").value(MENSAJE_METODO));
    }

    @Test
    void getEnRegistroRespondeMetodoNoPermitido() throws Exception {
        mockMvc.perform(get("/api/auth/registro"))
                .andExpect(status().isMethodNotAllowed())
                .andExpect(jsonPath("$.mensaje").value(MENSAJE_METODO));
    }

    @Test
    void eliminarLoginRespondeMetodoNoPermitido() throws Exception {
        mockMvc.perform(delete("/api/auth/login"))
                .andExpect(status().isMethodNotAllowed())
                .andExpect(jsonPath("$.mensaje").value(MENSAJE_METODO));
    }

    @Test
    void putEnPruebaExigeAutenticacionYNoRespondeErrorInterno() throws Exception {
        // /api/prueba solo permite GET; cualquier otro método exige autenticación,
        // por lo que un PUT sin token debe ser 401 y nunca 500.
        mockMvc.perform(put("/api/prueba"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.mensaje")
                        .value("Se requiere autenticación válida"));
    }

    @Test
    void formatoDeRespuestaNoSoportadoRespondeNoAceptable() throws Exception {
        // El cliente pide XML: el estado es 406 y el cuerpo queda vacío porque
        // no existe conversor que serialice la respuesta de error en XML.
        mockMvc.perform(get("/api/menu/categorias")
                        .accept(MediaType.APPLICATION_XML))
                .andExpect(status().isNotAcceptable());
    }
}
