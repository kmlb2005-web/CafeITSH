package com.cafeitsh.backend.config;

import com.cafeitsh.backend.dto.RespuestaError;
import com.cafeitsh.backend.security.FiltroJwt;
import tools.jackson.databind.ObjectMapper;
import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

/**
 * Configuración de seguridad: API sin sesiones (JWT), autorización por rol
 * verificada en el backend. La autorización es la única fuente de verdad;
 * el frontend solo oculta botones.
 */
@Configuration
@EnableWebSecurity
public class ConfiguracionSeguridad {

    private final FiltroJwt filtroJwt;
    private final ObjectMapper objectMapper;
    private final List<String> origenesPermitidos;

    public ConfiguracionSeguridad(
            FiltroJwt filtroJwt,
            ObjectMapper objectMapper,
            @Value("${cafeitsh.cors.origenes-permitidos}") List<String> origenesPermitidos) {
        this.filtroJwt = filtroJwt;
        this.objectMapper = objectMapper;
        this.origenesPermitidos = origenesPermitidos;
    }

    @Bean
    public SecurityFilterChain cadenaFiltros(HttpSecurity http) throws Exception {
        http
            .csrf(csrf -> csrf.disable())
            .cors(cors -> cors.configurationSource(fuenteCors()))
            .sessionManagement(ses -> ses.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                // Públicos
                .requestMatchers("/api/auth/login", "/api/auth/registro").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/prueba").permitAll()
                // Menú público: solo consultas GET de categorías y productos
                .requestMatchers(HttpMethod.GET, "/api/menu/dia/*/productos").hasRole("ADMIN")
                .requestMatchers(HttpMethod.POST, "/api/menu/dia", "/api/menu/dia/**").hasRole("ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/menu/dia/**").hasRole("ADMIN")
                .requestMatchers(HttpMethod.GET, "/api/menu/**").permitAll()
                // Imágenes de productos: públicas para el menú (spec 013)
                .requestMatchers(HttpMethod.GET, "/api/imagenes/**").permitAll()
                // Pedidos: creación solo CLIENTE, consulta para usuarios autenticados
                .requestMatchers(HttpMethod.POST, "/api/pedidos").hasRole("CLIENTE")
                .requestMatchers(HttpMethod.POST, "/api/pedidos/*/pago-simulado").hasRole("CLIENTE")
                .requestMatchers(HttpMethod.GET, "/api/pedidos", "/api/pedidos/**").authenticated()
                // Caja: pago, mostrador y cancelación; el servicio valida dueño y estado
                .requestMatchers(HttpMethod.POST, "/api/caja/pedidos").hasRole("CAJA")
                .requestMatchers(HttpMethod.POST, "/api/pedidos/*/pago").hasRole("CAJA")
                .requestMatchers(HttpMethod.POST, "/api/pedidos/*/cancelar")
                        .hasAnyRole("CAJA", "CLIENTE")
                .requestMatchers(HttpMethod.GET, "/api/caja/**").hasRole("CAJA")
                .requestMatchers(HttpMethod.GET, "/api/cocina/**").hasRole("COCINA")
                .requestMatchers(HttpMethod.POST, "/api/pedidos/*/en-preparacion",
                        "/api/pedidos/*/listo").hasRole("COCINA")
                .requestMatchers(HttpMethod.POST, "/api/pedidos/*/entregado")
                        .hasAnyRole("COCINA", "CAJA")
                // Gestión de usuarios: solo ADMIN
                .requestMatchers("/api/usuarios/**").hasRole("ADMIN")
                // Gestión de menú: solo ADMIN
                .requestMatchers("/api/categorias/**", "/api/productos/**").hasRole("ADMIN")
                .requestMatchers("/api/administracion/**").hasRole("ADMIN")
                // Todo lo demás exige autenticación
                .anyRequest().authenticated())
            .exceptionHandling(err -> err
                // 401 sin token o token inválido; 403 con token pero rol insuficiente
                .authenticationEntryPoint((req, res, ex) -> {
                    res.setStatus(401);
                    res.setContentType("application/json;charset=UTF-8");
                    res.getWriter().write(objectMapper.writeValueAsString(
                            RespuestaError.simple("Se requiere autenticación válida")));
                })
                .accessDeniedHandler((req, res, ex) -> {
                    res.setStatus(403);
                    res.setContentType("application/json;charset=UTF-8");
                    res.getWriter().write(objectMapper.writeValueAsString(
                            RespuestaError.simple("No tienes permiso para realizar esta operación")));
                }))
            .addFilterBefore(filtroJwt, UsernamePasswordAuthenticationFilter.class);

        return http.build();
    }

    /**
     * Orígenes permitidos: se leen de {@code cafeitsh.cors.origenes-permitidos}
     * (por defecto, solo {@code localhost} de desarrollo). Al desplegar, se
     * reemplazan por el dominio real del frontend mediante configuración.
     */
    @Bean
    public CorsConfigurationSource fuenteCors() {
        CorsConfiguration configuracion = new CorsConfiguration();
        configuracion.setAllowedOrigins(origenesPermitidos);
        configuracion.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        configuracion.setAllowedHeaders(List.of("Authorization", "Content-Type"));

        UrlBasedCorsConfigurationSource fuente = new UrlBasedCorsConfigurationSource();
        fuente.registerCorsConfiguration("/api/**", configuracion);
        return fuente;
    }

    @Bean
    public PasswordEncoder codificadorContrasenas() {
        return new BCryptPasswordEncoder();
    }
}
