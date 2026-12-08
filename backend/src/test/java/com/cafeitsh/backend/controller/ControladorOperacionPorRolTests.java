package com.cafeitsh.backend.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assumptions.assumeTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.cafeitsh.backend.entity.Categoria;
import com.cafeitsh.backend.entity.Pedido;
import com.cafeitsh.backend.entity.Producto;
import com.cafeitsh.backend.entity.Rol;
import com.cafeitsh.backend.entity.Usuario;
import com.cafeitsh.backend.repository.CategoriaRepository;
import com.cafeitsh.backend.repository.PedidoRepository;
import com.cafeitsh.backend.repository.ProductoRepository;
import com.cafeitsh.backend.repository.UsuarioRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

@SpringBootTest(properties = {
        "cafeitsh.horario-apertura=00:00",
        "cafeitsh.horario-cierre=23:59",
        "cafeitsh.tiempo-preparacion-minutos=15",
        "cafeitsh.margen-cierre-minutos=15"
})
@AutoConfigureMockMvc
@Transactional
class ControladorOperacionPorRolTests {

    private static final String CONTRASENA = "ClaveSegura123!";
    private static final String SUFIJO = String.valueOf(System.nanoTime());
    private static final ZoneId ZONA = ZoneId.of("America/Mexico_City");
    private static final DateTimeFormatter FORMATO = DateTimeFormatter.ISO_LOCAL_DATE_TIME;
    private static final LocalDate FECHA_MENU = LocalDate.now(ZONA)
            .plusDays(2000 + Math.abs(System.nanoTime() % 365));

    @Autowired private MockMvc mockMvc;
    private final ObjectMapper om = new ObjectMapper();
    @Autowired private UsuarioRepository usuarios;
    @Autowired private CategoriaRepository categorias;
    @Autowired private ProductoRepository productos;
    @Autowired private PedidoRepository pedidos;
    @Autowired private PasswordEncoder codificador;

    @Test
    void administradorGestionaMenuDelDiaYConsultaPublicaAplicaPrecios() throws Exception {
        String tokenAdmin = crearUsuarioYToken("operacion.admin." + SUFIJO + "@cafeitsh.mx", "Admin", Rol.ADMIN);
        String tokenCliente = crearUsuarioYToken("operacion.cliente." + SUFIJO + "@cafeitsh.mx", "Cliente", Rol.CLIENTE);
        String nombreVisible = "Menú café " + SUFIJO;
        String nombreOculto = "Menú pan " + SUFIJO;
        Producto visible = crearProductoDisponible(nombreVisible, "18.00");
        Producto oculto = crearProductoDisponible(nombreOculto, "10.00");

        String respuestaCreacion = mockMvc.perform(post("/api/menu/dia")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"fecha\":\"" + FECHA_MENU + "\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.fecha").value(FECHA_MENU.toString()))
                .andExpect(jsonPath("$.publicado").value(false))
                .andReturn().getResponse().getContentAsString();
        long menuId = om.readTree(respuestaCreacion).get("id").asLong();

        mockMvc.perform(post("/api/menu/dia/" + menuId + "/productos")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"productoId\":" + visible.getId()
                                + ",\"precio\":12.50,\"especial\":true,\"disponible\":true}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.precio").value(12.50))
                .andExpect(jsonPath("$.especial").value(true));

        mockMvc.perform(post("/api/menu/dia/" + menuId + "/productos")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"productoId\":" + oculto.getId()
                                + ",\"precio\":8.00,\"especial\":false,\"disponible\":false}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.disponible").value(false));

        mockMvc.perform(post("/api/menu/dia/" + menuId + "/publicar")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.publicado").value(true));

        mockMvc.perform(get("/api/menu/dia")
                        .param("fecha", FECHA_MENU.toString()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.productos.length()").value(1))
                .andExpect(jsonPath("$.productos[0].nombre").value(nombreVisible))
                .andExpect(jsonPath("$.productos[0].precio").value(12.50))
                .andExpect(jsonPath("$.productos[0].especial").value(true));

        mockMvc.perform(get("/api/menu/dia/" + menuId + "/productos")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2));

        mockMvc.perform(get("/api/menu/dia/" + menuId + "/productos")
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/menu/dia/" + menuId + "/publicar")
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isForbidden());
    }

    @Test
    void clientePuedePagarSimuladoYSoloClientePuedeHacerlo() throws Exception {
        String tokenCliente = crearUsuarioYToken("simulado.cliente." + SUFIJO + "@cafeitsh.mx", "Cliente", Rol.CLIENTE);
        String tokenCaja = crearUsuarioYToken("simulado.caja." + SUFIJO + "@cafeitsh.mx", "Caja", Rol.CAJA);
        Producto producto = crearProductoDisponible("Simulado " + SUFIJO, "30.00");
        long pedidoId = crearPedido(tokenCliente, producto.getId());

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/pago-simulado")
                        .header("Authorization", "Bearer " + tokenCaja))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/pago-simulado")
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.estado").value("PAGADO"))
                .andExpect(jsonPath("$.pago.metodoPago").value("SIMULADO"))
                .andExpect(jsonPath("$.pago.monto").value(30.00));

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/pago-simulado")
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isConflict());
    }

    @Test
    void cajaCreaPedidoDeMostradorPagadoEnEfectivo() throws Exception {
        String tokenCaja = crearUsuarioYToken("mostrador.caja." + SUFIJO + "@cafeitsh.mx", "Caja", Rol.CAJA);
        String tokenCliente = crearUsuarioYToken("mostrador.cliente." + SUFIJO + "@cafeitsh.mx", "Cliente", Rol.CLIENTE);
        Producto producto = crearProductoDisponible("Mostrador " + SUFIJO, "25.00");

        mockMvc.perform(post("/api/caja/pedidos")
                        .header("Authorization", "Bearer " + tokenCliente)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"clienteNombre\":\"Ana\",\"items\":[{\"productoId\":"
                                + producto.getId() + ",\"cantidad\":2}]}"))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/caja/pedidos")
                        .header("Authorization", "Bearer " + tokenCaja)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"clienteNombre\":\"Ana\",\"items\":[{\"productoId\":"
                                + producto.getId() + ",\"cantidad\":2}]}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.estado").value("PAGADO"))
                .andExpect(jsonPath("$.tipo").value("MOSTRADOR"))
                .andExpect(jsonPath("$.clienteNombre").value("Ana"))
                .andExpect(jsonPath("$.total").value(50.00))
                .andExpect(jsonPath("$.pago.metodoPago").value("EFECTIVO"));
    }

    @Test
    void administradorPuedeConsultarPedidosArchivados() throws Exception {
        String tokenCliente = crearUsuarioYToken("archivo.cliente." + SUFIJO + "@cafeitsh.mx", "Cliente", Rol.CLIENTE);
        String tokenAdmin = crearUsuarioYToken("archivo.admin." + SUFIJO + "@cafeitsh.mx", "Admin", Rol.ADMIN);
        Producto producto = crearProductoDisponible("Archivo " + SUFIJO, "10.00");
        long pedidoId = crearPedido(tokenCliente, producto.getId());

        Pedido pedido = pedidos.findById(pedidoId).orElseThrow();
        pedido.setArchivado(true);
        pedidos.save(pedido);

        mockMvc.perform(get("/api/pedidos/" + pedidoId)
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isNotFound());

        mockMvc.perform(get("/api/pedidos")
                        .param("archivado", "true")
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isForbidden());

        String archivados = mockMvc.perform(get("/api/administracion/pedidos")
                        .param("archivado", "true")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(idsDeRespuesta(archivados)).contains(pedidoId);

        String vigentes = mockMvc.perform(get("/api/administracion/pedidos")
                        .param("archivado", "false")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(idsDeRespuesta(vigentes)).doesNotContain(pedidoId);

        String delCliente = mockMvc.perform(get("/api/pedidos")
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(idsDeRespuesta(delCliente)).doesNotContain(pedidoId);
    }

    @Test
    void resumenDeAdministracionSoloParaAdministrador() throws Exception {
        String tokenAdmin = crearUsuarioYToken("resumen.admin." + SUFIJO + "@cafeitsh.mx", "Admin", Rol.ADMIN);
        String tokenCaja = crearUsuarioYToken("resumen.caja." + SUFIJO + "@cafeitsh.mx", "Caja", Rol.CAJA);

        mockMvc.perform(get("/api/administracion/resumen")
                        .header("Authorization", "Bearer " + tokenCaja))
                .andExpect(status().isForbidden());

        mockMvc.perform(get("/api/administracion/resumen")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.usuarios").isNumber())
                .andExpect(jsonPath("$.productos").isNumber())
                .andExpect(jsonPath("$.menuDelDia").isNumber())
                .andExpect(jsonPath("$.pedidosArchivados").isNumber());
    }

    @Test
    void administradorNoCobraCancelaNiTransicionaPedidos() throws Exception {
        String tokenAdmin = crearUsuarioYToken("operacion.sinoperar.admin." + SUFIJO + "@cafeitsh.mx",
                "Admin", Rol.ADMIN);
        String tokenCliente = crearUsuarioYToken("operacion.sinoperar.cliente." + SUFIJO + "@cafeitsh.mx",
                "Cliente", Rol.CLIENTE);
        Producto producto = crearProductoDisponible("Sin operar " + SUFIJO, "20.00");
        long pedidoId = crearPedido(tokenCliente, producto.getId());

        mockMvc.perform(post("/api/caja/pedidos")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"clienteNombre\":\"Ana\",\"items\":[{\"productoId\":"
                                + producto.getId() + ",\"cantidad\":1}]}"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.mensaje").value("No tienes permiso para realizar esta operación"));

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/pago")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"metodoPago\":\"EFECTIVO\"}"))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/pago-simulado")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/cancelar")
                        .header("Authorization", "Bearer " + tokenAdmin)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"motivoCancelacion\":\"No corresponde\"}"))
                .andExpect(status().isForbidden());

        mockMvc.perform(get("/api/cocina/pedidos")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/en-preparacion")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/listo")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/pedidos/" + pedidoId + "/entregado")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        mockMvc.perform(get("/api/pedidos/" + pedidoId)
                        .header("Authorization", "Bearer " + tokenCliente))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.estado").value("PENDIENTE"));
    }

    @Test
    void adminNoConsultaCorteNiCocina() throws Exception {
        String tokenAdmin = crearUsuarioYToken("operacion.corte.admin." + SUFIJO + "@cafeitsh.mx", "Admin", Rol.ADMIN);

        mockMvc.perform(get("/api/caja/corte")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        mockMvc.perform(get("/api/cocina/pedidos")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());
    }

    @Test
    void eliminacionFisicaSoloAdminRespetaProtegidosYDependencias() throws Exception {
        String correoAdmin = "eliminar.admin." + SUFIJO + "@cafeitsh.mx";
        String correoCaja = "eliminar.caja." + SUFIJO + "@cafeitsh.mx";
        String correoCliente = "eliminar.cliente." + SUFIJO + "@cafeitsh.mx";
        String tokenAdmin = crearUsuarioYToken(correoAdmin, "Admin", Rol.ADMIN);
        String tokenCaja = crearUsuarioYToken(correoCaja, "Caja", Rol.CAJA);
        String tokenCliente = crearUsuarioYToken(correoCliente, "Cliente", Rol.CLIENTE);
        Producto producto = crearProductoDisponible("Eliminar " + SUFIJO, "12.00");
        Long categoriaId = producto.getCategoria().getId();

        mockMvc.perform(delete("/api/productos/" + producto.getId())
                        .header("Authorization", "Bearer " + tokenCaja))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/categorias/" + categoriaId)
                        .header("Authorization", "Bearer " + tokenCaja))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/usuarios/" + usuarios.findByCorreo(correoCliente).orElseThrow().getId())
                        .header("Authorization", "Bearer " + tokenCaja))
                .andExpect(status().isForbidden());

        mockMvc.perform(delete("/api/categorias/" + categoriaId)
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isConflict());

        long pedidoId = crearPedido(tokenCliente, producto.getId());
        mockMvc.perform(delete("/api/productos/" + producto.getId())
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isConflict());
        mockMvc.perform(delete("/api/usuarios/" + usuarios.findByCorreo(correoCliente).orElseThrow().getId())
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isConflict());

        pedidos.deleteById(pedidoId);
        mockMvc.perform(delete("/api/productos/" + producto.getId())
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isNoContent());
        mockMvc.perform(delete("/api/categorias/" + categoriaId)
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isNoContent());

        Long protegidaId = usuarios.findByCorreo("caja@cafeitsh.mx").orElseThrow().getId();
        mockMvc.perform(delete("/api/usuarios/" + protegidaId)
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        Long propioId = usuarios.findByCorreo(correoAdmin).orElseThrow().getId();
        mockMvc.perform(delete("/api/usuarios/" + propioId)
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isForbidden());

        mockMvc.perform(delete("/api/usuarios/999999999")
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isNotFound());

        Long cajaId = usuarios.findByCorreo(correoCaja).orElseThrow().getId();
        mockMvc.perform(delete("/api/usuarios/" + cajaId)
                        .header("Authorization", "Bearer " + tokenAdmin))
                .andExpect(status().isNoContent());
    }

    private String crearUsuarioYToken(String correo, String nombre, Rol rol) throws Exception {
        if (usuarios.findByCorreo(correo).isEmpty()) {
            Usuario usuario = new Usuario();
            usuario.setCorreo(correo);
            usuario.setContrasena(codificador.encode(CONTRASENA));
            usuario.setNombre(nombre);
            usuario.setRol(rol);
            usuario.setActivo(true);
            usuarios.save(usuario);
        }
        String respuesta = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"correo\":\"" + correo + "\",\"contrasena\":\"" + CONTRASENA + "\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return om.readTree(respuesta).get("token").asText();
    }

    private Producto crearProductoDisponible(String nombre, String precio) {
        Categoria categoria = new Categoria();
        categoria.setNombre("Cat " + nombre + " " + System.nanoTime());
        categoria.setActiva(true);
        categoria = categorias.save(categoria);

        Producto producto = new Producto();
        producto.setCategoria(categoria);
        producto.setNombre(nombre);
        producto.setDescripcion("Prueba");
        producto.setPrecio(new BigDecimal(precio));
        producto.setDisponible(true);
        producto.setActivo(true);
        producto.setEspecial(false);
        return productos.save(producto);
    }

    private long crearPedido(String tokenCliente, Long productoId) throws Exception {
        LocalDateTime ahora = LocalDateTime.now(ZONA).withNano(0);
        assumeTrue(ahora.toLocalTime().isBefore(LocalTime.parse("23:44")),
                "Fuera del horario en que se pueden crear pedidos de prueba");
        LocalDateTime entrega = ahora.plusMinutes(30).withSecond(0).withNano(0);
        LocalTime max = LocalTime.parse("23:44");
        if (entrega.toLocalTime().isAfter(max)) {
            entrega = LocalDateTime.of(ahora.toLocalDate(), max);
        }
        String cuerpo = "{\"fechaHoraEntrega\":\"" + entrega.format(FORMATO) + "\"," +
                "\"metodoPagoPreferido\":\"EFECTIVO_EN_CAJA\"," +
                "\"items\":[{\"productoId\":" + productoId + ",\"cantidad\":1}]}";
        String respuesta = mockMvc.perform(post("/api/pedidos")
                        .header("Authorization", "Bearer " + tokenCliente)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(cuerpo))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return om.readTree(respuesta).get("id").asLong();
    }

    private List<Long> idsDeRespuesta(String cuerpo) throws Exception {
        List<Long> ids = new ArrayList<>();
        for (JsonNode pedido : om.readTree(cuerpo)) {
            ids.add(pedido.get("id").asLong());
        }
        return ids;
    }
}
