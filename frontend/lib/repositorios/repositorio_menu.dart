import 'dart:convert';

import '../config/configuracion_api.dart';
import '../core/almacenamiento/sesion.dart';
import '../core/red/cliente_api.dart';
import '../core/red/excepciones.dart';
import '../core/red/respuesta_http.dart';
import '../core/red/utilidades.dart';
import '../modelos/categoria.dart';
import '../modelos/menu_del_dia.dart';
import '../modelos/producto.dart';
import '../modelos/producto_admin.dart';

Future<MenuDelDia?> Function(String fecha) _menuNoPublicado() {
  return (fecha) async => null;
}

Future<MenuDelDia> Function(String fecha) _crearMenuSimulado() {
  return (fecha) async => MenuDelDia(
    id: 0,
    fecha: fecha,
    publicado: false,
    productos: const <Producto>[],
  );
}

Future<MenuDelDia> Function(int id) _publicarMenuSimulado() {
  return (id) async => MenuDelDia(
    id: id,
    fecha: '',
    publicado: true,
    productos: const <Producto>[],
  );
}

Future<List<Producto>> Function(int id) _listaProductosVacia() {
  return (id) async => const <Producto>[];
}

Future<Producto> Function(int id, Map<String, dynamic> datos)
_productoMenuSimulado() {
  return (id, datos) async => const Producto(
    id: 0,
    nombre: '',
    descripcion: '',
    precio: 0,
    disponible: true,
    categoria: '',
  );
}

Future<Producto> Function(int id, int productoId, Map<String, dynamic> datos)
_productoMenuSimuladoActualizado() {
  return (id, productoId, datos) async => const Producto(
    id: 0,
    nombre: '',
    descripcion: '',
    precio: 0,
    disponible: true,
    categoria: '',
  );
}

class RepositorioMenu {
  final Future<List<Categoria>> Function() _categorias;
  final Future<List<Producto>> Function(int? categoriaId) _productos;
  final Future<List<Producto>> Function() _productosAdministracion;
  final Future<List<Producto>> Function(int? categoriaId, String? nombre)?
  _productosConNombre;
  final Future<MenuDelDia?> Function(String fecha) _menuPublicado;
  final Future<MenuDelDia> Function(String fecha) _crearMenu;
  final Future<MenuDelDia> Function(int id) _publicarMenu;
  final Future<List<Producto>> Function(int id) _listarMenuProductos;
  final Future<Producto> Function(int id, Map<String, dynamic> datos)
  _agregarMenuProducto;
  final Future<Producto> Function(
    int id,
    int productoId,
    Map<String, dynamic> datos,
  )
  _actualizarMenuProducto;

  RepositorioMenu()
    : _categorias = _obtenerCategoriasRemoto,
      _productos = _obtenerProductosRemoto,
      _productosAdministracion = _obtenerProductosAdministracionRemoto,
      _productosConNombre = _obtenerProductosRemoto,
      _menuPublicado = _obtenerMenuPublicadoRemoto,
      _crearMenu = _crearMenuRemoto,
      _publicarMenu = _publicarMenuRemoto,
      _listarMenuProductos = _listarMenuProductosRemoto,
      _agregarMenuProducto = _agregarMenuProductoRemoto,
      _actualizarMenuProducto = _actualizarMenuProductoRemoto;

  RepositorioMenu.prueba({
    required Future<List<Categoria>> Function() categorias,
    required Future<List<Producto>> Function(int? categoriaId) productos,
    Future<List<Producto>> Function()? productosAdministracion,
    Future<List<Producto>> Function(int? categoriaId, String? nombre)?
    productosConNombre,
    Future<MenuDelDia?> Function(String fecha)? menuPublicado,
    Future<MenuDelDia> Function(String fecha)? crearMenu,
    Future<MenuDelDia> Function(int id)? publicarMenu,
    Future<List<Producto>> Function(int id)? listarMenuProductos,
    Future<Producto> Function(int id, Map<String, dynamic> datos)?
    agregarMenuProducto,
    Future<Producto> Function(
      int id,
      int productoId,
      Map<String, dynamic> datos,
    )?
    actualizarMenuProducto,
  }) : _categorias = categorias,
       _productos = productos,
       _productosAdministracion =
           productosAdministracion ?? (() => productos(null)),
       _productosConNombre = productosConNombre,
       _menuPublicado = menuPublicado ?? _menuNoPublicado(),
       _crearMenu = crearMenu ?? _crearMenuSimulado(),
       _publicarMenu = publicarMenu ?? _publicarMenuSimulado(),
       _listarMenuProductos = listarMenuProductos ?? _listaProductosVacia(),
       _agregarMenuProducto = agregarMenuProducto ?? _productoMenuSimulado(),
       _actualizarMenuProducto =
           actualizarMenuProducto ?? _productoMenuSimuladoActualizado();

  Future<List<Categoria>> listarCategorias() => _categorias();

  Future<List<Producto>> listarProductosAdministracion() =>
      _productosAdministracion();

  Future<List<Producto>> listarProductos([
    int? categoriaId,
    String? nombre,
  ]) async {
    if (nombre == null || nombre.trim().isEmpty) {
      return _productos(categoriaId);
    }
    if (_productosConNombre != null) {
      return _productosConNombre(categoriaId, nombre);
    }
    final productos = await _productos(categoriaId);
    final texto = nombre.trim().toLowerCase();
    return productos
        .where(
          (Producto producto) => producto.nombre.toLowerCase().contains(texto),
        )
        .toList();
  }

  Future<MenuDelDia?> menuDelDia(String fecha) => _menuPublicado(fecha);

  Future<MenuDelDia> crearMenu(String fecha) => _crearMenu(fecha);

  Future<MenuDelDia> publicarMenu(int id) => _publicarMenu(id);

  Future<List<Producto>> listarProductosMenu(int id) =>
      _listarMenuProductos(id);

  Future<Producto> agregarProductoMenu(int id, Map<String, dynamic> datos) =>
      _agregarMenuProducto(id, datos);

  Future<Producto> actualizarProductoMenu(
    int id,
    int productoId,
    Map<String, dynamic> datos,
  ) => _actualizarMenuProducto(id, productoId, datos);

  static Future<List<Categoria>> _obtenerCategoriasRemoto() async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/menu/categorias'),
    );
    _validar(respuesta);
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(Categoria.desdeJson)
        .toList();
  }

  static Future<List<Producto>> _obtenerProductosRemoto(
    int? categoriaId, [
    String? nombre,
  ]) async {
    final uri = ConfiguracionApi.uri('/api/menu/productos').replace(
      queryParameters: <String, String>{
        if (categoriaId != null) 'categoria': '$categoriaId',
        if (nombre != null && nombre.trim().isNotEmpty) 'nombre': nombre.trim(),
      },
    );
    final respuesta = await ClienteApi.enviar(metodo: 'GET', uri: uri);
    _validar(respuesta);
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(Producto.desdeJson)
        .toList();
  }

  static Future<List<Producto>> _obtenerProductosAdministracionRemoto() async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/productos'),
      cabeceras: Sesion.cabeceras,
    );
    _validar(respuesta);
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(ProductoAdmin.desdeJson)
        .map(
          (ProductoAdmin producto) => Producto(
            id: producto.id,
            nombre: producto.nombre,
            descripcion: producto.descripcion,
            precio: producto.precio,
            disponible: producto.disponible,
            categoria: producto.categoriaNombre,
            activo: producto.activo,
            especial: producto.especial,
          ),
        )
        .toList();
  }

  static Future<MenuDelDia?> _obtenerMenuPublicadoRemoto(String fecha) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/menu/dia?fecha=$fecha'),
      cabeceras: Sesion.cabeceras,
    );
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (respuesta.codigo == 404) return null;
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
    return MenuDelDia.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<MenuDelDia> _crearMenuRemoto(String fecha) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/menu/dia'),
      cabeceras: <String, String>{
        ...Sesion.cabeceras,
        'Content-Type': 'application/json',
      },
      cuerpo: jsonEncode(<String, dynamic>{'fecha': fecha}),
    );
    _validar(respuesta);
    return MenuDelDia.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<MenuDelDia> _publicarMenuRemoto(int id) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/menu/dia/$id/publicar'),
      cabeceras: Sesion.cabeceras,
    );
    _validar(respuesta);
    return MenuDelDia.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<List<Producto>> _listarMenuProductosRemoto(int id) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'GET',
      uri: ConfiguracionApi.uri('/api/menu/dia/$id/productos'),
      cabeceras: Sesion.cabeceras,
    );
    _validar(respuesta);
    return decodificarLista(respuesta.cuerpo)
        .whereType<Map<String, dynamic>>()
        .map(Producto.desdeJson)
        .toList();
  }

  static Future<Producto> _agregarMenuProductoRemoto(
    int id,
    Map<String, dynamic> datos,
  ) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'POST',
      uri: ConfiguracionApi.uri('/api/menu/dia/$id/productos'),
      cabeceras: <String, String>{
        ...Sesion.cabeceras,
        'Content-Type': 'application/json',
      },
      cuerpo: jsonEncode(datos),
    );
    _validar(respuesta);
    return Producto.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static Future<Producto> _actualizarMenuProductoRemoto(
    int id,
    int productoId,
    Map<String, dynamic> datos,
  ) async {
    final respuesta = await ClienteApi.enviar(
      metodo: 'PUT',
      uri: ConfiguracionApi.uri('/api/menu/dia/$id/productos/$productoId'),
      cabeceras: <String, String>{
        ...Sesion.cabeceras,
        'Content-Type': 'application/json',
      },
      cuerpo: jsonEncode(datos),
    );
    _validar(respuesta);
    return Producto.desdeJson(decodificarMapa(respuesta.cuerpo));
  }

  static void _validar(RespuestaHttp respuesta) {
    if (respuesta.codigo == 401) {
      Sesion.cerrarPorExpiracion();
      throw const ExcepcionApi('Tu sesión terminó. Vuelve a iniciar sesión.');
    }
    if (!respuesta.esCorrecta) throw ExcepcionApi.desdeRespuesta(respuesta);
  }
}
