import 'dart:convert';

import '../almacenamiento/sesion.dart';
import 'cliente_api.dart';
import '../../config/configuracion_api.dart';
import 'excepciones.dart';

Future<void> enviarEscritura({
  required String metodo,
  required String ruta,
  Map<String, dynamic>? datos,
}) async {
  await enviarEscrituraConCuerpo(metodo: metodo, ruta: ruta, datos: datos);
}

/// Igual que [enviarEscritura] pero devuelve el cuerpo de la respuesta,
/// para operaciones que necesitan el id del recurso creado (spec 013).
Future<String> enviarEscrituraConCuerpo({
  required String metodo,
  required String ruta,
  Map<String, dynamic>? datos,
}) async {
  final respuesta = await ClienteApi.enviar(
    metodo: metodo,
    uri: ConfiguracionApi.uri(ruta),
    cabeceras: Sesion.cabeceras,
    cuerpo: datos == null ? null : jsonEncode(datos),
  );
  if (respuesta.codigo == 401) {
    Sesion.cerrarPorExpiracion();
    throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
  }
  if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
  return respuesta.cuerpo;
}
