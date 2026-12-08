import 'dart:convert';

import '../core/red/respuesta_http.dart';
import '../core/red/utilidades.dart';
import '../core/almacenamiento/sesion.dart';
import '../core/red/cliente_api.dart';
import '../core/red/excepciones.dart';
import '../config/configuracion_api.dart';
import '../modelos/mensaje_chat_ia.dart';
import '../modelos/respuesta_chat_ia.dart';
import '../modelos/resumen_ia.dart';

class RepositorioAsistenteIa {
  final Future<ResumenIa> Function() _resumen;
  final Future<RespuestaChatIa> Function(
    String mensaje,
    List<MensajeChatIa> historial,
  )
  _chat;

  RepositorioAsistenteIa() : _resumen = _resumenRemoto, _chat = _chatRemoto;

  RepositorioAsistenteIa.prueba({
    required Future<ResumenIa> Function() resumen,
    required Future<RespuestaChatIa> Function(
      String mensaje,
      List<MensajeChatIa> historial,
    )
    chat,
  }) : _resumen = resumen,
       _chat = chat;

  Future<ResumenIa> obtenerResumen() => _resumen();
  Future<RespuestaChatIa> enviarMensaje(
    String mensaje,
    List<MensajeChatIa> historial,
  ) => _chat(mensaje, historial);

  static Future<ResumenIa> _resumenRemoto() async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/administracion/ia/resumen'),
      cabeceras: Sesion.cabeceras,
    );
    _validar(respuesta);
    return ResumenIa.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<RespuestaChatIa> _chatRemoto(
    String mensaje,
    List<MensajeChatIa> historial,
  ) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/administracion/ia/chat'),
      cabeceras: Sesion.cabeceras,
      cuerpo: jsonEncode(<String, dynamic>{
        'mensaje': mensaje,
        'historial': historial.map((MensajeChatIa m) => m.aJson()).toList(),
      }),
    );
    _validar(respuesta);
    return RespuestaChatIa.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static void _validar(RespuestaHttp respuesta) {
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
  }
}
