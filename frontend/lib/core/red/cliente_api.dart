import 'cliente_api_stub.dart'
    if (dart.library.io) 'cliente_api_io.dart'
    if (dart.library.html) 'cliente_api_web.dart';
import 'respuesta_http.dart';

class ClienteApi {
  const ClienteApi._();

  static Future<RespuestaHttp> enviar({
    required String metodo,
    required Uri uri,
    Map<String, String> cabeceras = const <String, String>{},
    String? cuerpo,
  }) {
    return peticionPlataforma(
      metodo: metodo.toUpperCase(),
      uri: uri,
      cabeceras: cabecerasParaCuerpo(cabeceras, cuerpo),
      cuerpo: cuerpo,
    );
  }

  /// Envía un archivo multipart (campo `archivo`) sin forzar
  /// Content-Type JSON (spec 013: subida de imagen de producto).
  static Future<RespuestaHttp> enviarArchivo({
    required Uri uri,
    Map<String, String> cabeceras = const <String, String>{},
    required String campo,
    required String nombreArchivo,
    required List<int> bytes,
    required String tipoContenido,
  }) {
    return peticionArchivoPlataforma(
      uri: uri,
      cabeceras: cabeceras,
      campo: campo,
      nombreArchivo: nombreArchivo,
      bytes: bytes,
      tipoContenido: tipoContenido,
    );
  }
}

Map<String, String> cabecerasParaCuerpo(
  Map<String, String> cabeceras,
  String? cuerpo,
) {
  if (cuerpo == null) return Map<String, String>.unmodifiable(cabeceras);
  final resultado = <String, String>{...cabeceras};
  final yaTieneTipo = resultado.keys.any(
    (clave) => clave.toLowerCase() == 'content-type',
  );
  if (!yaTieneTipo) {
    resultado['Content-Type'] = 'application/json';
  }
  return Map<String, String>.unmodifiable(resultado);
}
