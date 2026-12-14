import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/almacenamiento/sesion.dart';
import '../../core/red/excepciones.dart';
import '../../estado/carrito.dart';
import '../../modelos/categoria.dart';
import '../../modelos/formato.dart';
import '../../modelos/menu_del_dia.dart';
import '../../modelos/producto.dart';
import '../../repositorios/repositorio_menu.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';
import '../widgets/tarjeta_producto.dart';

class PantallaInicio extends StatefulWidget {
  final RepositorioMenu repositorio;
  final Carrito carrito;
  final ValueChanged<Producto> alAbrirProducto;
  final VoidCallback alVerCarrito;

  const PantallaInicio({
    super.key,
    required this.repositorio,
    required this.carrito,
    required this.alAbrirProducto,
    required this.alVerCarrito,
  });

  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  final TextEditingController _busqueda = TextEditingController();
  List<Categoria> _categorias = <Categoria>[];
  List<Producto> _productos = <Producto>[];
  MenuDelDia? _menu;
  int? _categoriaSeleccionada;
  bool _cargando = true;
  bool _cargaInicial = true;

  /// true mientras se recarga la lista de productos (búsqueda o categoría):
  /// el indicador va dentro de la zona de resultados sin sustituir el
  /// contenido.
  bool _cargandoProductos = false;
  int _secuencia = 0;
  Timer? _temporizadorBusqueda;
  String? _error;

  /// true cuando hay una búsqueda o categoría en curso: el mensaje de estado
  /// vacío se adapta al filtro aplicado.
  bool get _hayFiltro =>
      _busqueda.text.trim().isNotEmpty || _categoriaSeleccionada != null;

  @override
  void dispose() {
    _temporizadorBusqueda?.cancel();
    _busqueda.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final int token = ++_secuencia;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final fecha = Formato.fechaOperativa();
      final resultados = await Future.wait<dynamic>(<Future<dynamic>>[
        widget.repositorio.listarCategorias(),
        widget.repositorio.listarProductos(
          _categoriaSeleccionada,
          _busqueda.text.trim(),
        ),
        widget.repositorio.menuDelDia(fecha),
      ]);
      if (!mounted || token != _secuencia) return;
      setState(() {
        _categorias = resultados[0] as List<Categoria>;
        _productos = resultados[1] as List<Producto>;
        _menu = resultados[2] as MenuDelDia?;
        _cargando = false;
        _cargaInicial = false;
        _cargandoProductos = false;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted || token != _secuencia) return;
      setState(() {
        _error = fallo.mensaje;
        _cargando = false;
        _cargaInicial = false;
        _cargandoProductos = false;
      });
    } catch (fallo) {
      if (!mounted || token != _secuencia) return;
      setState(() {
        _error = mensajeDeError(fallo, 'No se pudo cargar el menú.');
        _cargando = false;
        _cargaInicial = false;
        _cargandoProductos = false;
      });
    }
  }

  /// Recarga solo los productos (búsqueda y categorías) sin reemplazar el
  /// árbol visual: el campo de búsqueda conserva el foco y no se disparan las
  /// tres peticiones completas de `_cargar` por cada tecla.
  Future<void> _cargarProductos() async {
    final int token = ++_secuencia;
    setState(() => _cargandoProductos = true);
    try {
      final productos = await widget.repositorio.listarProductos(
        _categoriaSeleccionada,
        _busqueda.text.trim(),
      );
      if (!mounted || token != _secuencia) return;
      setState(() {
        _productos = productos;
        // En éxito se limpia el error: un fallo transitorio de la búsqueda
        // no debe dejar la pantalla en la tarjeta de error.
        _error = null;
        _cargando = false;
        _cargandoProductos = false;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted || token != _secuencia) return;
      setState(() {
        _error = fallo.mensaje;
        _cargando = false;
        _cargandoProductos = false;
      });
    } catch (fallo) {
      if (!mounted || token != _secuencia) return;
      setState(() {
        _error = mensajeDeError(fallo, 'No se pudo cargar el menú.');
        _cargando = false;
        _cargandoProductos = false;
      });
    }
  }

  void _buscarProductos() {
    _temporizadorBusqueda?.cancel();
    _temporizadorBusqueda = Timer(
      const Duration(milliseconds: 350),
      _cargarProductos,
    );
  }

  void _elegirCategoria(int? id) {
    setState(() => _categoriaSeleccionada = id);
    _cargarProductos();
  }

  Widget _chipCategoria(String etiqueta, int? id) {
    return ChoiceChip(
      label: Text(etiqueta),
      selected: _categoriaSeleccionada == id,
      onSelected: (_) => _elegirCategoria(id),
    );
  }

  Widget _tituloSeccion(String texto, double ancho) {
    return Text(
      texto,
      style: TextStyle(
        fontSize: ancho < 400
            ? TemaCafeteria.textoTitulo
            : TemaCafeteria.textoTituloMediano,
        fontWeight: FontWeight.w800,
        color: TemaCafeteria.azulMarino,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nombre = Sesion.usuario?.nombre.split(' ').first ?? 'cliente';
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.carrito,
          builder: (BuildContext context, Widget? _) {
            return Column(
              children: <Widget>[
                EncabezadoPantalla(
                  titulo: '¡Hola, $nombre!',
                  subtitulo: 'Cafetería ITSH',
                  ilustracion: ModuloIlustracion.inicio,
                ),
                Expanded(
                  child: PanelEstado(
                    cargando: _cargando && _cargaInicial,
                    error: _error,
                    mensajeVacio: '',
                    alReintentar: _error == null ? null : _cargar,
                    child: RefreshIndicator(
                      onRefresh: _cargar,
                      child: LayoutBuilder(
                        builder: (BuildContext context, BoxConstraints restricciones) {
                          final ancho = restricciones.maxWidth;
                          return ListView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                            children: <Widget>[
                              _tituloSeccion('Menú', ancho),
                              const SizedBox(height: 12),
                              Container(
                                padding: EdgeInsets.all(ancho < 500 ? 16 : 20),
                                decoration: BoxDecoration(
                                  color: TemaCafeteria.azulMarino,
                                  borderRadius: BorderRadius.circular(
                                    TemaCafeteria.radioTarjeta,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: TemaCafeteria.acento.withValues(
                                          alpha: 0.16,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          TemaCafeteria.radioControl,
                                        ),
                                      ),
                                      child: const Icon(
                                        IconosCafeteria.inicio,
                                        color: TemaCafeteria.naranja,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        'Pide antes del receso y recoge sin hacer fila.',
                                        style: TextStyle(
                                          color: TemaCafeteria.blanco,
                                          fontSize: ancho < 400
                                              ? TemaCafeteria.textoBoton
                                              : TemaCafeteria.textoTitulo,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_menu != null &&
                                  _menu!.publicado) ...<Widget>[
                                const SizedBox(height: 16),
                                Card(
                                  color: TemaCafeteria.acento,
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(
                                      'Menú del día publicado · '
                                      '${_menu!.productos.length} producto(s)',
                                      style: const TextStyle(
                                        color: TemaCafeteria.azulMarino,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              TextField(
                                controller: _busqueda,
                                decoration: const InputDecoration(
                                  labelText: 'Buscar producto',
                                  prefixIcon: Icon(IconosCafeteria.buscar),
                                ),
                                onChanged: (_) => _buscarProductos(),
                              ),
                              const SizedBox(height: 16),
                              _tituloSeccion('Categorías', ancho),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: <Widget>[
                                  _chipCategoria('Todo', null),
                                  ..._categorias.map(
                                    (categoria) => _chipCategoria(
                                      categoria.nombre,
                                      categoria.id,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              // Indicador inline de la búsqueda/categoría:
                              // acompaña a los resultados sin sustituirlos.
                              if (_cargandoProductos) ...<Widget>[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: TemaCafeteria.naranja,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Actualizando productos...',
                                      style: TextStyle(
                                        color: TemaCafeteria.textoSuave,
                                        fontSize: TemaCafeteria.textoAyuda,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (_productos.isNotEmpty) ...<Widget>[
                                _tituloSeccion('Productos', ancho),
                                const SizedBox(height: 10),
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  padding: EdgeInsets.zero,
                                  itemCount: _productos.length,
                                  separatorBuilder: (
                                    BuildContext contexto,
                                    int indice,
                                  ) => const SizedBox(height: 12),
                                  itemBuilder: (BuildContext contexto, int indice) {
                                    final producto = _productos[indice];
                                    return TarjetaProducto(
                                      producto: producto,
                                      alAbrir: () =>
                                          widget.alAbrirProducto(producto),
                                      alAgregar: () {
                                        widget.carrito.agregar(producto);
                                        ScaffoldMessenger.maybeOf(
                                          context,
                                        )?.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${producto.nombre} agregado al carrito',
                                            ),
                                            duration: const Duration(
                                              seconds: 2,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ] else if (!_cargandoProductos) ...<Widget>[
                                // Estado vacío dentro del ListView: la
                                // búsqueda, los chips y el menú siguen a la
                                // vista.
                                _tituloSeccion('Productos', ancho),
                                const SizedBox(height: 10),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(
                                      _hayFiltro
                                          ? 'No se encontraron productos con este filtro.'
                                          : 'Aún no hay productos disponibles en el menú.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: TemaCafeteria.textoSuave,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (widget.carrito.cantidad > 0)
                  Container(
                    decoration: const BoxDecoration(
                      color: TemaCafeteria.blanco,
                      border: Border(
                        top: BorderSide(color: TemaCafeteria.borde),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: widget.alVerCarrito,
                        icon: const Icon(IconosCafeteria.carrito),
                        label: Text(
                          'Ver carrito · ${widget.carrito.cantidad} · ${Formato.dinero(widget.carrito.subtotal)}',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
