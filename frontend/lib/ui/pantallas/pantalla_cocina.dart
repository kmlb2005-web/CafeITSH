import 'dart:async';

import 'package:flutter/material.dart';

import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_cocina.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';

class PantallaCocina extends StatefulWidget {
  final RepositorioCocina repositorio;
  final RepositorioPedidos? repositorioPedidos;

  const PantallaCocina({
    super.key,
    required this.repositorio,
    this.repositorioPedidos,
  });

  @override
  State<PantallaCocina> createState() => _PantallaCocinaState();
}

class _PantallaCocinaState extends State<PantallaCocina> {
  static const int _minutosTolerancia = 10;
  Timer? _temporizador;
  DateTime _actualizado = DateTime.now();
  List<Pedido> _pedidos = const <Pedido>[];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
    _temporizador = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _cargar(),
    );
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final pedidos = await widget.repositorio.listarPedidos();
      if (!mounted) return;
      setState(() {
        _pedidos =
            pedidos
                .where(
                  (Pedido pedido) =>
                      pedido.estado == 'PAGADO' ||
                      pedido.estado == 'EN_PREPARACION' ||
                      pedido.estado == 'LISTO',
                )
                .toList()
              ..sort(
                (Pedido a, Pedido b) =>
                    (a.fechaHoraEntrega ?? a.creadoEn ?? DateTime.now())
                        .compareTo(
                          b.fechaHoraEntrega ?? b.creadoEn ?? DateTime.now(),
                        ),
              );
        _actualizado = DateTime.now();
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Sin conexión con el servicio de cocina.';
        _cargando = false;
      });
    }
  }

  Future<void> _accion(Pedido pedido, String accion) async {
    setState(() => _cargando = true);
    try {
      switch (accion) {
        case 'preparacion':
          await widget.repositorio.iniciarPreparacion(pedido.id);
          break;
        case 'listo':
          await widget.repositorio.marcarListo(pedido.id);
          break;
        case 'entregado':
          await widget.repositorio.marcarEntregado(pedido.id);
          break;
      }
      await _cargar();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo actualizar el pedido.';
        _cargando = false;
      });
    }
  }

  String _tiempo(Pedido pedido) {
    final referencia = pedido.fechaHoraEntrega ?? pedido.creadoEn;
    if (referencia == null) return 'Sin hora de recogida';
    final minutos = DateTime.now().difference(referencia).inMinutes;
    if (minutos >= 0) {
      return 'Recogida hace $minutos min';
    }
    final restantes = -minutos;
    if (restantes <= _minutosTolerancia) {
      return 'Faltan $restantes min';
    }
    return 'Faltan $restantes min';
  }

  bool _retrasado(Pedido pedido) {
    final referencia = pedido.fechaHoraEntrega ?? pedido.creadoEn;
    if (referencia == null) return false;
    return DateTime.now().difference(referencia).inMinutes > 0;
  }

  Widget _acciones(Pedido pedido) {
    switch (pedido.estado) {
      case 'PAGADO':
        return FilledButton(
          onPressed: () => _accion(pedido, 'preparacion'),
          child: const Text('Iniciar preparación'),
        );
      case 'EN_PREPARACION':
        return FilledButton(
          onPressed: () => _accion(pedido, 'listo'),
          child: const Text('Terminado'),
        );
      case 'LISTO':
        return FilledButton(
          onPressed: () => _accion(pedido, 'entregado'),
          child: const Text('Marcar entregado'),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      appBar: AppBar(title: const Text('Tablero de cocina')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    const Icon(IconosCafeteria.cocina),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pedidos activos: ${_pedidos.length} · '
                        'Actualizado: ${Formato.horaConSegundos(_actualizado)}',
                      ),
                    ),
                    IconButton(
                      onPressed: _cargar,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Actualizar',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            PanelEstado(
              cargando: _cargando && _pedidos.isEmpty,
              error: _error,
              mensajeVacio: _pedidos.isEmpty ? 'No hay pedidos en cocina.' : '',
              alReintentar: _error == null ? null : _cargar,
              child: Column(
                children: _pedidos
                    .map(
                      (Pedido pedido) => Card(
                        color: _retrasado(pedido)
                            ? TemaCafeteria.error.withValues(alpha: 0.08)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      '${pedido.folio} · ${pedido.nombreVisible}',
                                      style: const TextStyle(
                                        color: TemaCafeteria.azulMarino,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 17,
                                      ),
                                    ),
                                  ),
                                  Chip(label: Text(pedido.estadoVisible)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tipo: ${pedido.tipoVisible} · '
                                'Registro: ${Formato.horaConSegundos(pedido.creadoEn)}',
                              ),
                              Text(
                                'Recolección: '
                                '${Formato.horaConSegundos(pedido.fechaHoraEntrega)}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${_tiempo(pedido)}${_retrasado(pedido) ? ' · Retrasado' : ''}',
                                style: TextStyle(
                                  color: _retrasado(pedido)
                                      ? TemaCafeteria.error
                                      : TemaCafeteria.textoSuave,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Actualizado: '
                                '${Formato.horaConSegundos(pedido.actualizadoEn ?? pedido.creadoEn)}',
                                style: const TextStyle(
                                  color: TemaCafeteria.textoSuave,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...pedido.items.map(
                                (ItemPedido item) => Text(
                                  '${item.cantidad}x ${item.nombreProducto}',
                                ),
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: _acciones(pedido),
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
