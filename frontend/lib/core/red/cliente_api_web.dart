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
  await completado.future;
  return RespuestaHttp(solicitud.status ?? 0, solicitud.responseText ?? '');
}
