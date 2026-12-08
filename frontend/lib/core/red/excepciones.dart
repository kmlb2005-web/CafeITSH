import 'dart:convert';

import 'respuesta_http.dart';

class ExcepcionRed implements Exception {
  final String mensaje;

  const ExcepcionRed(this.mensaje);

  @override
  String toString() => mensaje;
}

class ExcepcionApi implements Exception {
  final String mensaje;
  final Map<String, dynamic> campos;

  const ExcepcionApi(this.mensaje, [this.campos = const <String, dynamic>{}]);

  factory ExcepcionApi.desdeRespuesta(RespuestaHttp respuesta) {
    var mensaje = 'No se pudo completar la solicitud (${respuesta.codigo}).';
    Map<String, dynamic> campos = const <String, dynamic>{};
    try {
      final datos = jsonDecode(respuesta.cuerpo);
      if (datos is Map<String, dynamic>) {
        mensaje = datos['mensaje']?.toString() ?? mensaje;
        final datosCampos = datos['campos'];
        if (datosCampos is Map<String, dynamic>) {
          campos = datosCampos;
        }
      }
    } catch (_) {
      mensaje = 'El servidor devolvió una respuesta inesperada.';
    }
    return ExcepcionApi(mensaje, campos);
  }

  String? mensajeDeCampo(String nombre) => campos[nombre]?.toString();

  @override
  String toString() => mensaje;
}

/// Devuelve el mensaje real de `ExcepcionApi` o `ExcepcionRed` (errores de
/// negocio o de red conocidos) y el `respaldo` genérico para cualquier otro
/// fallo inesperado. Uso en los `catch` de las pantallas para no ocultar los
/// mensajes que devuelve el backend.
String mensajeDeError(Object fallo, String respaldo) {
  if (fallo is ExcepcionApi) return fallo.mensaje;
  if (fallo is ExcepcionRed) return fallo.mensaje;
  return respaldo;
}
