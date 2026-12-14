// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:html';

import 'excepciones.dart';
import 'respuesta_http.dart';

Future<RespuestaHttp> peticionPlataforma({
  required String metodo,
  required Uri uri,
  Map<String, String> cabeceras = const <String, String>{},
  String? cuerpo,
}) async {
  final completado = Completer<void>();
  final solicitud = HttpRequest()..open(metodo, uri.toString());
  cabeceras.forEach(solicitud.setRequestHeader);
  solicitud.onLoad.listen((_) {
    if (!completado.isCompleted) completado.complete();
  });
  solicitud.onError.listen((_) {
    if (!completado.isCompleted) {
      completado.completeError(
        const ExcepcionRed('No se pudo conectar con el servidor.'),
      );
    }
  });
  if (cuerpo == null) {
    solicitud.send();
  } else {
    solicitud.send(cuerpo);
  }
  await _esperarConLimite(completado.future, solicitud);
  return RespuestaHttp(solicitud.status ?? 0, solicitud.responseText ?? '');
}

/// Subida multipart con `dart:html` FormData (el navegador arma el
/// cuerpo con su boundary — spec 013).
Future<RespuestaHttp> peticionArchivoPlataforma({
  required Uri uri,
  Map<String, String> cabeceras = const <String, String>{},
  required String campo,
  required String nombreArchivo,
  required List<int> bytes,
  required String tipoContenido,
}) async {
  final blob = Blob(<dynamic>[bytes], tipoContenido);
  final formulario = FormData()..appendBlob(campo, blob, nombreArchivo);
  final solicitud = HttpRequest()..open('POST', uri.toString());
  cabeceras.forEach(solicitud.setRequestHeader);

  final completado = Completer<void>();
  solicitud.onLoad.listen((_) {
    if (!completado.isCompleted) completado.complete();
  });
  solicitud.onError.listen((_) {
    if (!completado.isCompleted) {
      completado.completeError(
        const ExcepcionRed('No se pudo conectar con el servidor.'),
      );
    }
  });
  solicitud.send(formulario);
  await _esperarConLimite(completado.future, solicitud);
  return RespuestaHttp(solicitud.status ?? 0, solicitud.responseText ?? '');
}

/// Espera la respuesta con un tope de 15 segundos (igual que en la
/// plataforma IO): al excederse se aborta la petición y se lanza
/// `ExcepcionRed` con el mismo mensaje de siempre.
Future<void> _esperarConLimite(Future<void> espera, HttpRequest solicitud) {
  return espera.timeout(
    const Duration(seconds: 15),
    onTimeout: () {
      solicitud.abort();
      throw const ExcepcionRed('No se pudo conectar con el servidor.');
    },
  );
}
