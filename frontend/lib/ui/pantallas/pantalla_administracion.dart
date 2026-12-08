import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/categoria_admin.dart';
import '../../modelos/formato.dart';
import '../../modelos/imagen_elegida.dart';
import '../../modelos/producto_admin.dart';
import '../../modelos/usuario.dart';
import '../../repositorios/repositorio_administracion.dart';
import '../../repositorios/repositorio_asistente_ia.dart';
import '../widgets/asistente_ia_admin.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/formularios_operativos.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/imagen_producto.dart';
import '../widgets/panel_estado.dart';
import '../widgets/pestanas_azules.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaAdministracion extends StatefulWidget {
  final RepositorioAdministracion repositorio;
  final RepositorioAsistenteIa repositorioAsistenteIa;
  final VoidCallback? alCerrarSesion;

  const PantallaAdministracion({
    super.key,
    required this.repositorio,
    required this.repositorioAsistenteIa,
    this.alCerrarSesion,
  });

  @override
  State<PantallaAdministracion> createState() => _PantallaAdministracionState();
}

class _PantallaAdministracionState extends State<PantallaAdministracion> {
  static const Set<String> _correosProtegidos = <String>{
    'admin@cafeitsh.mx',
    'caja@cafeitsh.mx',
    'cocina@cafeitsh.mx',
    'cliente@cafeitsh.mx',
  };

  List<CategoriaAdmin> _categorias = const <CategoriaAdmin>[];
  List<ProductoAdmin> _productos = const <ProductoAdmin>[];
  List<Usuario> _usuarios = const <Usuario>[];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final resultados = await Future.wait<dynamic>(<Future<dynamic>>[
        widget.repositorio.listarCategorias(),
        widget.repositorio.listarProductos(),
        widget.repositorio.listarUsuarios(),
      ]);
      if (!mounted) return;
      setState(() {
        _categorias = resultados[0] as List<CategoriaAdmin>;
        _productos = resultados[1] as List<ProductoAdmin>;
        _usuarios = resultados[2] as List<Usuario>;
        _cargando = false;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = fallo.mensaje;
        _cargando = false;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = mensajeDeError(
          fallo,
          'No se pudo cargar la información de administración.',
        );
        _cargando = false;
      });
    }
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    try {
      await accion();
      await _cargar();
    } on ExcepcionApi catch (fallo) {
      _avisar(fallo.mensaje);
    } catch (fallo) {
      _avisar(mensajeDeError(fallo, 'No se pudo completar la operación.'));
    }
  }

  void _avisar(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<bool> _confirmarEliminacion(String nombre) async {
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (BuildContext contexto) => AlertDialog(
        title: Text('Eliminar $nombre'),
        content: Text(
          '¿Eliminar "$nombre" de forma permanente? Esta acción no se puede deshacer.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    return respuesta ?? false;
  }

  Future<void> _eliminarCategoria(CategoriaAdmin categoria) async {
    if (!await _confirmarEliminacion(categoria.nombre)) return;
    await _ejecutar(() => widget.repositorio.eliminarCategoria(categoria.id));
  }

  Future<void> _eliminarProducto(ProductoAdmin producto) async {
    if (!await _confirmarEliminacion(producto.nombre)) return;
    await _ejecutar(() => widget.repositorio.eliminarProducto(producto.id));
  }

  Future<void> _eliminarUsuario(Usuario usuario) async {
    if (_correosProtegidos.contains(usuario.correo)) return;
    if (!await _confirmarEliminacion(usuario.nombre)) return;
    await _ejecutar(() => widget.repositorio.eliminarUsuario(usuario.id));
  }

  Future<void> _categoria(CategoriaAdmin? categoria) async {
    await mostrarFormulario(
      context: context,
      titulo: categoria == null ? 'Nueva categoría' : 'Editar categoría',
      contenido: (VoidCallback cerrar) => FormularioCategoria(
        categoria: categoria,
        alGuardar: (Map<String, dynamic> datos) async {
          if (categoria == null) {
            await widget.repositorio.crearCategoria(datos['nombre'] as String);
          } else {
            await widget.repositorio.actualizarCategoria(categoria.id, datos);
          }
          await _cargar();
          if (mounted) cerrar();
        },
      ),
    );
  }

  Future<void> _producto(ProductoAdmin? producto) async {
    if (_categorias.isEmpty && producto == null) {
      _avisar('Crea una categoría antes de registrar productos.');
      return;
    }
    await mostrarFormulario(
      context: context,
      titulo: producto == null ? 'Nuevo producto' : 'Editar producto',
      contenido: (VoidCallback cerrar) => FormularioProducto(
        categorias: _categorias,
        producto: producto,
        alGuardar: (Map<String, dynamic> datos, ImagenElegida? imagen) async {
          if (producto == null) {
            final creado = await widget.repositorio.crearProducto(datos);
            await _subirImagen(creado.id, imagen, 'Producto creado');
          } else {
            await widget.repositorio.actualizarProducto(producto.id, datos);
            await _subirImagen(producto.id, imagen, 'Cambios guardados');
          }
          await _cargar();
          if (mounted) cerrar();
        },
      ),
    );
  }

  /// Sube la imagen elegida después de guardar el producto (spec 013).
  /// Si la subida falla, el producto ya quedó guardado: se informa sin
  /// descartar los cambios.
  Future<void> _subirImagen(
    int productoId,
    ImagenElegida? imagen,
    String exito,
  ) async {
    if (imagen == null) return;
    try {
      await widget.repositorio.subirImagenProducto(
        productoId: productoId,
        imagen: imagen,
      );
    } on ExcepcionApi catch (fallo) {
      _avisar('$exito, pero la imagen no se pudo subir: ${fallo.mensaje}');
    } catch (fallo) {
      _avisar(
        '$exito, pero la imagen no se pudo subir: '
        '${mensajeDeError(fallo, 'No se pudo conectar con el servidor.')}',
      );
    }
  }

  Future<void> _usuario(Usuario? usuario) async {
    await mostrarFormulario(
      context: context,
      titulo: usuario == null ? 'Nuevo usuario' : 'Editar usuario',
      contenido: (VoidCallback cerrar) => FormularioUsuario(
        usuario: usuario,
        alGuardar: (Map<String, dynamic> datos) async {
          if (usuario == null) {
            await widget.repositorio.crearUsuario(datos);
          } else {
            await widget.repositorio.actualizarUsuario(usuario.id, datos);
          }
          await _cargar();
          if (mounted) cerrar();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: DefaultTabController(
        length: 4,
        child: Column(
          children: <Widget>[
            EncabezadoPantalla(
              titulo: 'Administración',
              subtitulo:
                  'Administra catálogos, usuarios y consulta el asistente IA.',
              ilustracion: ModuloIlustracion.administracion,
              acciones: <Widget>[
                if (widget.alCerrarSesion != null)
                  IconButton(
                    onPressed: widget.alCerrarSesion,
                    icon: const Icon(IconosCafeteria.cerrarSesion),
                    tooltip: 'Cerrar sesión',
                  ),
              ],
            ),
            PestanasAzules(
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: TemaCafeteria.blanco,
                unselectedLabelColor: TemaCafeteria.blanco.withValues(
                  alpha: 0.68,
                ),
                indicatorColor: TemaCafeteria.naranja,
                indicatorWeight: 3,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                tabs: const <Widget>[
                  Tab(text: 'Categorías'),
                  Tab(text: 'Productos'),
                  Tab(text: 'Usuarios'),
                  Tab(text: 'Asistente IA'),
                ],
              ),
            ),
            Expanded(
              child: PanelEstado(
                cargando: _cargando,
                error: _error,
                mensajeVacio: '',
                alReintentar: _error == null ? null : _cargar,
                child: LayoutBuilder(
                  builder:
                      (BuildContext context, BoxConstraints restricciones) {
                        final ancho = restricciones.maxWidth;
                        return RefreshIndicator(
                          onRefresh: _cargar,
                          child: TabBarView(
                            children: <Widget>[
                              _seccion(
                                'Nueva categoría',
                                () => _categoria(null),
                                _lista(
                                  _tarjetasCategorias(),
                                  ancho,
                                  'No hay categorías registradas.',
                                ),
                              ),
                              _seccion(
                                'Nuevo producto',
                                () => _producto(null),
                                _lista(
                                  _tarjetasProductos(),
                                  ancho,
                                  'No hay productos registrados.',
                                ),
                              ),
                              _seccion(
                                'Nuevo usuario',
                                () => _usuario(null),
                                _lista(
                                  _tarjetasUsuarios(),
                                  ancho,
                                  'No hay usuarios registrados.',
                                ),
                              ),
                              ListView(
                                padding: const EdgeInsets.all(16),
                                children: <Widget>[
                                  AsistenteIaAdmin(
                                    repositorio: widget.repositorioAsistenteIa,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seccion(String etiqueta, VoidCallback alCrear, Widget lista) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: alCrear,
              icon: const Icon(Icons.add, size: 18),
              label: Text(etiqueta),
            ),
          ),
        ),
        Expanded(child: lista),
      ],
    );
  }

  List<Widget> _tarjetasCategorias() {
    return _categorias
        .map(
          (CategoriaAdmin categoria) => TarjetaCafeteria(
            titulo: categoria.nombre,
            subtitulo: categoria.estadoVisible,
            icono: IconosCafeteria.calendario,
            colorIcono: categoria.activa
                ? TemaCafeteria.exito
                : TemaCafeteria.textoSuave,
            child: _acciones(
              editar: () => _categoria(categoria),
              cambiarEstado: () => _ejecutar(
                categoria.activa
                    ? () => widget.repositorio.desactivarCategoria(categoria.id)
                    : () => widget.repositorio.actualizarCategoria(
                        categoria.id,
                        <String, dynamic>{
                          'nombre': categoria.nombre,
                          'activa': true,
                        },
                      ),
              ),
              activo: categoria.activa,
              eliminar: () => _eliminarCategoria(categoria),
            ),
          ),
        )
        .toList();
  }

  List<Widget> _tarjetasProductos() {
    return _productos
        .map(
          (ProductoAdmin producto) => TarjetaCafeteria(
            titulo: producto.nombre,
            subtitulo: producto.categoriaNombre.isEmpty
                ? null
                : producto.categoriaNombre,
            icono: IconosCafeteria.producto,
            contenidoIcono: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ImagenProducto(
                productoId: producto.id,
                imagen: producto.imagen,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      Formato.dinero(producto.precio),
                      style: const TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontSize: TemaCafeteria.textoCuerpo,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      producto.estadoVisible,
                      style: TextStyle(
                        color: producto.activo
                            ? TemaCafeteria.exito
                            : TemaCafeteria.textoSuave,
                        fontSize: TemaCafeteria.textoEtiqueta,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _acciones(
                  editar: () => _producto(producto),
                  cambiarEstado: () => _ejecutar(
                    () => widget.repositorio.actualizarProducto(
                      producto.id,
                      <String, dynamic>{
                        'nombre': producto.nombre,
                        'descripcion': producto.descripcion,
                        'precio': producto.precio,
                        'activo': !producto.activo,
                        'especial': producto.especial,
                        'disponible': producto.disponible,
                        'categoriaId': producto.categoriaId,
                      },
                    ),
                  ),
                  activo: producto.activo,
                  eliminar: () => _eliminarProducto(producto),
                  etiquetaActiva: 'Activo',
                  etiquetaInactiva: 'Activar producto',
                ),
              ],
            ),
          ),
        )
        .toList();
  }

  List<Widget> _tarjetasUsuarios() {
    return _usuarios
        .map(
          (Usuario usuario) => TarjetaCafeteria(
            titulo: usuario.nombre,
            subtitulo: usuario.correo,
            icono: IconosCafeteria.usuarios,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      usuario.rolVisible,
                      style: const TextStyle(
                        color: TemaCafeteria.naranja,
                        fontSize: TemaCafeteria.textoEtiqueta,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      usuario.activo ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        color: usuario.activo
                            ? TemaCafeteria.exito
                            : TemaCafeteria.textoSuave,
                        fontSize: TemaCafeteria.textoEtiqueta,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (usuario.rol == 'CAJA' || usuario.rol == 'COCINA')
                  _acciones(
                    editar: () => _usuario(usuario),
                    cambiarEstado: () => _ejecutar(
                      () => widget.repositorio.actualizarUsuario(
                        usuario.id,
                        <String, dynamic>{
                          'nombre': usuario.nombre,
                          'correo': usuario.correo,
                          'rol': usuario.rol,
                          'activo': !usuario.activo,
                        },
                      ),
                    ),
                    activo: usuario.activo,
                    eliminar: _correosProtegidos.contains(usuario.correo)
                        ? null
                        : () => _eliminarUsuario(usuario),
                    etiquetaActiva: 'Desactivar',
                    etiquetaInactiva: 'Activar usuario',
                  )
                else
                  const Text(
                    'No administrable desde este panel',
                    style: TextStyle(
                      color: TemaCafeteria.textoSuave,
                      fontSize: TemaCafeteria.textoEtiqueta,
                    ),
                  ),
              ],
            ),
          ),
        )
        .toList();
  }

  Widget _acciones({
    required VoidCallback editar,
    required VoidCallback cambiarEstado,
    required bool activo,
    VoidCallback? eliminar,
    String etiquetaActiva = 'Desactivar',
    String etiquetaInactiva = 'Activar',
  }) {
    return Wrap(
      spacing: 4,
      children: <Widget>[
        TextButton(onPressed: editar, child: const Text('Editar')),
        TextButton(
          onPressed: cambiarEstado,
          child: Text(activo ? etiquetaActiva : etiquetaInactiva),
        ),
        if (eliminar != null)
          TextButton(onPressed: eliminar, child: const Text('Eliminar')),
      ],
    );
  }

  Widget _lista(List<Widget> tarjetas, double ancho, String mensajeVacio) {
    final padding = ancho < 600 ? 16.0 : 24.0;
    if (tarjetas.isEmpty) {
      return ListView(
        padding: EdgeInsets.all(padding),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                mensajeVacio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: TemaCafeteria.textoSuave),
              ),
            ),
          ),
        ],
      );
    }
    final columnas = ancho >= 1100
        ? 3
        : ancho >= 700
        ? 2
        : 1;
    final disponible = ancho - padding * 2;
    final anchoTarjeta = disponible > 0
        ? (disponible - 12 * (columnas - 1)) / columnas
        : ancho;
    return ListView(
      padding: EdgeInsets.all(padding),
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: tarjetas
              .map(
                (Widget tarjeta) =>
                    SizedBox(width: anchoTarjeta, child: tarjeta),
              )
              .toList(),
        ),
      ],
    );
  }
}
