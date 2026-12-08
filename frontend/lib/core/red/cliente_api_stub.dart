import 'respuesta_http.dart';

Future<RespuestaHttp> peticionPlataforma({
  required String metodo,
  required Uri uri,
  Map<String, String> cabeceras = const <String, String>{},
  String? cuerpo,
}) {
  throw UnimplementedError('Plataforma no compatible con HTTP.');
}

Future<RespuestaHttp> peticionArchivoPlataforma({
  required Uri uri,
  Map<String, String> cabeceras = const <String, String>{},
  required String campo,
  required String nombreArchivo,
  required List<int> bytes,
  required String tipoContenido,
}) {
  throw UnimplementedError('Plataforma no compatible con HTTP.');
}
