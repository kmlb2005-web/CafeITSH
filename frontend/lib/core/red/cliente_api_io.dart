import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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

/// Subida multipart con `dart:io` (cuerpo armado a mano; spec 013).
Future<RespuestaHttp> peticionArchivoPlataforma({
  required Uri uri,
  Map<String, String> cabeceras = const <String, String>{},
  required String campo,
  required String nombreArchivo,
  required List<int> bytes,
  required String tipoContenido,
}) async {
  final cliente = HttpClient();
  try {
    final solicitud = await cliente.postUrl(uri);
    cabeceras.forEach(solicitud.headers.add);
    final limite = '----cafeitsh${DateTime.now().microsecondsSinceEpoch}';
    solicitud.headers.contentType = ContentType(
      'multipart',
      'form-data',
      parameters: <String, String>{'boundary': limite},
    );
    final cuerpo = BytesBuilder();
    void agregar(String texto) => cuerpo.add(utf8.encode(texto));
    agregar('--$limite\r\n');
    agregar(
      'Content-Disposition: form-data; name="$campo"; '
      'filename="$nombreArchivo"\r\n',
    );
    agregar('Content-Type: $tipoContenido\r\n\r\n');
    cuerpo.add(bytes);
    agregar('\r\n--$limite--\r\n');
    solicitud.add(cuerpo.takeBytes());

    final respuesta = await solicitud.close();
    final texto = await respuesta.transform(utf8.decoder).join();
    return RespuestaHttp(respuesta.statusCode, texto);
  } on SocketException {
    throw const ExcepcionRed('No se pudo conectar con el servidor.');
  } finally {
    cliente.close();
  }
}
