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
import '../widgets/formularios_operativos.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';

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
  final Map<int, int> _cantidades = <int, int>{};
  List<Categoria> _categorias = const <Categoria>[];
  List<Producto> _productos = const <Producto>[];
  List<Pedido> _pedidos = const <Pedido>[];
  CorteCaja? _corte;
  int? _categoria;
  int? _ultimoFolio;
  Future<void> Function()? _reintentarEscritura;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _control = TabController(length: 3, vsync: this);
    _cargar();
  }

  @override
  void dispose() {
    _control.dispose();
    _cliente.dispose();
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    _reintentarEscritura = null;
    setState(() {
      _cargando = true;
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
        widget.repositorio.obtenerCorte(),
      ]);
      if (!mounted) return;
      setState(() {
        _categorias = resultados[0] as List<Categoria>;
        _productos = resultados[1] as List<Producto>;
        _pedidos = resultados[2] as List<Pedido>;
        _corte = resultados[3] as CorteCaja;
        _cargando = false;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = fallo.mensaje;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar la operación de caja.';
        _cargando = false;
      });
    }
  }

  double get _total {
    double total = 0;
    for (final Producto producto in _productos) {
      final cantidad = _cantidades[producto.id] ?? 0;
      total += producto.precio * cantidad;
    }
    return total;
  }

  int get _items =>
      _cantidades.values.fold<int>(0, (int suma, int valor) => suma + valor);

  Future<void> _registrar({Map<String, dynamic>? solicitud}) async {
    if (solicitud == null && _items == 0) {
      setState(() => _error = 'Selecciona al menos un producto.');
      return;
    }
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
      _cargando = true;
      _error = null;
    });
    try {
      final pedido = await widget.repositorio.registrarMostrador(datos);
      _cantidades.clear();
      _cliente.clear();
      _reintentarEscritura = null;
      await _cargar();
      if (mounted) {
        setState(() => _ultimoFolio = pedido.id);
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
        _error = fallo.mensaje;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo registrar el pedido.';
        _cargando = false;
      });
    }
  }

  Future<void> _pagar(Pedido pedido) async {
    Future<void> cobrar(Map<String, dynamic> datos) async {
      _reintentarEscritura = () => cobrar(datos);
      await widget.repositorio.registrarPago(pedido.id, datos);
      _reintentarEscritura = null;
      await _cargar();
    }

    await mostrarFormulario(
      context: context,
      titulo: 'Cobrar pedido ${pedido.folio}',
      contenido: (VoidCallback cerrar) => FormularioPago(
        pedido: pedido,
        alPagar: cobrar,
        alFallar: (String mensaje) {
          if (!mounted) return;
          setState(() {
            _error = mensaje;
            _cargando = false;
          });
          cerrar();
        },
      ),
    );
  }

  Future<void> _cancelar(Pedido pedido) async {
    await mostrarFormulario(
      context: context,
      titulo: 'Cancelar pedido ${pedido.folio}',
      contenido: (VoidCallback cerrar) => FormularioCancelacion(
        pedido: pedido,
        alCancelar: (Map<String, dynamic> datos) async {
          await widget.repositorio.cancelarPedido(pedido.id, datos);
          await _cargar();
          if (mounted) cerrar();
        },
      ),
    );
  }

  Widget _encabezado() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: <Widget>[
        if (_ultimoFolio != null)
          Chip(label: Text('Último folio: #$_ultimoFolio')),
        Chip(label: Text('Pedidos por cobrar: ${_pendientes.length}')),
      ],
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

  Widget _capturar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _cliente,
          decoration: const InputDecoration(
            labelText: 'Nombre del cliente (opcional)',
          ),
          maxLength: 100,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _busqueda,
          decoration: const InputDecoration(
            labelText: 'Buscar producto por nombre',
            prefixIcon: Icon(IconosCafeteria.buscar),
          ),
          onChanged: (_) => _cargar(),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: <Widget>[
            ChoiceChip(
              label: const Text('Todas'),
              selected: _categoria == null,
              onSelected: (_) {
                setState(() => _categoria = null);
                _cargar();
              },
            ),
            ..._categorias.map(
              (Categoria categoria) => ChoiceChip(
                label: Text(categoria.nombre),
                selected: _categoria == categoria.id,
                onSelected: (_) {
                  setState(() => _categoria = categoria.id);
                  _cargar();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._productos
            .where((Producto p) => p.sePuedeVender)
            .map(
              (Producto producto) => Card(
                child: ListTile(
                  leading: const Icon(IconosCafeteria.producto),
                  title: Text(producto.nombre),
                  subtitle: Text(
                    '${Formato.dinero(producto.precio)} · ${producto.categoria}',
                  ),
                  trailing: SizedBox(
                    width: 110,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        IconButton(
                          onPressed: () => setState(
                            () => _cantidades[producto.id] =
                                ((_cantidades[producto.id] ?? 0) - 1)
                                    .clamp(0, 99)
                                    .toInt(),
                          ),
                          icon: const Icon(IconosCafeteria.quitar),
                        ),
                        Text('${_cantidades[producto.id] ?? 0}'),
                        IconButton(
                          onPressed: () => setState(
                            () => _cantidades[producto.id] =
                                (_cantidades[producto.id] ?? 0) + 1,
                          ),
                          icon: const Icon(IconosCafeteria.agregar),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('$_items producto(s) · ${Formato.dinero(_total)}'),
                FilledButton.icon(
                  onPressed: _items == 0 || _cargando ? null : _registrar,
                  icon: const Icon(IconosCafeteria.caja),
                  label: const Text('Registrar y cobrar'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _cobrar() {
    if (_cancelables.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay pedidos por cobrar o cancelar.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return Column(
      children: _cancelables
          .map(
            (Pedido pedido) => Card(
              child: ListTile(
                leading: const Icon(IconosCafeteria.pedidos),
                title: Text('${pedido.folio} · ${pedido.nombreVisible}'),
                subtitle: Text(
                  '${pedido.estadoVisible} · ${pedido.tipoVisible} · '
                  '${Formato.dinero(pedido.total)}',
                ),
                trailing: Wrap(
                  children: <Widget>[
                    TextButton(
                      onPressed: () => _cancelar(pedido),
                      child: const Text('Cancelar'),
                    ),
                    if (pedido.estado == 'PENDIENTE')
                      FilledButton(
                        onPressed: () => _pagar(pedido),
                        child: const Text('Cobrar'),
                      ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _seccionCorte() {
    final corte = _corte;
    if (corte == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              'Total cobrado: ${Formato.dinero(corte.totalCobrado)} · '
              '${corte.cantidadPagos} pago(s) · ${corte.cancelados.cantidad} cancelado(s)',
              style: const TextStyle(
                color: TemaCafeteria.azulMarino,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        ...corte.desglosePorMetodo.map(
          (DesglosePago desglose) => Card(
            child: ListTile(
              leading: const Icon(IconosCafeteria.pago),
              title: Text(desglose.metodoVisible),
              subtitle: Text('${desglose.cantidad} pago(s)'),
              trailing: Text(Formato.dinero(desglose.monto)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      appBar: AppBar(
        title: const Text('Caja'),
        bottom: TabBar(
          controller: _control,
          tabs: const <Widget>[
            Tab(text: 'Capturar'),
            Tab(text: 'Cobrar'),
            Tab(text: 'Corte'),
          ],
        ),
      ),
      body: PanelEstado(
        cargando: _cargando,
        error: _error,
        mensajeVacio: '',
        alReintentar: _error == null ? null : _reintentarEscritura ?? _cargar,
        child: Column(
          children: <Widget>[
            _encabezado(),
            Expanded(
              child: TabBarView(
                controller: _control,
                children: <Widget>[_capturar(), _cobrar(), _seccionCorte()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
