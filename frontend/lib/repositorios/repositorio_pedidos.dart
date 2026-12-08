import 'dart:convert';

import '../config/configuracion_api.dart';
import '../core/almacenamiento/sesion.dart';
import '../core/red/cliente_api.dart';
import '../core/red/excepciones.dart';
import '../core/red/operaciones.dart';
import '../core/red/utilidades.dart';
import '../modelos/pedido.dart';

Future<List<Pedido>> Function(bool? archivado) _listarSinArchivo(
  Future<List<Pedido>> Function() listar,
) {
  return (archivado) => listar();
}

Future<Pedido> Function(int id) _pagarSimuladoSimulado() {
  return (id) async => RepositorioPedidos._pedidoSimulado(id);
}

class RepositorioPedidos {
  final Future<Pedido> Function(Map<String, dynamic> solicitud) _crear;
  final Future<List<Pedido>> Function(bool? archivado) _listar;
  final Future<Pedido> Function(int id) _obtener;
  final Future<void> Function(int id, Map<String, dynamic> datos) _cancelar;
  final Future<Pedido> Function(int id) _pagarSimulado;

  RepositorioPedidos()
    : _crear = _crearRemoto,
      _listar = _listarRemoto,
      _obtener = _obtenerRemoto,
      _cancelar = _cancelarRemoto,
      _pagarSimulado = _pagarSimuladoRemoto;

  RepositorioPedidos.prueba({
    required Future<Pedido> Function(Map<String, dynamic> solicitud) crear,
    required Future<List<Pedido>> Function() listar,
    required Future<Pedido> Function(int id) obtener,
    required Future<void> Function(int id, Map<String, dynamic> datos) cancelar,
    Future<Pedido> Function(int id)? pagarSimulado,
  }) : _crear = crear,
       _listar = _listarSinArchivo(listar),
       _obtener = obtener,
       _cancelar = cancelar,
       _pagarSimulado = pagarSimulado ?? _pagarSimuladoSimulado();

  Future<Pedido> crearPedido(Map<String, dynamic> solicitud) =>
      _crear(solicitud);

  Future<List<Pedido>> listarPedidos([bool? archivado]) => _listar(archivado);

  Future<Pedido> obtenerPedido(int id) => _obtener(id);

  Future<void> cancelarPedido(int id, Map<String, dynamic> datos) =>
      _cancelar(id, datos);

  Future<Pedido> pagarSimulado(int id) => _pagarSimulado(id);

  static Future<Pedido> _crearRemoto(Map<String, dynamic> solicitud) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/pedidos'),
      cabeceras: <String, String>{
        ...Sesion.cabeceras,
        'Content-Type': 'application/json',
      },
      cuerpo: jsonEncode(solicitud),
    );
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return Pedido.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<List<Pedido>> _listarRemoto(bool? archivado) async {
    final uri = ConfiguracionApi.uri('/api/pedidos').replace(
      queryParameters: <String, String>{
        if (archivado != null) 'archivado': '$archivado',
      },
    );
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: uri,
      cabeceras: Sesion.cabeceras,
    );
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(Pedido.desdeJson)
        .toList();
  }

  static Future<Pedido> _obtenerRemoto(int id) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/pedidos/$id'),
      cabeceras: Sesion.cabeceras,
    );
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return Pedido.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<void> _cancelarRemoto(int id, Map<String, dynamic> datos) =>
      enviarEscritura(
        metodo: 'POST',
        ruta: '/api/pedidos/$id/cancelar',
        datos: datos,
      );

  static Future<Pedido> _pagarSimuladoRemoto(int id) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/pedidos/$id/pago-simulado'),
      cabeceras: Sesion.cabeceras,
    );
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return Pedido.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Pedido _pedidoSimulado(int id) => Pedido(
    id: id,
    estado: 'PAGADO',
    fechaHoraEntrega: null,
    metodoPagoPreferido: 'SIMULADO',
    total: 0,
    clienteNombre: '',
    items: const <ItemPedido>[],
    creadoEn: null,
  );
}
