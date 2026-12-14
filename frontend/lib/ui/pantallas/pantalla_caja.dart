import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/categoria.dart';
import '../../modelos/corte_caja.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../modelos/producto.dart';
import '../../repositorios/repositorio_caja.dart';
import '../../repositorios/repositorio_menu.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/control_cantidad.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/formularios_operativos.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/imagen_producto.dart';
import '../widgets/panel_estado.dart';
import '../widgets/pestanas_pastilla.dart';

class PantallaCaja extends StatefulWidget {
  final RepositorioCaja repositorio;
  final RepositorioPedidos repositorioPedidos;
  final RepositorioMenu repositorioMenu;

  const PantallaCaja({
    super.key,
    required this.repositorio,
    required this.repositorioPedidos,
    required this.repositorioMenu,
  });

  @override
  State<PantallaCaja> createState() => _PantallaCajaState();
}

class _PantallaCajaState extends State<PantallaCaja>
    with SingleTickerProviderStateMixin {
  late final TabController _control;
  final TextEditingController _cliente = TextEditingController();
  final TextEditingController _busqueda = TextEditingController();
  final TextEditingController _busquedaCobro = TextEditingController();
  final Map<int, int> _cantidades = <int, int>{};

  /// Último dato conocido de cada producto: permite sumar el total y dibujar
  /// el pedido aunque el filtro o la búsqueda oculten el producto del catálogo
  /// (spec 017, A1/A2).
  final Map<int, Producto> _productosConocidos = <int, Producto>{};
  final Set<int> _pedidosExpandidos = <int>{};
  List<Categoria> _categorias = const <Categoria>[];
  List<Producto> _productos = const <Producto>[];
  List<Pedido> _pedidos = const <Pedido>[];
  CorteCaja? _corte;
  int? _categoria;
  int? _ultimoFolio;
  String? _fechaCorte;
  int _ordenCobro = 0;
  Future<void> Function()? _reintentarEscritura;
  bool _cargando = true;
  bool _cargaInicial = true;
  bool _registrando = false;
  bool _buscando = false;
  bool _cargandoCorte = false;
  bool _hayBusqueda = false;
  int _secuencia = 0;
  Timer? _temporizadorBusqueda;
  Timer? _temporizadorBusquedaCobro;
  String? _error;

  /// Error de la búsqueda de productos: se muestra junto al campo en lugar
  /// de reemplazar toda la pantalla (hallazgo 8).
  String? _errorBusqueda;

  @override
  void initState() {
    super.initState();
    _control = TabController(length: 3, vsync: this);
    _cargar();
  }

  @override
  void dispose() {
    _temporizadorBusqueda?.cancel();
    _temporizadorBusquedaCobro?.cancel();
    _control.dispose();
    _cliente.dispose();
    _busqueda.dispose();
    _busquedaCobro.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final int token = ++_secuencia;
    _temporizadorBusqueda?.cancel();
    _reintentarEscritura = null;
    setState(() {
      _cargando = true;
      _buscando = false;
      _error = null;
    });
    try {
      final resultados = await Future.wait<dynamic>(<Future<dynamic>>[
        widget.repositorioMenu.listarCategorias(),
        widget.repositorioMenu.listarProductos(
          _categoria,
          _busqueda.text.trim(),
        ),
        widget.repositorioPedidos.listarPedidos(false),
        widget.repositorio.obtenerCorte(_fechaCorte),
      ]);
      if (!mounted || token != _secuencia) return;
      setState(() {
        _categorias = resultados[0] as List<Categoria>;
        _productos = resultados[1] as List<Producto>;
        for (final Producto producto in _productos) {
          _productosConocidos[producto.id] = producto;
        }
        _pedidos = resultados[2] as List<Pedido>;
        _corte = resultados[3] as CorteCaja;
        _cargando = false;
        _buscando = false;
        _cargaInicial = false;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted || token != _secuencia) return;
      _publicarErrorCarga(fallo.mensaje);
    } catch (fallo) {
      if (!mounted || token != _secuencia) return;
      _publicarErrorCarga(
        mensajeDeError(fallo, 'No se pudo cargar la operación de caja.'),
      );
    }
  }

  /// Fallo de una carga: sin nada que mostrar se conserva el panel de
  /// reintento; con datos en pantalla se mantiene la última lista conocida y
  /// no se sustituye toda la interfaz (hallazgo 20).
  void _publicarErrorCarga(String mensaje) {
    if (!mounted) return;
    final bool sinDatos = _pedidos.isEmpty;
    setState(() {
      _error = sinDatos ? mensaje : null;
      _cargando = false;
      _buscando = false;
      _cargaInicial = false;
    });
  }

  /// Recarga solo los productos (búsqueda y categorías) sin reemplazar el
  /// árbol visual: el campo de búsqueda conserva el foco y no se disparan los
  /// cuatro destinos completos de `_cargar` por cada tecla.
  Future<void> _cargarProductos() async {
    final int token = ++_secuencia;
    // Una búsqueda nunca debe reactivar la escritura pendiente anterior
    // (hallazgo 5).
    _reintentarEscritura = null;
    try {
      final productos = await widget.repositorioMenu.listarProductos(
        _categoria,
        _busqueda.text.trim(),
      );
      if (!mounted || token != _secuencia) return;
      setState(() {
        _productos = productos;
        for (final Producto producto in productos) {
          _productosConocidos[producto.id] = producto;
        }
        _cargando = false;
        _buscando = false;
        _errorBusqueda = null;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted || token != _secuencia) return;
      setState(() {
        _errorBusqueda = fallo.mensaje;
        _cargando = false;
        _buscando = false;
      });
    } catch (fallo) {
      if (!mounted || token != _secuencia) return;
      setState(() {
        _errorBusqueda = mensajeDeError(
          fallo,
          'No se pudo actualizar los productos.',
        );
        _cargando = false;
        _buscando = false;
      });
    }
  }

  void _buscarProductos() {
    _temporizadorBusqueda?.cancel();
    if (!_buscando || _errorBusqueda != null) {
      setState(() {
        _buscando = true;
        _errorBusqueda = null;
      });
    }
    _temporizadorBusqueda = Timer(
      const Duration(milliseconds: 350),
      _cargarProductos,
    );
  }

  void _limpiarBusqueda() {
    _temporizadorBusqueda?.cancel();
    _busqueda.clear();
    setState(() {
      _hayBusqueda = false;
      _errorBusqueda = null;
    });
    _cargarProductos();
  }

  /// Búsqueda local de pedidos (pestaña Cobrar) con el mismo debounce de
  /// 350 ms que la del catálogo (hallazgo 10).
  void _buscarPedidos() {
    _temporizadorBusquedaCobro?.cancel();
    _temporizadorBusquedaCobro = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() {});
    });
  }

  /// Aviso de una operación fallida que no sustituye la pantalla (hallazgo 20).
  void _avisar(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  double get _total {
    double total = 0;
    for (final MapEntry<int, int> linea in _cantidades.entries) {
      final Producto? producto = _productosConocidos[linea.key];
      if (producto != null) total += producto.precio * linea.value;
    }
    return total;
  }

  int get _items =>
      _cantidades.values.fold<int>(0, (int suma, int valor) => suma + valor);

  Future<void> _registrar({Map<String, dynamic>? solicitud}) async {
    final datos =
        solicitud ??
        <String, dynamic>{
          if (_cliente.text.trim().isNotEmpty)
            'clienteNombre': _cliente.text.trim(),
          'items': _cantidades.entries
              .where((MapEntry<int, int> entry) => entry.value > 0)
              .map(
                (MapEntry<int, int> entry) => <String, dynamic>{
                  'productoId': entry.key,
                  'cantidad': entry.value,
                },
              )
              .toList(),
        };
    _reintentarEscritura = () => _registrar(solicitud: datos);
    setState(() {
      _registrando = true;
      _error = null;
    });
    try {
      final pedido = await widget.repositorio.registrarMostrador(datos);
      _cantidades.clear();
      _cliente.clear();
      _reintentarEscritura = null;
      await _cargar();
      if (mounted) {
        setState(() {
          _registrando = false;
          _ultimoFolio = pedido.id;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pedido ${pedido.folio} registrado y cobrado en efectivo.',
            ),
          ),
        );
      }
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(() {
        _registrando = false;
        // Se conserva el panel con "Reintentar" para volver a ejecutar la
        // misma escritura (hallazgo 20, comportamiento existente).
        _error = fallo.mensaje;
      });
      _avisar(fallo.mensaje);
    } catch (fallo) {
      if (!mounted) return;
      final String mensaje = mensajeDeError(
        fallo,
        'No se pudo registrar el pedido.',
      );
      setState(() {
        _registrando = false;
        _error = mensaje;
      });
      _avisar(mensaje);
    }
  }

  Future<void> _pagar(Pedido pedido) async {
    // Estado de la operación para mantener "Cerrar" deshabilitado mientras
    // el cobro está en curso (hallazgo 6).
    final ValueNotifier<bool> operacion = ValueNotifier<bool>(false);
    await mostrarFormulario(
      context: context,
      titulo: 'Cobrar pedido ${pedido.folio}',
      operacionEnCurso: operacion,
      contenido: (VoidCallback cerrar) {
        Future<void> cobrar(Map<String, dynamic> datos) async {
          operacion.value = true;
          try {
            _reintentarEscritura = () => cobrar(datos);
            await widget.repositorio.registrarPago(pedido.id, datos);
            _reintentarEscritura = null;
            await _cargar();
            if (mounted) cerrar();
          } finally {
            operacion.value = false;
          }
        }

        return FormularioPago(
          pedido: pedido,
          alPagar: cobrar,
          // El diálogo permanece abierto mostrando el error junto al
          // formulario: solo se avisa sin sustituir la pantalla (hallazgo 7).
          alFallar: _avisar,
        );
      },
    );
  }

  Future<void> _cancelar(Pedido pedido) async {
    final ValueNotifier<bool> operacion = ValueNotifier<bool>(false);
    await mostrarFormulario(
      context: context,
      titulo: 'Cancelar pedido ${pedido.folio}',
      operacionEnCurso: operacion,
      contenido: (VoidCallback cerrar) {
        Future<void> cancelar(Map<String, dynamic> datos) async {
          operacion.value = true;
          try {
            _reintentarEscritura = () => cancelar(datos);
            await widget.repositorio.cancelarPedido(pedido.id, datos);
            _reintentarEscritura = null;
            await _cargar();
            if (mounted) cerrar();
          } finally {
            operacion.value = false;
          }
        }

        return FormularioCancelacion(pedido: pedido, alCancelar: cancelar);
      },
    );
  }

  List<Pedido> get _pendientes =>
      _pedidos.where((Pedido pedido) => pedido.estado == 'PENDIENTE').toList();

  List<Pedido> get _cancelables => _pedidos
      .where(
        (Pedido pedido) =>
            pedido.estado == 'PENDIENTE' || pedido.estado == 'PAGADO',
      )
      .toList();

  // ---------------------------------------------------------------------------
  // Componentes visuales compartidos del módulo (spec 016)
  // ---------------------------------------------------------------------------

  Widget _contador(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: TemaCafeteria.azulCajaSuave,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: TemaCafeteria.azulCaja,
          fontSize: TemaCafeteria.textoMicro,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _insigniaEncabezado(IconData icono, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: TemaCafeteria.blanco.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icono,
            size: 14,
            color: TemaCafeteria.blanco.withValues(alpha: 0.8),
          ),
          const SizedBox(width: 6),
          Text(
            texto,
            style: TextStyle(
              color: TemaCafeteria.blanco.withValues(alpha: 0.92),
              fontSize: TemaCafeteria.textoMicro,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _franjaEncabezado() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            if (_ultimoFolio != null)
              _insigniaEncabezado(
                IconosCafeteria.pedidos,
                'Último folio: #$_ultimoFolio',
              ),
            _insigniaEncabezado(
              IconosCafeteria.pago,
              'Por cobrar: ${_pendientes.length}',
            ),
          ],
        ),
        const SizedBox(height: 8),
        PestanasPastilla(
          control: _control,
          pestanas: const <Pastilla>[
            Pastilla('Capturar', IconosCafeteria.pedidos),
            Pastilla('Cobrar', IconosCafeteria.pago),
            Pastilla('Corte', IconosCafeteria.caja),
          ],
        ),
      ],
    );
  }

  Widget _campoCliente() {
    return TextField(
      controller: _cliente,
      maxLength: 100,
      textInputAction: TextInputAction.next,
      decoration: const InputDecoration(
        labelText: 'Nombre del cliente (opcional)',
        prefixIcon: Icon(IconosCafeteria.perfil),
        counterText: '',
        isDense: true,
      ),
    );
  }

  Widget _campoBusqueda() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const Key('caja-busqueda-productos'),
          controller: _busqueda,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Buscar producto por nombre',
            prefixIcon: const Icon(IconosCafeteria.buscar),
            isDense: true,
            suffixIcon: _hayBusqueda
                ? IconButton(
                    tooltip: 'Limpiar búsqueda',
                    onPressed: _limpiarBusqueda,
                    icon: const Icon(IconosCafeteria.cerrar),
                  )
                : null,
          ),
          onChanged: (String texto) {
            final bool hay = texto.trim().isNotEmpty;
            if (hay != _hayBusqueda) setState(() => _hayBusqueda = hay);
            _buscarProductos();
          },
        ),
        if (_buscando) ...<Widget>[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: const LinearProgressIndicator(
              minHeight: 3,
              color: TemaCafeteria.azulCaja,
              backgroundColor: TemaCafeteria.azulCajaSuave,
            ),
          ),
        ],
        if (_errorBusqueda != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            _errorBusqueda!,
            style: const TextStyle(
              color: TemaCafeteria.error,
              fontSize: TemaCafeteria.textoAyuda,
            ),
          ),
        ],
      ],
    );
  }

  Widget _filtroCategoria() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
        border: Border.all(color: TemaCafeteria.borde),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            IconosCafeteria.producto,
            size: 18,
            color: TemaCafeteria.textoSuave,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _categoria ?? 0,
                isExpanded: true,
                icon: const Icon(
                  IconosCafeteria.desplegar,
                  color: TemaCafeteria.textoSuave,
                ),
                borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
                style: const TextStyle(
                  color: TemaCafeteria.azulMarino,
                  fontSize: TemaCafeteria.textoCuerpo,
                  fontWeight: FontWeight.w600,
                ),
                items: <DropdownMenuItem<int>>[
                  const DropdownMenuItem<int>(
                    value: 0,
                    child: Text('Todas las categorías'),
                  ),
                  ..._categorias.map(
                    (Categoria categoria) => DropdownMenuItem<int>(
                      value: categoria.id,
                      child: Text(categoria.nombre),
                    ),
                  ),
                ],
                onChanged: (int? valor) {
                  setState(
                    () =>
                        _categoria = valor == null || valor == 0 ? null : valor,
                  );
                  _cargarProductos();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _cambiarCantidad(Producto producto, int delta) {
    setState(() {
      final int actual = _cantidades[producto.id] ?? 0;
      _cantidades[producto.id] = (actual + delta).clamp(0, 99).toInt();
    });
  }

  void _quitarProducto(int productoId) {
    setState(() => _cantidades.remove(productoId));
  }

  BoxDecoration _decoracionProducto(bool seleccionado) {
    return BoxDecoration(
      color: seleccionado ? TemaCafeteria.azulCajaSuave : TemaCafeteria.blanco,
      borderRadius: BorderRadius.circular(TemaCafeteria.radioMediano),
      border: Border.all(
        color: seleccionado ? TemaCafeteria.azulCaja : TemaCafeteria.borde,
        width: seleccionado ? 1.4 : 1,
      ),
    );
  }

  Widget _tituloCatalogo(int total) {
    return Row(
      children: <Widget>[
        const Text(
          'Productos',
          style: TextStyle(
            color: TemaCafeteria.azulMarino,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 8),
        _contador('$total'),
      ],
    );
  }

  Widget _listaProductos(List<Producto> vendibles) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints restricciones) {
        final double ancho = restricciones.maxWidth;
        final int columnas = ancho >= 1000
            ? 3
            : ancho >= 560
            ? 2
            : 1;
        if (columnas == 1) {
          return Column(children: vendibles.map(_filaProducto).toList());
        }
        const double separacion = 10;
        final double anchoTarjeta =
            (ancho - separacion * (columnas - 1)) / columnas;
        return Wrap(
          spacing: separacion,
          runSpacing: separacion,
          children: vendibles
              .map(
                (Producto producto) => SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaProducto(producto),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _filaProducto(Producto producto) {
    final int cantidad = _cantidades[producto.id] ?? 0;
    final bool seleccionado = cantidad > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: _decoracionProducto(seleccionado),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(TemaCafeteria.radioMediano),
          child: InkWell(
            borderRadius: BorderRadius.circular(TemaCafeteria.radioMediano),
            onTap: () => _cambiarCantidad(producto, 1),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Row(
                children: <Widget>[
                  if (producto.imagen != null &&
                      producto.imagen!.isNotEmpty) ...<Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: ImagenProducto(
                          productoId: producto.id,
                          imagen: producto.imagen,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          producto.nombre,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TemaCafeteria.azulMarino,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: <Widget>[
                            if (producto.categoria.isNotEmpty) ...<Widget>[
                              Flexible(
                                child: Text(
                                  producto.categoria,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: TemaCafeteria.textoSuave,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                              const Text(
                                ' · ',
                                style: TextStyle(
                                  color: TemaCafeteria.textoSuave,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                            Text(
                              Formato.dinero(producto.precio),
                              style: const TextStyle(
                                color: TemaCafeteria.azulCaja,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ControlCantidad(
                    cantidad: cantidad,
                    compacto: true,
                    alCambiar: (int delta) => _cambiarCantidad(producto, delta),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tarjetaProducto(Producto producto) {
    final int cantidad = _cantidades[producto.id] ?? 0;
    final bool seleccionado = cantidad > 0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: _decoracionProducto(seleccionado),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioMediano),
        child: InkWell(
          borderRadius: BorderRadius.circular(TemaCafeteria.radioMediano),
          onTap: () => _cambiarCantidad(producto, 1),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: 36,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (producto.imagen != null &&
                          producto.imagen!.isNotEmpty) ...<Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 32,
                            height: 32,
                            child: ImagenProducto(
                              productoId: producto.id,
                              imagen: producto.imagen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          producto.nombre,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TemaCafeteria.azulMarino,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                      if (seleccionado) ...<Widget>[
                        const SizedBox(width: 6),
                        const Icon(
                          IconosCafeteria.listo,
                          size: 16,
                          color: TemaCafeteria.azulCaja,
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  producto.categoria.isEmpty
                      ? 'Sin categoría'
                      : producto.categoria,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TemaCafeteria.textoSuave,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      Formato.dinero(producto.precio),
                      style: const TextStyle(
                        color: TemaCafeteria.azulCaja,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    ControlCantidad(
                      cantidad: cantidad,
                      compacto: true,
                      alCambiar: (int delta) =>
                          _cambiarCantidad(producto, delta),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mensajeVacio(String texto) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
        border: Border.all(color: TemaCafeteria.borde),
      ),
      child: Row(
        children: <Widget>[
          const Icon(IconosCafeteria.producto, color: TemaCafeteria.textoSuave),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(color: TemaCafeteria.textoSuave),
            ),
          ),
        ],
      ),
    );
  }

  Widget _estadoVacio(String mensaje, IconData icono) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: TemaCafeteria.azulCajaSuave,
                shape: BoxShape.circle,
              ),
              child: Icon(icono, color: TemaCafeteria.azulCaja, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TemaCafeteria.textoSuave,
                fontSize: TemaCafeteria.textoAyuda,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _catalogo(List<Producto> vendibles, {required bool mostrarCliente}) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, mostrarCliente ? 12 : 0),
      children: <Widget>[
        if (mostrarCliente) ...<Widget>[
          _campoCliente(),
          const SizedBox(height: 10),
        ],
        _campoBusqueda(),
        if (_categorias.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          _filtroCategoria(),
        ],
        const SizedBox(height: 14),
        _tituloCatalogo(vendibles.length),
        const SizedBox(height: 8),
        if (vendibles.isEmpty)
          _mensajeVacio(
            _busqueda.text.trim().isEmpty
                ? 'No hay productos disponibles con este filtro.'
                : 'No hay productos que coincidan con "${_busqueda.text.trim()}".',
          )
        else
          _listaProductos(vendibles),
      ],
    );
  }

  List<(Producto, int)> get _lineasPedido {
    final List<(Producto, int)> lineas = <(Producto, int)>[];
    for (final MapEntry<int, int> linea in _cantidades.entries) {
      if (linea.value <= 0) continue;
      final Producto? producto = _productosConocidos[linea.key];
      if (producto != null) lineas.add((producto, linea.value));
    }
    return lineas;
  }

  Widget _lineasPedidoWidget() {
    final List<(Producto, int)> lineas = _lineasPedido;
    if (lineas.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              IconosCafeteria.carrito,
              size: 34,
              color: TemaCafeteria.textoSuave.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 8),
            const Text(
              'Aún no hay productos en el pedido',
              textAlign: TextAlign.center,
              style: TextStyle(color: TemaCafeteria.textoSuave, fontSize: 12.5),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      itemCount: lineas.length,
      separatorBuilder: (BuildContext context, int indice) =>
          const Divider(height: 14),
      itemBuilder: (BuildContext context, int indice) {
        final (Producto producto, int cantidad) = lineas[indice];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _contador('$cantidad ×'),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    producto.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    Formato.dinero(producto.precio),
                    style: const TextStyle(
                      color: TemaCafeteria.textoSuave,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              Formato.dinero(producto.precio * cantidad),
              style: const TextStyle(
                color: TemaCafeteria.azulMarino,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            InkWell(
              onTap: () => _quitarProducto(producto.id),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  IconosCafeteria.cerrar,
                  size: 15,
                  color: TemaCafeteria.textoSuave,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _panelPedido() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioTarjeta),
        border: Border.all(color: TemaCafeteria.borde),
        boxShadow: TemaCafeteria.sombraTarjeta,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Pedido actual',
                  style: TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _contador('$_items'),
            ],
          ),
          const SizedBox(height: 12),
          _campoCliente(),
          const SizedBox(height: 12),
          const Divider(height: 1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: _lineasPedidoWidget(),
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: TemaCafeteria.textoSuave,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                Formato.dinero(_total),
                style: const TextStyle(
                  color: TemaCafeteria.azulCaja,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _items == 0 || _registrando || _cargando
                ? null
                : _registrar,
            icon: const Icon(IconosCafeteria.caja, size: 18),
            label: const Text('Registrar y cobrar'),
            style: FilledButton.styleFrom(
              backgroundColor: TemaCafeteria.azulCaja,
              foregroundColor: TemaCafeteria.blanco,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barraFija() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: TemaCafeteria.blanco,
        border: Border(top: BorderSide(color: TemaCafeteria.borde)),
        boxShadow: TemaCafeteria.sombraBarra,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$_items producto(s)',
                  style: const TextStyle(
                    color: TemaCafeteria.textoSuave,
                    fontSize: 11.5,
                  ),
                ),
                Text(
                  Formato.dinero(_total),
                  style: const TextStyle(
                    color: TemaCafeteria.azulCaja,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: _items == 0 || _registrando || _cargando
                ? null
                : _registrar,
            icon: const Icon(IconosCafeteria.caja, size: 18),
            label: const Text('Registrar y cobrar'),
            style: FilledButton.styleFrom(
              backgroundColor: TemaCafeteria.azulCaja,
              foregroundColor: TemaCafeteria.blanco,
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
              ),
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _capturar() {
    final List<Producto> vendibles = _productos
        .where((Producto producto) => producto.sePuedeVender)
        .toList();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints restricciones) {
        final bool dosPaneles = restricciones.maxWidth >= 900;
        if (dosPaneles) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: _catalogo(vendibles, mostrarCliente: false)),
                const SizedBox(width: 16),
                SizedBox(width: 360, child: _panelPedido()),
              ],
            ),
          );
        }
        return Column(
          children: <Widget>[
            Expanded(child: _catalogo(vendibles, mostrarCliente: true)),
            _barraFija(),
          ],
        );
      },
    );
  }

  Widget _tituloSeccion(String titulo, int cantidad) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: TemaCafeteria.azulMarino,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _contador('$cantidad'),
        ],
      ),
    );
  }

  Widget _insigniaEstado(Pedido pedido) {
    final bool pendiente = pedido.estado == 'PENDIENTE';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: pendiente ? TemaCafeteria.acento : TemaCafeteria.azulCajaSuave,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        pedido.estadoVisible,
        style: TextStyle(
          color: pendiente ? TemaCafeteria.naranja : TemaCafeteria.azulCaja,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _datoPedido(IconData icono, String texto) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 14, color: TemaCafeteria.textoSuave),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: TemaCafeteria.textoSuave,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _alternarDetalle(int pedidoId) {
    setState(() {
      if (!_pedidosExpandidos.remove(pedidoId)) {
        _pedidosExpandidos.add(pedidoId);
      }
    });
  }

  Widget _detallePedido(Pedido pedido) {
    if (pedido.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'Sin productos en el detalle de este pedido.',
          style: TextStyle(color: TemaCafeteria.textoSuave, fontSize: 12),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: pedido.items.map((ItemPedido item) {
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: <Widget>[
              _contador('${item.cantidad} ×'),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.nombreProducto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                Formato.dinero(item.subtotal),
                style: const TextStyle(
                  color: TemaCafeteria.azulMarino,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _tarjetaPedido(Pedido pedido) {
    final bool pendiente = pedido.estado == 'PENDIENTE';
    final bool expandido = _pedidosExpandidos.contains(pedido.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioMediano),
        border: Border.all(color: TemaCafeteria.borde),
        boxShadow: TemaCafeteria.sombraTarjeta,
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _insigniaEstado(pedido),
                    const SizedBox(width: 8),
                    Text(
                      pedido.folio,
                      style: const TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      Formato.dinero(pedido.total),
                      style: const TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: <Widget>[
                    _datoPedido(IconosCafeteria.perfil, pedido.nombreVisible),
                    _datoPedido(IconosCafeteria.pedidos, pedido.tipoVisible),
                    if (pedido.fechaHoraEntrega != null)
                      _datoPedido(
                        IconosCafeteria.reloj,
                        Formato.fechaHora(pedido.fechaHoraEntrega),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (expandido)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: _detallePedido(pedido),
            ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: <Widget>[
                TextButton.icon(
                  onPressed: () => _alternarDetalle(pedido.id),
                  style: TextButton.styleFrom(
                    foregroundColor: TemaCafeteria.azulCaja,
                  ),
                  icon: Icon(
                    expandido
                        ? IconosCafeteria.contraer
                        : IconosCafeteria.desplegar,
                    size: 18,
                  ),
                  label: Text(expandido ? 'Ocultar' : 'Productos'),
                ),
                TextButton(
                  onPressed: () => _cancelar(pedido),
                  style: TextButton.styleFrom(
                    foregroundColor: TemaCafeteria.error,
                  ),
                  child: const Text('Cancelar'),
                ),
                if (pendiente)
                  FilledButton(
                    onPressed: () => _pagar(pedido),
                    style: FilledButton.styleFrom(
                      backgroundColor: TemaCafeteria.azulCaja,
                      foregroundColor: TemaCafeteria.blanco,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: const Text('Cobrar'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filtroCobro() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const Key('caja-busqueda-pedidos'),
          controller: _busquedaCobro,
          decoration: const InputDecoration(
            labelText: 'Buscar por folio o cliente',
            prefixIcon: Icon(IconosCafeteria.buscar),
            isDense: true,
          ),
          onChanged: (_) => _buscarPedidos(),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            const Text(
              'Ordenar por',
              style: TextStyle(color: TemaCafeteria.textoSuave, fontSize: 12),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: TemaCafeteria.blanco,
                  borderRadius: BorderRadius.circular(
                    TemaCafeteria.radioControl,
                  ),
                  border: Border.all(color: TemaCafeteria.borde),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _ordenCobro,
                    isExpanded: true,
                    icon: const Icon(
                      IconosCafeteria.desplegar,
                      color: TemaCafeteria.textoSuave,
                    ),
                    style: const TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    items: const <DropdownMenuItem<int>>[
                      DropdownMenuItem<int>(
                        value: 0,
                        child: Text('Hora de entrega'),
                      ),
                      DropdownMenuItem<int>(value: 1, child: Text('Folio')),
                      DropdownMenuItem<int>(value: 2, child: Text('Total')),
                    ],
                    onChanged: (int? valor) =>
                        setState(() => _ordenCobro = valor ?? 0),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Pedido> _filtrarYOrdenar(List<Pedido> pedidos) {
    final String consulta = _busquedaCobro.text.trim().toLowerCase();
    final List<Pedido> filtrados = consulta.isEmpty
        ? List<Pedido>.of(pedidos)
        : pedidos
              .where(
                (Pedido pedido) =>
                    pedido.folio.toLowerCase().contains(consulta) ||
                    pedido.nombreVisible.toLowerCase().contains(consulta),
              )
              .toList();
    int comparar(Pedido a, Pedido b) {
      switch (_ordenCobro) {
        case 1:
          return a.id.compareTo(b.id);
        case 2:
          return b.total.compareTo(a.total);
        default:
          final DateTime? horaA = a.fechaHoraEntrega;
          final DateTime? horaB = b.fechaHoraEntrega;
          if (horaA == null && horaB == null) return a.id.compareTo(b.id);
          if (horaA == null) return 1;
          if (horaB == null) return -1;
          return horaA.compareTo(horaB);
      }
    }

    filtrados.sort(comparar);
    return filtrados;
  }

  Widget _cobrar() {
    if (_cancelables.isEmpty) {
      return _estadoVacio(
        'No hay pedidos por cobrar o cancelar.',
        IconosCafeteria.pago,
      );
    }
    final List<Pedido> porCobrar = _filtrarYOrdenar(
      _cancelables
          .where((Pedido pedido) => pedido.estado == 'PENDIENTE')
          .toList(),
    );
    final List<Pedido> pagados = _filtrarYOrdenar(
      _cancelables.where((Pedido pedido) => pedido.estado == 'PAGADO').toList(),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        _filtroCobro(),
        const SizedBox(height: 14),
        if (porCobrar.isEmpty && pagados.isEmpty)
          _mensajeVacio('No hay pedidos que coincidan con la búsqueda.')
        else ...<Widget>[
          if (porCobrar.isNotEmpty) ...<Widget>[
            _tituloSeccion('Por cobrar', porCobrar.length),
            ...porCobrar.map(_tarjetaPedido),
          ],
          if (pagados.isNotEmpty) ...<Widget>[
            if (porCobrar.isNotEmpty) const SizedBox(height: 8),
            _tituloSeccion('Pagados · pendientes de entrega', pagados.length),
            ...pagados.map(_tarjetaPedido),
          ],
        ],
      ],
    );
  }

  Widget _metricaCorte(String etiqueta, String valor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(TemaCafeteria.radioPequeno),
        border: Border.all(color: TemaCafeteria.blanco.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            etiqueta,
            style: TextStyle(
              color: TemaCafeteria.blanco.withValues(alpha: 0.68),
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TemaCafeteria.blanco,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaMetodo(DesglosePago desglose) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
        border: Border.all(color: TemaCafeteria.borde),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: TemaCafeteria.azulCajaSuave,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              IconosCafeteria.pago,
              size: 19,
              color: TemaCafeteria.azulCaja,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  desglose.metodoVisible,
                  style: const TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${desglose.cantidad} pago(s)',
                  style: const TextStyle(
                    color: TemaCafeteria.textoSuave,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Text(
            Formato.dinero(desglose.monto),
            style: const TextStyle(
              color: TemaCafeteria.azulMarino,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  String _fechaComoTexto(DateTime fecha) {
    String dos(int valor) => valor.toString().padLeft(2, '0');
    return '${fecha.year}-${dos(fecha.month)}-${dos(fecha.day)}';
  }

  Future<void> _elegirFechaCorte() async {
    final DateTime hoy = Formato.ahoraEnMexico();
    final DateTime inicial = DateTime.tryParse(_fechaCorte ?? '') ?? hoy;
    final DateTime? elegida = await showDatePicker(
      context: context,
      initialDate: inicial.isAfter(hoy) ? hoy : inicial,
      firstDate: DateTime(2024),
      lastDate: hoy,
      helpText: 'Consultar corte',
      cancelText: 'Cancelar',
      confirmText: 'Consultar',
    );
    if (elegida == null || !mounted) return;
    await _cargarCorte(fecha: _fechaComoTexto(elegida));
  }

  Future<void> _cargarCorte({String? fecha}) async {
    setState(() => _cargandoCorte = true);
    try {
      final CorteCaja corte = await widget.repositorio.obtenerCorte(fecha);
      if (!mounted) return;
      setState(() {
        _corte = corte;
        _fechaCorte = fecha;
        _cargandoCorte = false;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() => _cargandoCorte = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            mensajeDeError(fallo, 'No se pudo consultar el corte.'),
          ),
        ),
      );
    }
  }

  Widget _selectorFechaCorte(CorteCaja corte) {
    final bool esHoy = corte.fecha == Formato.fechaOperativa();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              onTap: _cargandoCorte ? null : _elegirFechaCorte,
              borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: TemaCafeteria.blanco,
                  borderRadius: BorderRadius.circular(
                    TemaCafeteria.radioControl,
                  ),
                  border: Border.all(color: TemaCafeteria.borde),
                ),
                child: Row(
                  children: <Widget>[
                    if (_cargandoCorte)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: TemaCafeteria.azulCaja,
                        ),
                      )
                    else
                      const Icon(
                        IconosCafeteria.calendario,
                        size: 18,
                        color: TemaCafeteria.azulCaja,
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        corte.fecha,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TemaCafeteria.azulMarino,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(
                      IconosCafeteria.desplegar,
                      size: 18,
                      color: TemaCafeteria.textoSuave,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!esHoy) ...<Widget>[
            const SizedBox(width: 8),
            TextButton(
              onPressed: _cargandoCorte ? null : () => _cargarCorte(),
              child: const Text('Hoy'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _seccionCorte() {
    final corte = _corte;
    if (corte == null) {
      // Mientras carga el corte la pestaña nunca queda en blanco (hallazgo 18).
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: TemaCafeteria.azulCaja,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Cargando el corte del día...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TemaCafeteria.textoSuave,
                  fontSize: TemaCafeteria.textoAyuda,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        _selectorFechaCorte(corte),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: TemaCafeteria.azulCaja,
            borderRadius: BorderRadius.circular(TemaCafeteria.radioTarjeta),
            boxShadow: TemaCafeteria.sombraTarjeta,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    IconosCafeteria.pago,
                    size: 18,
                    color: TemaCafeteria.blanco.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Total cobrado',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: TemaCafeteria.blanco.withValues(alpha: 0.75),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    corte.fecha,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TemaCafeteria.blanco.withValues(alpha: 0.6),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                Formato.dinero(corte.totalCobrado),
                style: const TextStyle(
                  color: TemaCafeteria.blanco,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _metricaCorte('Pagos', '${corte.cantidadPagos}'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _metricaCorte(
                      'Cancelados',
                      '${corte.cancelados.cantidad}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Monto pagado y cancelado: '
                '${Formato.dinero(corte.cancelados.montoPagadoCancelado)}',
                style: TextStyle(
                  color: TemaCafeteria.blanco.withValues(alpha: 0.6),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (corte.desglosePorMetodo.isEmpty)
          _mensajeVacio('Aún no hay pagos registrados hoy.')
        else ...<Widget>[
          const Text(
            'Desglose por método',
            style: TextStyle(
              color: TemaCafeteria.azulMarino,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          ...corte.desglosePorMetodo.map(_filaMetodo),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          EncabezadoPantalla(
            titulo: 'Caja',
            subtitulo: 'Cobro, mostrador y corte del día',
            ilustracion: ModuloIlustracion.caja,
            colorFondo: TemaCafeteria.azulCaja,
            colorTitulo: TemaCafeteria.blanco,
            colorSubtitulo: TemaCafeteria.blanco.withValues(alpha: 0.72),
            colorIcono: TemaCafeteria.blanco,
            inferior: _franjaEncabezado(),
          ),
          Expanded(
            child: PanelEstado(
              cargando: _cargando && _cargaInicial,
              error: _error,
              mensajeVacio: '',
              alReintentar: _error == null
                  ? null
                  : _reintentarEscritura ?? _cargar,
              child: TabBarView(
                controller: _control,
                children: <Widget>[_capturar(), _cobrar(), _seccionCorte()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
