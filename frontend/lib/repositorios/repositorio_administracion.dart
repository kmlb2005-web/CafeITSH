import 'dart:convert';

import '../config/configuracion_api.dart';
import '../core/almacenamiento/sesion.dart';
import '../core/red/cliente_api.dart';
import '../core/red/excepciones.dart';
import '../core/red/operaciones.dart';
import '../core/red/respuesta_http.dart';
import '../core/red/utilidades.dart';
import '../modelos/categoria_admin.dart';
import '../modelos/imagen_elegida.dart';
import '../modelos/pedido.dart';
import '../modelos/producto_admin.dart';
import '../modelos/resumen_administracion.dart';
import '../modelos/usuario.dart';

Future<List<ProductoAdmin>> Function(String? nombre) _adaptarProductos(
  Future<List<ProductoAdmin>> Function() productos,
) {
  return (nombre) async => productos();
}

Future<ResumenAdministracion> _resumenAdministracionVacio() async =>
    const ResumenAdministracion(
      usuarios: 0,
      productos: 0,
      menuDelDia: 0,
      pedidosArchivados: 0,
    );

Future<List<Pedido>> Function(bool archivado) _pedidosArchivadosVacios() {
  return (archivado) async => const <Pedido>[];
}

Future<void> _sinEliminacion(int id) async {}

/// Subida de imagen no disponible en modo prueba (spec 013).
Future<void> _sinSubirImagen(int productoId, ImagenElegida imagen) async {
  throw const ExcepcionApi('Carga de imagen no disponible en modo prueba.');
}

class RepositorioAdministracion {
  final Future<List<CategoriaAdmin>> Function() _categorias;
  final Future<List<ProductoAdmin>> Function(String? nombre) _productos;
  final Future<List<Usuario>> Function() _usuarios;
  final Future<ResumenAdministracion> Function() _resumen;
  final Future<List<Pedido>> Function(bool archivado) _pedidosArchivados;
  final Future<void> Function(String nombre) _crearCategoria;
  final Future<void> Function(int id, Map<String, dynamic> datos)
  _actualizarCategoria;
  final Future<void> Function(int id) _desactivarCategoria;
  final Future<ProductoAdmin> Function(Map<String, dynamic> datos)
  _crearProducto;
  final Future<void> Function(int productoId, ImagenElegida imagen)
  _subirImagen;
  final Future<void> Function(int id, Map<String, dynamic> datos)
  _actualizarProducto;
  final Future<void> Function(int id) _desactivarProducto;
  final Future<void> Function(int id) _eliminarCategoria;
  final Future<void> Function(int id) _eliminarProducto;
  final Future<void> Function(Map<String, dynamic> datos) _crearUsuario;
  final Future<void> Function(int id, Map<String, dynamic> datos)
  _actualizarUsuario;
  final Future<void> Function(int id) _eliminarUsuario;

  RepositorioAdministracion()
    : _categorias = _listarCategoriasRemoto,
      _productos = _listarProductosRemoto,
      _usuarios = _listarUsuariosRemoto,
      _resumen = _obtenerResumenRemoto,
      _pedidosArchivados = _listarPedidosArchivadosRemoto,
      _crearCategoria = _crearCategoriaRemoto,
      _actualizarCategoria = _actualizarCategoriaRemoto,
      _desactivarCategoria = _desactivarCategoriaRemoto,
      _eliminarCategoria = _eliminarCategoriaRemoto,
      _crearProducto = _crearProductoRemoto,
      _subirImagen = _subirImagenRemoto,
      _actualizarProducto = _actualizarProductoRemoto,
      _desactivarProducto = _desactivarProductoRemoto,
      _eliminarProducto = _eliminarProductoRemoto,
      _crearUsuario = _crearUsuarioRemoto,
      _actualizarUsuario = _actualizarUsuarioRemoto,
      _eliminarUsuario = _eliminarUsuarioRemoto;

  RepositorioAdministracion.prueba({
    required Future<List<CategoriaAdmin>> Function() categorias,
    required Future<List<ProductoAdmin>> Function() productos,
    required Future<List<Usuario>> Function() usuarios,
    required Future<void> Function(String nombre) crearCategoria,
    required Future<void> Function(int id, Map<String, dynamic> datos)
    actualizarCategoria,
    required Future<void> Function(int id) desactivarCategoria,
    Future<void> Function(int id)? eliminarCategoria,
    required Future<ProductoAdmin> Function(Map<String, dynamic> datos)
    crearProducto,
    Future<void> Function(int productoId, ImagenElegida imagen)? subirImagen,
    required Future<void> Function(int id, Map<String, dynamic> datos)
    actualizarProducto,
    required Future<void> Function(int id) desactivarProducto,
    Future<void> Function(int id)? eliminarProducto,
    required Future<void> Function(Map<String, dynamic> datos) crearUsuario,
    required Future<void> Function(int id, Map<String, dynamic> datos)
    actualizarUsuario,
    Future<void> Function(int id)? eliminarUsuario,
    Future<ResumenAdministracion> Function()? resumen,
    Future<List<Pedido>> Function(bool archivado)? pedidosArchivados,
  }) : _categorias = categorias,
       _productos = _adaptarProductos(productos),
       _usuarios = usuarios,
       _resumen = resumen ?? _resumenAdministracionVacio,
       _pedidosArchivados = pedidosArchivados ?? _pedidosArchivadosVacios(),
       _crearCategoria = crearCategoria,
       _actualizarCategoria = actualizarCategoria,
       _desactivarCategoria = desactivarCategoria,
       _eliminarCategoria = eliminarCategoria ?? _sinEliminacion,
       _crearProducto = crearProducto,
       _subirImagen = subirImagen ?? _sinSubirImagen,
       _actualizarProducto = actualizarProducto,
       _desactivarProducto = desactivarProducto,
       _eliminarProducto = eliminarProducto ?? _sinEliminacion,
       _crearUsuario = crearUsuario,
       _actualizarUsuario = actualizarUsuario,
       _eliminarUsuario = eliminarUsuario ?? _sinEliminacion;

  Future<List<CategoriaAdmin>> listarCategorias() => _categorias();

  Future<List<ProductoAdmin>> listarProductos([String? nombre]) =>
      _productos(nombre);

  Future<List<Usuario>> listarUsuarios() => _usuarios();

  Future<ResumenAdministracion> obtenerResumen() => _resumen();

  Future<List<Pedido>> listarPedidosArchivados([bool archivado = true]) =>
      _pedidosArchivados(archivado);

  Future<void> crearCategoria(String nombre) => _crearCategoria(nombre);

  Future<void> actualizarCategoria(int id, Map<String, dynamic> datos) =>
      _actualizarCategoria(id, datos);

  Future<void> desactivarCategoria(int id) => _desactivarCategoria(id);

  Future<void> eliminarCategoria(int id) => _eliminarCategoria(id);

  Future<ProductoAdmin> crearProducto(Map<String, dynamic> datos) =>
      _crearProducto(datos);

  /// Sube o reemplaza la imagen del producto (spec 013): multipart con
  /// el campo `archivo`. Solo ADMIN (autorización verificada en backend).
  Future<void> subirImagenProducto({
    required int productoId,
    required ImagenElegida imagen,
  }) => _subirImagen(productoId, imagen);

  Future<void> actualizarProducto(int id, Map<String, dynamic> datos) =>
      _actualizarProducto(id, datos);

  Future<void> desactivarProducto(int id) => _desactivarProducto(id);

  Future<void> eliminarProducto(int id) => _eliminarProducto(id);

  Future<void> crearUsuario(Map<String, dynamic> datos) => _crearUsuario(datos);

  Future<void> actualizarUsuario(int id, Map<String, dynamic> datos) =>
      _actualizarUsuario(id, datos);

  Future<void> eliminarUsuario(int id) => _eliminarUsuario(id);

  static Future<List<CategoriaAdmin>> _listarCategoriasRemoto() async {
    final respuesta = await _obtener('/api/categorias');
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(CategoriaAdmin.desdeJson)
        .toList();
  }

  static Future<List<ProductoAdmin>> _listarProductosRemoto(
    String? nombre,
  ) async {
    final uri = ConfiguracionApi.uri('/api/productos').replace(
      queryParameters: <String, String>{
        if (nombre != null && nombre.trim().isNotEmpty) 'nombre': nombre.trim(),
      },
    );
    final respuesta = await _obtenerUri(uri);
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(ProductoAdmin.desdeJson)
        .toList();
  }

  static Future<List<Usuario>> _listarUsuariosRemoto() async {
    final respuesta = await _obtener('/api/usuarios');
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(Usuario.desdeJson)
        .toList();
  }

  static Future<ResumenAdministracion> _obtenerResumenRemoto() async {
    final respuesta = await _obtener('/api/administracion/resumen');
    return ResumenAdministracion.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<List<Pedido>> _listarPedidosArchivadosRemoto(
    bool archivado,
  ) async {
    final respuesta = await _obtener(
      '/api/administracion/pedidos?archivado=$archivado',
    );
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(Pedido.desdeJson)
        .toList();
  }

  static Future<RespuestaHttp> _obtener(String ruta) =>
      _obtenerUri(ConfiguracionApi.uri(ruta));

  static Future<RespuestaHttp> _obtenerUri(Uri uri) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: uri,
      cabeceras: Sesion.cabeceras,
    );
    _validar(respuesta);
    return respuesta;
  }

  static Future<void> _crearCategoriaRemoto(String nombre) => enviarEscritura(
    metodo: 'POST',
    ruta: '/api/categorias',
    datos: <String, dynamic>{'nombre': nombre},
  );

  static Future<void> _actualizarCategoriaRemoto(
    int id,
    Map<String, dynamic> datos,
  ) =>
      enviarEscritura(metodo: 'PUT', ruta: '/api/categorias/$id', datos: datos);

  static Future<void> _desactivarCategoriaRemoto(int id) =>
      enviarEscritura(metodo: 'PUT', ruta: '/api/categorias/$id/desactivar');

  static Future<void> _eliminarCategoriaRemoto(int id) =>
      enviarEscritura(metodo: 'DELETE', ruta: '/api/categorias/$id');

  static Future<ProductoAdmin> _crearProductoRemoto(
    Map<String, dynamic> datos,
  ) async {
    final cuerpo = await enviarEscrituraConCuerpo(
      metodo: 'POST',
      ruta: '/api/productos',
      datos: datos,
    );
    return ProductoAdmin.desdeJson(jsonDecode(cuerpo) as Map<String, dynamic>);
  }

  static Future<void> _subirImagenRemoto(
    int productoId,
    ImagenElegida imagen,
  ) async {
    final respuesta = await ClienteApi.enviarArchivo(
      uri: ConfiguracionApi.uri('/api/productos/$productoId/imagen'),
      cabeceras: Sesion.cabeceras,
      campo: 'archivo',
      nombreArchivo: imagen.nombre,
      bytes: imagen.bytes,
      tipoContenido: imagen.tipoEfectivo,
    );
    _validar(respuesta);
  }

  static Future<void> _actualizarProductoRemoto(
    int id,
    Map<String, dynamic> datos,
  ) => enviarEscritura(metodo: 'PUT', ruta: '/api/productos/$id', datos: datos);

  static Future<void> _desactivarProductoRemoto(int id) =>
      enviarEscritura(metodo: 'PUT', ruta: '/api/productos/$id/desactivar');

  static Future<void> _eliminarProductoRemoto(int id) =>
      enviarEscritura(metodo: 'DELETE', ruta: '/api/productos/$id');

  static Future<void> _crearUsuarioRemoto(Map<String, dynamic> datos) =>
      enviarEscritura(metodo: 'POST', ruta: '/api/usuarios', datos: datos);

  static Future<void> _actualizarUsuarioRemoto(
    int id,
    Map<String, dynamic> datos,
  ) => enviarEscritura(metodo: 'PUT', ruta: '/api/usuarios/$id', datos: datos);

  static Future<void> _eliminarUsuarioRemoto(int id) =>
      enviarEscritura(metodo: 'DELETE', ruta: '/api/usuarios/$id');

  static void _validar(RespuestaHttp respuesta) {
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
  }
}
