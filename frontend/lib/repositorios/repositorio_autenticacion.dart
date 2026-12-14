import 'dart:convert';

import '../config/configuracion_api.dart';
import '../core/almacenamiento/sesion.dart';
import '../core/red/cliente_api.dart';
import '../core/red/excepciones.dart';
import '../core/red/utilidades.dart';
import '../modelos/usuario.dart';

class RepositorioAutenticacion {
  final Future<Map<String, dynamic>> Function(String correo, String contrasena)
  _login;
  final Future<Map<String, dynamic>> Function(
    String nombre,
    String correo,
    String contrasena,
  )
  _registro;
  final Future<Map<String, dynamic>> Function() _perfil;

  RepositorioAutenticacion()
    : _login = _iniciarSesionRemoto,
      _registro = _registrarRemoto,
      _perfil = _obtenerPerfilRemoto;

  RepositorioAutenticacion.prueba({
    required Future<Map<String, dynamic>> Function(String, String) login,
    required Future<Map<String, dynamic>> Function(String, String, String)
    registro,
    required Future<Map<String, dynamic>> Function() perfil,
  }) : _login = login,
       _registro = registro,
       _perfil = perfil;

  Future<Usuario> iniciarSesion(String correo, String contrasena) async {
    final datos = await _login(correo, contrasena);
    final token = datos['token'];
    final datosUsuario = datos['usuario'];
    // Se validan los tipos antes de usarlos: un token ausente no debe
    // convertirse en la cadena "null" (sesión falsa) ni un usuario faltante
    // debe provocar un error de casteo sin mensaje claro.
    if (token is! String || token.isEmpty) {
      throw const ExcepcionApi(
        'El servidor no devolvió un token de sesión válido.',
      );
    }
    if (datosUsuario is! Map<String, dynamic>) {
      throw const ExcepcionApi(
        'El servidor no devolvió los datos del usuario.',
      );
    }
    final usuario = Usuario.desdeJson(datosUsuario);
    Sesion.iniciar(token: token, usuario: usuario);
    return usuario;
  }

  Future<Usuario> registrarse(
    String nombre,
    String correo,
    String contrasena,
  ) async {
    final datos = await _registro(nombre, correo, contrasena);
    final usuario = Usuario.desdeJson(datos);
    return usuario;
  }

  Future<Usuario> obtenerPerfil() async {
    final datos = await _perfil();
    final usuario = Usuario.desdeJson(datos);
    Sesion.usuario = usuario;
    return usuario;
  }

  static Future<Map<String, dynamic>> _iniciarSesionRemoto(
    String correo,
    String contrasena,
  ) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/auth/login'),
      cuerpo: jsonEncode({'correo': correo, 'contrasena': contrasena}),
    );
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return decodificarMapa(respuesta.cuerpo);
  }

  static Future<Map<String, dynamic>> _registrarRemoto(
    String nombre,
    String correo,
    String contrasena,
  ) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/auth/registro'),
      cuerpo: jsonEncode({
        'nombre': nombre,
        'correo': correo,
        'contrasena': contrasena,
      }),
    );
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return decodificarMapa(respuesta.cuerpo);
  }

  static Future<Map<String, dynamic>> _obtenerPerfilRemoto() async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/auth/me'),
      cabeceras: Sesion.cabeceras,
    );
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return decodificarMapa(respuesta.cuerpo);
  }
}
