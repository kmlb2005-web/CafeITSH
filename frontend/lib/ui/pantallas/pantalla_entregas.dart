import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_caja.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';

class PantallaEntregas extends StatefulWidget {
  final RepositorioPedidos repositorio;
  final RepositorioCaja repositorioCaja;

  const PantallaEntregas({
    super.key,
    required this.repositorio,
    required this.repositorioCaja,
  });

  @override
  State<PantallaEntregas> createState() => _PantallaEntregasState();
}

class _PantallaEntregasState extends State<PantallaEntregas> {
  List<Pedido> _pedidos = const <Pedido>[];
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
      final pedidos = await widget.repositorio.listarPedidos(false);
      if (!mounted) return;
      setState(() {
        _pedidos = pedidos
            .where((Pedido pedido) => pedido.estado == 'LISTO')
            .toList();
        _cargando = false;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = mensajeDeError(
          fallo,
          'No se pudo cargar la lista de entregas.',
        );
        _cargando = false;
      });
    }
  }

  Future<void> _entregar(Pedido pedido) async {
    setState(() => _cargando = true);
    try {
      await widget.repositorioCaja.marcarEntregado(pedido.id);
      await _cargar();
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = mensajeDeError(fallo, 'No se pudo marcar la entrega.');
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const EncabezadoPantalla(
              titulo: 'Entregas',
              subtitulo: 'Pedidos listos para entregar',
              ilustracion: ModuloIlustracion.entregas,
              padding: EdgeInsets.only(bottom: 8),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Pedidos listos por entregar: ${_pedidos.length}',
                  style: const TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            PanelEstado(
              cargando: _cargando,
              error: _error,
              mensajeVacio: _pedidos.isEmpty
                  ? 'No hay pedidos listos para entregar.'
                  : '',
              alReintentar: _error == null ? null : _cargar,
              child: Column(
                children: _pedidos
                    .map(
                      (Pedido pedido) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  const Icon(IconosCafeteria.listo),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      '${pedido.folio} · ${pedido.nombreVisible}',
                                      style: const TextStyle(
                                        color: TemaCafeteria.azulMarino,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${Formato.dinero(pedido.total)} · '
                                '${Formato.fechaHora(pedido.fechaHoraEntrega)}',
                              ),
                              const SizedBox(height: 8),
                              ...pedido.items.map(
                                (ItemPedido item) => Text(
                                  '${item.cantidad} × ${item.nombreProducto}',
                                ),
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton(
                                  onPressed: () => _entregar(pedido),
                                  child: const Text('Marcar entregado'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
