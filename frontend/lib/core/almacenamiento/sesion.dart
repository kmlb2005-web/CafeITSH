import '../../modelos/usuario.dart';

class Sesion {
  static String? token;
  static Usuario? usuario;

  /// Notifica a la interfaz (main.dart) que la sesión expiró en el backend
  /// (401), para que la app regrese a la bienvenida (spec 014, F7).
  static void Function()? alExpirar;

  static bool get autenticado => token != null && token!.isNotEmpty;

  static void iniciar({required String token, required Usuario usuario}) {
    Sesion.token = token;
    Sesion.usuario = usuario;
  }

  static void cerrar() {
    token = null;
    usuario = null;
  }

  /// Cierra la sesión por expiración (401) y avisa a la interfaz. Solo
  /// notifica si había una sesión abierta: un 401 de credenciales inválidas
  /// en el login no debe mostrar el aviso de sesión expirada.
  static void cerrarPorExpiracion() {
    final expirada = autenticado;
    cerrar();
    if (expirada) alExpirar?.call();
  }

  static Map<String, String> get cabeceras {
    if (!autenticado) return const <String, String>{};
    return <String, String>{'Authorization': 'Bearer $token'};
  }
}
