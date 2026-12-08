import 'dart:convert';

import '../config/configuracion_api.dart';
import '../core/almacenamiento/sesion.dart';
import '../core/red/cliente_api.dart';
import '../core/red/excepciones.dart';
import '../core/red/operaciones.dart';
import '../core/red/respuesta_http.dart';
import '../core/red/utilidades.dart';
import '../modelos/corte_caja.dart';
import '../modelos/pedido.dart';

Future<Pedido> Function(Map<String, dynamic> solicitud)
_registrarMostradorSimulado() {
  return (solicitud) async {
    return Pedido(
      id: 0,
      estado: 'PAGADO',
      fechaHoraEntrega: null,
      metodoPagoPreferido: 'EFECTIVO',
      total: 0,
      clienteNombre: solicitud['clienteNombre']?.toString() ?? '',
      items: const <ItemPedido>[],
      creadoEn: null,
    );
  };
}

class RepositorioCaja {
  final Future<CorteCaja> Function(String? fecha) _corte;
  final Future<void> Function(int id, Map<String, dynamic> datos) _pagar;
  final Future<void> Function(int id, Map<String, dynamic> datos) _cancelar;
  final Future<void> Function(int id) _entregado;
  final Future<Pedido> Function(Map<String, dynamic> solicitud)
  _registrarMostrador;

  RepositorioCaja()
    : _corte = _obtenerCorteRemoto,
      _pagar = _pagarRemoto,
      _cancelar = _cancelarRemoto,
      _entregado = _entregadoRemoto,
      _registrarMostrador = _registrarMostradorRemoto;

  RepositorioCaja.prueba({
    required Future<CorteCaja> Function(String? fecha) corte,
    required Future<void> Function(int id, Map<String, dynamic> datos) pagar,
    required Future<void> Function(int id, Map<String, dynamic> datos) cancelar,
    required Future<void> Function(int id) entregado,
    Future<Pedido> Function(Map<String, dynamic> solicitud)? registrarMostrador,
  }) : _corte = corte,
       _pagar = pagar,
       _cancelar = cancelar,
       _entregado = entregado,
       _registrarMostrador =
           registrarMostrador ?? _registrarMostradorSimulado();

  Future<CorteCaja> obtenerCorte([String? fecha]) => _corte(fecha);

  Future<void> registrarPago(int id, Map<String, dynamic> datos) =>
      _pagar(id, datos);

  Future<void> cancelarPedido(int id, Map<String, dynamic> datos) =>
      _cancelar(id, datos);

  Future<void> marcarEntregado(int id) => _entregado(id);

  Future<Pedido> registrarMostrador(Map<String, dynamic> solicitud) =>
      _registrarMostrador(solicitud);

  static Future<CorteCaja> _obtenerCorteRemoto(String? fecha) async {
    final sufijo = fecha == null || fecha.isEmpty ? '' : '?fecha=$fecha';
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/caja/corte$sufijo'),
      cabeceras: Sesion.cabeceras,
    );
    _validar(respuesta);
    return CorteCaja.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<void> _pagarRemoto(int id, Map<String, dynamic> datos) =>
      enviarEscritura(
        metodo: 'POST',
        ruta: '/api/pedidos/$id/pago',
        datos: datos,
      );

  static Future<void> _cancelarRemoto(int id, Map<String, dynamic> datos) =>
      enviarEscritura(
        metodo: 'POST',
        ruta: '/api/pedidos/$id/cancelar',
        datos: datos,
      );

  static Future<void> _entregadoRemoto(int id) =>
      enviarEscritura(metodo: 'POST', ruta: '/api/pedidos/$id/entregado');

  static Future<Pedido> _registrarMostradorRemoto(
    Map<String, dynamic> solicitud,
  ) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/caja/pedidos'),
      cabeceras: <String, String>{
        ...Sesion.cabeceras,
        'Content-Type': 'application/json',
      },
      cuerpo: jsonEncode(solicitud),
    );
    _validar(respuesta);
    return Pedido.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static void _validar(RespuestaHttp respuesta) {
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
  }
}
