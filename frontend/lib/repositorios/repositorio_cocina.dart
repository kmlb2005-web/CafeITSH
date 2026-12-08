import '../config/configuracion_api.dart';
import '../core/almacenamiento/sesion.dart';
import '../core/red/cliente_api.dart';
import '../core/red/excepciones.dart';
import '../core/red/operaciones.dart';
import '../core/red/utilidades.dart';
import '../modelos/pedido.dart';

class RepositorioCocina {
  final Future<List<Pedido>> Function() _listar;
  final Future<void> Function(int id) _preparacion;
  final Future<void> Function(int id) _listo;
  final Future<void> Function(int id) _entregado;

  RepositorioCocina()
    : _listar = _listarRemoto,
      _preparacion = _preparacionRemoto,
      _listo = _listoRemoto,
      _entregado = _entregadoRemoto;

  RepositorioCocina.prueba({
    required Future<List<Pedido>> Function() listar,
    required Future<void> Function(int id) preparacion,
    required Future<void> Function(int id) listo,
    required Future<void> Function(int id) entregado,
  }) : _listar = listar,
       _preparacion = preparacion,
       _listo = listo,
       _entregado = entregado;

  Future<List<Pedido>> listarPedidos() => _listar();

  Future<void> iniciarPreparacion(int id) => _preparacion(id);

  Future<void> marcarListo(int id) => _listo(id);

  Future<void> marcarEntregado(int id) => _entregado(id);

  static Future<List<Pedido>> _listarRemoto() async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/cocina/pedidos'),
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

  static Future<void> _preparacionRemoto(int id) =>
      enviarEscritura(metodo: 'POST', ruta: '/api/pedidos/$id/en-preparacion');

  static Future<void> _listoRemoto(int id) =>
      enviarEscritura(metodo: 'POST', ruta: '/api/pedidos/$id/listo');

  static Future<void> _entregadoRemoto(int id) =>
      enviarEscritura(metodo: 'POST', ruta: '/api/pedidos/$id/entregado');
}
