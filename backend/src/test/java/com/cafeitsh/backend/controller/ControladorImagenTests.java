package com.cafeitsh.backend.controller;

import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.repository.CategoriaRepository;
import com.cafeitsh.backend.repository.ProductoRepository;
import com.cafeitsh.backend.repository.UsuarioRepository;
import com.cafeitsh.backend.service.ServicioImagenProducto;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Pruebas de integración de la carga y servido de imágenes de producto
 * (spec 013): subida solo ADMIN, validaciones de tipo, servido público
 * y 401/403/404. Corren contra PostgreSQL real.
 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class ControladorImagenTests {

    private static final String CONTRASENA = "ClaveSegura123!";
    private static final String SUFIJO = String.valueOf(System.nanoTime());
    private static final byte[] IMAGEN_PRUEBA =
            "contenido-de-imagen-de-prueba".getBytes(StandardCharsets.UTF_8);

    @Autowired
    private MockMvc mockMvc;

    private final ObjectMapper om = new ObjectMapper();

    @Autowired
    private UsuarioRepository usuarios;

    @Autowired
    private CategoriaRepository categorias;

    @Autowired
    private ProductoRepository productos;

    @Autowired
    private ServicioImagenProducto servicioImagen;

    @Autowired
    private PasswordEncoder codificador;

    /** Archivo generado en cada prueba: se borra para no acumular basura. */
    private String archivoSubido;

    @AfterEach
    void limpiar() {
        if (archivoSubido != null) {
            servicioImagen.borrarImagen(archivoSubido);
            archivoSubido = null;
        }
    }

    // ------------------------------------------------------------------
    // Subida y servido
    // ------------------------------------------------------------------

    @Test
    void adminSubeImagenYElMenuLaMuestraYPublicamenteLaSirve() throws Exception {
        String token = tokenAdmin();
        String categoriaId = crearCategoria(token, "Imágenes" + SUFIJO);
        String productoId = crearProducto(token, categoriaId, "Latte con imagen " + SUFIJO);

        // Sin imagen: el menú muestra null y el servido responde 404.
        mockMvc.perform(get("/api/imagenes/productos/" + productoId))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.mensaje").value("Imagen no encontrada"));

        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "latte.png", MediaType.IMAGE_PNG_VALUE, IMAGEN_PRUEBA);

        String respuesta = mockMvc.perform(multipart("/api/productos/" + productoId + "/imagen")
                        .file(archivo)
                        .header("Authorization", cabecera(token)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.imagen").isNotEmpty())
                .andReturn().getResponse().getContentAsString();
        archivoSubido = om.readTree(respuesta).get("imagen").asText();

        // El servido público devuelve los bytes con su tipo.
        byte[] servido = mockMvc.perform(get("/api/imagenes/productos/" + productoId))
                .andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith(MediaType.IMAGE_PNG))
                .andReturn().getResponse().getContentAsByteArray();
        assertThat(servido).isEqualTo(IMAGEN_PRUEBA);

        // El menú público (Sprint 1) ahora incluye el campo `imagen`.
        JsonNode menu = obtenerJson("/api/menu/productos");
        JsonNode publicado = buscarPorNombre(menu, "Latte con imagen " + SUFIJO);
        assertThat(publicado).isNotNull();
        assertThat(publicado.get("imagen").asText()).isEqualTo(archivoSubido);
    }

    @Test
    void reemplazarLaImagenResponde200YBorraElArchivoAnterior() throws Exception {
        String token = tokenAdmin();
        String categoriaId = crearCategoria(token, "Reemplazo" + SUFIJO);
        String productoId = crearProducto(token, categoriaId, "Moka " + SUFIJO);

        MockMultipartFile primera = new MockMultipartFile(
                "archivo", "uno.png", MediaType.IMAGE_PNG_VALUE, "primera".getBytes());
        String primeraRespuesta = mockMvc.perform(
                        multipart("/api/productos/" + productoId + "/imagen")
                                .file(primera)
                                .header("Authorization", cabecera(token)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        String nombreViejo = om.readTree(primeraRespuesta).get("imagen").asText();

        MockMultipartFile segunda = new MockMultipartFile(
                "archivo", "dos.png", MediaType.IMAGE_PNG_VALUE, "segunda".getBytes());
        String segundaRespuesta = mockMvc.perform(
                        multipart("/api/productos/" + productoId + "/imagen")
                                .file(segunda)
                                .header("Authorization", cabecera(token)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        archivoSubido = om.readTree(segundaRespuesta).get("imagen").asText();

        assertThat(archivoSubido).isNotEqualTo(nombreViejo);
        assertThat(servicioImagen.obtenerImagen(Long.parseLong(productoId)).contenido())
                .isEqualTo("segunda".getBytes());
    }

    // ------------------------------------------------------------------
    // Autorización y validaciones
    // ------------------------------------------------------------------

    @Test
    void subirImagenSinTokenDevuelve401() throws Exception {
        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "foto.png", MediaType.IMAGE_PNG_VALUE, IMAGEN_PRUEBA);

        mockMvc.perform(multipart("/api/productos/1/imagen").file(archivo))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.mensaje").value("Se requiere autenticación válida"));
    }

    @Test
    void rolesNoAdminNoPuedenSubirImagen() throws Exception {
        String[] correos = {
                "imagen.cliente." + SUFIJO + "@cafeitsh.mx",
                "imagen.caja." + SUFIJO + "@cafeitsh.mx",
                "imagen.cocina." + SUFIJO + "@cafeitsh.mx"
        };
        for (String correo : correos) {
            Rol rol = correo.contains("cliente") ? Rol.CLIENTE
                    : correo.contains("caja") ? Rol.CAJA : Rol.COCINA;
            String token = crearUsuarioDePrueba(correo, rol);
            MockMultipartFile archivo = new MockMultipartFile(
                    "archivo", "foto.png", MediaType.IMAGE_PNG_VALUE, IMAGEN_PRUEBA);

            mockMvc.perform(multipart("/api/productos/1/imagen")
                            .file(archivo)
                            .header("Authorization", cabecera(token)))
                    .andExpect(status().isForbidden())
                    .andExpect(jsonPath("$.mensaje")
                            .value("No tienes permiso para realizar esta operación"));
        }
    }

    @Test
    void subirImagenDeTipoNoPermitidoDevuelve400ConDetalle() throws Exception {
        String token = tokenAdmin();
        String categoriaId = crearCategoria(token, "Tipo inválido" + SUFIJO);
        String productoId = crearProducto(token, categoriaId, "Archivo raro " + SUFIJO);

        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "nota.txt", MediaType.TEXT_PLAIN_VALUE, "texto".getBytes());

        mockMvc.perform(multipart("/api/productos/" + productoId + "/imagen")
                        .file(archivo)
                        .header("Authorization", cabecera(token)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.mensaje")
                        .value("Tipo de archivo no permitido. Usa JPG, PNG, WebP o GIF"))
                .andExpect(jsonPath("$.campos.archivo").exists());
    }

    @Test
    void subirImagenDeProductoInexistenteDevuelve404() throws Exception {
        String token = tokenAdmin();
        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "foto.png", MediaType.IMAGE_PNG_VALUE, IMAGEN_PRUEBA);

        mockMvc.perform(multipart("/api/productos/999999999/imagen")
                        .file(archivo)
                        .header("Authorization", cabecera(token)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.mensaje").value("Producto no encontrado"));
    }

    @Test
    void pedirImagenDeProductoInexistenteDevuelve404() throws Exception {
        mockMvc.perform(get("/api/imagenes/productos/999999999"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.mensaje").value("Imagen no encontrada"));
    }

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------

    private String cabecera(String token) {
        return "Bearer " + token;
    }

    private String crearUsuarioDePrueba(String correo, Rol rol) throws Exception {
        if (usuarios.findByCorreo(correo).isEmpty()) {
            Usuario usuario = new Usuario();
            usuario.setCorreo(correo);
            usuario.setContrasena(codificador.encode(CONTRASENA));
            usuario.setNombre("Imagen " + rol);
            usuario.setRol(rol);
            usuario.setActivo(true);
            usuarios.save(usuario);
        }
        return iniciarSesion(correo);
    }

    private String tokenAdmin() throws Exception {
        String correo = "admin.imagen." + SUFIJO + "@cafeitsh.mx";
        if (usuarios.findByCorreo(correo).isEmpty()) {
            Usuario admin = new Usuario();
            admin.setCorreo(correo);
            admin.setContrasena(codificador.encode(CONTRASENA));
            admin.setNombre("Admin Imagen");
            admin.setRol(Rol.ADMIN);
            admin.setActivo(true);
            usuarios.save(admin);
        }
        return iniciarSesion(correo);
    }

    private String iniciarSesion(String correo) throws Exception {
        String respuesta = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"correo\":\"" + correo + "\","
                                + "\"contrasena\":\"" + CONTRASENA + "\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return om.readTree(respuesta).get("token").asText();
    }

    private String crearCategoria(String token, String nombre) throws Exception {
        String respuesta = mockMvc.perform(post("/api/categorias")
                        .header("Authorization", cabecera(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"" + nombre + "\"}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return om.readTree(respuesta).get("id").asText();
    }

    private String crearProducto(String token, String categoriaId, String nombre)
            throws Exception {
        String respuesta = mockMvc.perform(post("/api/productos")
                        .header("Authorization", cabecera(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"" + nombre + "\","
                                + "\"descripcion\":\"De prueba\","
                                + "\"precio\":30.00,"
                                + "\"categoriaId\":" + categoriaId + "}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return om.readTree(respuesta).get("id").asText();
    }

    private JsonNode obtenerJson(String ruta) throws Exception {
        String respuesta = mockMvc.perform(get(ruta))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return om.readTree(respuesta);
    }

    private JsonNode buscarPorNombre(JsonNode lista, String nombre) {
        for (JsonNode elemento : lista) {
            if (nombre.equals(elemento.get("nombre").asText())) {
                return elemento;
            }
        }
        return null;
    }
}
