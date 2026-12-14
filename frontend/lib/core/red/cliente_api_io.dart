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
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final solicitud = await cliente.openUrl(metodo, uri);
    cabeceras.forEach(solicitud.headers.add);
    if (cuerpo != null) {
      // Solo se fija el Content-Type JSON cuando el llamador no trae el
      // suyo, igual que en la plataforma web.
      final yaTieneTipo = cabeceras.keys.any(
        (clave) => clave.toLowerCase() == 'content-type',
      );
      if (!yaTieneTipo) {
        solicitud.headers.contentType = ContentType.json;
      }
      solicitud.write(cuerpo);
    }
    final respuesta = await solicitud.close();
    final texto = await respuesta.transform(utf8.decoder).join();
    return RespuestaHttp(respuesta.statusCode, texto);
  } on ExcepcionApi {
    // Nunca se enmascara un error de negocio ya lanzado.
    rethrow;
  } on Exception {
    // SocketException, HttpException, TlsException, TimeoutException,
    // etc.: todos se traducen al mismo mensaje que usa la plataforma web.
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
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final solicitud = await cliente.postUrl(uri);
    cabeceras.forEach(solicitud.headers.add);
    final limite = '----cafeitsh${DateTime.now().microsecondsSinceEpoch}';
    solicitud.headers.contentType = ContentType(
      'multipart',
      'form-data',
      parameters: <String, String>{'boundary': limite},
    );
    // Se eliminan comillas y saltos de línea del nombre del archivo para
    // no romper la cabecera Content-Disposition del multipart.
    final nombreLimpio = nombreArchivo
        .replaceAll('"', '')
        .replaceAll('\r', '')
        .replaceAll('\n', '');
    final cuerpo = BytesBuilder();
    void agregar(String texto) => cuerpo.add(utf8.encode(texto));
    agregar('--$limite\r\n');
    agregar(
      'Content-Disposition: form-data; name="$campo"; '
      'filename="$nombreLimpio"\r\n',
    );
    agregar('Content-Type: $tipoContenido\r\n\r\n');
    cuerpo.add(bytes);
    agregar('\r\n--$limite--\r\n');
    solicitud.add(cuerpo.takeBytes());

    final respuesta = await solicitud.close();
    final texto = await respuesta.transform(utf8.decoder).join();
    return RespuestaHttp(respuesta.statusCode, texto);
  } on ExcepcionApi {
    // Nunca se enmascara un error de negocio ya lanzado.
    rethrow;
  } on Exception {
    // Misma traducción de errores de red que en la petición normal.
    throw const ExcepcionRed('No se pudo conectar con el servidor.');
  } finally {
    cliente.close();
  }
}
