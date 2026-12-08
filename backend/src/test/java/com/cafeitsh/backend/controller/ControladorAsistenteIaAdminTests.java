package com.cafeitsh.backend.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.repository.UsuarioRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import com.cafeitsh.backend.service.ClienteOpenRouter;
import com.cafeitsh.backend.service.ServicioAsistenteIaAdmin;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@SpringBootTest
@AutoConfigureMockMvc
class ControladorAsistenteIaAdminTests {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private UsuarioRepository usuarios;
    @Autowired
    private PasswordEncoder codificador;

    @MockitoBean
    private ClienteOpenRouter clienteOpenRouter;

    private final ObjectMapper om = new ObjectMapper();
    private final java.util.List<String> correosCreados = new java.util.ArrayList<>();

    @AfterEach
    void limpiar() {
        for (String correo : correosCreados) {
            usuarios.findByCorreo(correo).ifPresent(usuarios::delete);
        }
        correosCreados.clear();
    }

    @Test
    void resumenRequiereAdmin() throws Exception {
        String tokenCaja = crearUsuarioYToken("Caja IA", "caja-ia@cafeitsh.mx", Rol.CAJA);
        mockMvc.perform(get("/api/administracion/ia/resumen")
                        .header("Authorization", "Bearer " + tokenCaja))
                .andExpect(status().isForbidden());
    }

    @Test
    void adminPuedeConsultarResumenYChat() throws Exception {
        when(clienteOpenRouter.generarRespuesta(any(), anyList())).thenReturn("Respuesta de prueba");
        String tokenAdmin = crearUsuarioYToken("Admin IA", "admin-ia@cafeitsh.mx", Rol.ADMIN);

        mockMvc.perform(get("/api/administracion/ia/resumen")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isOk());

        MvcResult chat = mockMvc.perform(post("/api/administracion/ia/chat")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"mensaje\":\"¿Cómo van las ventas?\"}"))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode json = om.readTree(chat.getResponse().getContentAsString());
        assertThat(json.path("respuesta").asText()).isEqualTo("Respuesta de prueba");
    }

    @Test
    void chatFueraDeTemaRespondeMensajeFijoSinLlamarAlModelo() throws Exception {
        String tokenAdmin = crearUsuarioYToken("Admin Tema", "admin-tema@cafeitsh.mx", Rol.ADMIN);

        MvcResult chat = mockMvc.perform(post("/api/administracion/ia/chat")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"mensaje\":\"¿Quién descubrió América?\"}"))
                .andExpect(status().isOk())
                .andReturn();

        JsonNode json = om.readTree(chat.getResponse().getContentAsString());
        assertThat(json.path("respuesta").asText())
                .isEqualTo(ServicioAsistenteIaAdmin.MENSAJE_FUERA_DE_TEMA);
        verifyNoInteractions(clienteOpenRouter);
    }

    private String crearUsuarioYToken(String nombre, String correo, Rol rol) throws Exception {
        correosCreados.add(correo);
        Usuario usuario = new Usuario();
        usuario.setNombre(nombre);
        usuario.setCorreo(correo);
        usuario.setContrasena(codificador.encode("Password123!"));
        usuario.setRol(rol);
        usuario.setActivo(true);
        usuarios.save(usuario);

        MvcResult login = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"correo\":\"" + correo + "\",\"contrasena\":\"Password123!\"}"))
                .andExpect(status().isOk())
                .andReturn();
        return om.readTree(login.getResponse().getContentAsString()).path("token").asText();
    }
}
