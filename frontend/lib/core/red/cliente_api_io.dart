import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'excepciones.dart';
import 'respuesta_http.dart';

Future<RespuestaHttp> peticionPlataforma({
  required String metodo,
  required Uri uri,
  Map<String, String> cabeceras = const <String, String>{},
  String? cuerpo,
}) async {
  final cliente = HttpClient();
  try {
    final solicitud = await cliente.openUrl(metodo, uri);
    cabeceras.forEach(solicitud.headers.add);
    if (cuerpo != null) {
      solicitud.headers.contentType = ContentType.json;
      solicitud.write(cuerpo);
    }
    final respuesta = await solicitud.close();
    final texto = await respuesta.transform(utf8.decoder).join();
    return RespuestaHttp(respuesta.statusCode, texto);
  } on SocketException {
    throw const ExcepcionRed('No se pudo conectar con el servidor.');
  } finally {
    cliente.close();
  }
}
