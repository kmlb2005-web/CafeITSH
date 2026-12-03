import '../../modelos/usuario.dart';

class Sesion {
  static String? token;
  static Usuario? usuario;

  static bool get autenticado => token != null && token!.isNotEmpty;

  static void iniciar({required String token, required Usuario usuario}) {
    Sesion.token = token;
    Sesion.usuario = usuario;
  }

  static void cerrar() {
    token = null;
    usuario = null;
  }

  static Map<String, String> get cabeceras {
    if (!autenticado) return const <String, String>{};
    return <String, String>{'Authorization': 'Bearer $token'};
  }
}
