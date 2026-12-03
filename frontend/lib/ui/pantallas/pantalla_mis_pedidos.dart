import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/formularios_operativos.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaMisPedidos extends StatefulWidget {
  final RepositorioPedidos repositorio;
  final ValueChanged<Pedido>? alSeguir;
  final ValueChanged<Pedido>? alRepetir;
  final Future<List<Pedido>> Function()? cargarPedidos;
  final bool soloLectura;
  final String titulo;

  const PantallaMisPedidos({
    super.key,
    required this.repositorio,
    this.alSeguir,
    this.alRepetir,
    this.cargarPedidos,
    this.soloLectura = false,
    this.titulo = 'Mis pedidos',
  });

  @override
  State<PantallaMisPedidos> createState() => _PantallaMisPedidosState();
}

class _PantallaMisPedidosState extends State<PantallaMisPedidos>
    with SingleTickerProviderStateMixin {
  late final TabController _control;
  List<Pedido> _pedidos = <Pedido>[];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _control = TabController(length: 2, vsync: this);
    _cargar();
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final pedidos = widget.cargarPedidos != null
          ? await widget.cargarPedidos!()
          : await widget.repositorio.listarPedidos(false);
      if (!mounted) return;
      setState(() {
        _pedidos = pedidos;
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
        _error = 'No se pudo cargar tus pedidos.';
        _cargando = false;
      });
    }
  }

  Future<void> _cancelar(Pedido pedido) async {
    await mostrarFormulario(
      context: context,
      titulo: 'Cancelar pedido',
      contenido: (VoidCallback cerrar) => FormularioCancelacionCliente(
        pedido: pedido,
        alCancelar: (Map<String, dynamic> datos) async {
          await widget.repositorio.cancelarPedido(pedido.id, datos);
          await _cargar();
          if (mounted) cerrar();
        },
      ),
    );
  }

  List<Pedido> _filtrar(bool activos) {
    return _pedidos.where((pedido) {
      return activos ? pedido.estaActivo : !pedido.estaActivo;
    }).toList();
  }

  Widget _lista(List<Pedido> pedidos, bool activos) {
    if (pedidos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: TarjetaCafeteria(
            icono: IconosCafeteria.pedidos,
            titulo: activos ? 'Sin pedidos en curso' : 'Sin historial',
            subtitulo: activos
                ? 'No tienes pedidos en curso.'
                : 'Aún no tienes pedidos anteriores.',
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      color: TemaCafeteria.naranja,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: pedidos.length,
        itemBuilder: (BuildContext context, int indice) {
          final Pedido pedido = pedidos[indice];
          return _tarjetaPedido(pedido, activos);
        },
      ),
    );
  }

  Widget _tarjetaPedido(Pedido pedido, bool activos) {
    final Color colorEstado = _colorEstado(pedido.estado);
    return TarjetaCafeteria(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: TemaCafeteria.acento,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      IconosCafeteria.pedidos,
                      color: TemaCafeteria.naranja,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Pedido ${pedido.folio}',
                    style: const TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorEstado.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: colorEstado.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  pedido.estadoVisible,
                  style: TextStyle(
                    color: colorEstado,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: <Widget>[
              _detallePedido(
                IconosCafeteria.calendario,
                Formato.fechaHora(pedido.fechaHoraEntrega),
              ),
              _detallePedido(
                IconosCafeteria.producto,
                '${pedido.items.length} producto(s)',
              ),
              _detallePedido(
                IconosCafeteria.pago,
                Formato.dinero(pedido.total),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!widget.soloLectura && activos)
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 4,
                children: <Widget>[
                  if (widget.alSeguir != null)
                    TextButton.icon(
                      onPressed: () => widget.alSeguir!(pedido),
                      icon: const Icon(IconosCafeteria.seguir),
                      label: const Text('Seguir pedido'),
                    ),
                  if (pedido.estado == 'PENDIENTE')
                    TextButton(
                      onPressed: () => _cancelar(pedido),
                      child: const Text('Cancelar pedido'),
                    ),
                ],
              ),
            )
          else if (!widget.soloLectura && widget.alRepetir != null)
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => widget.alRepetir!(pedido),
                icon: const Icon(IconosCafeteria.repetir),
                label: const Text('Repetir pedido'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _detallePedido(IconData icono, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icono, size: 16, color: TemaCafeteria.textoSuave),
        const SizedBox(width: 6),
        Text(
          texto,
          style: const TextStyle(
            color: TemaCafeteria.textoSuave,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Color _colorEstado(String estado) {
    switch (estado) {
      case 'LISTO':
      case 'ENTREGADO':
        return TemaCafeteria.exito;
      case 'CANCELADO':
        return TemaCafeteria.error;
      default:
        return TemaCafeteria.naranja;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        bottom: TabBar(
          controller: _control,
          tabs: const <Widget>[
            Tab(text: 'En curso'),
            Tab(text: 'Historial'),
          ],
        ),
      ),
      body: PanelEstado(
        cargando: _cargando,
        error: _error,
        mensajeVacio: '',
        child: TabBarView(
          controller: _control,
          children: <Widget>[
            _lista(_filtrar(true), true),
            _lista(_filtrar(false), false),
          ],
        ),
      ),
    );
  }
}
