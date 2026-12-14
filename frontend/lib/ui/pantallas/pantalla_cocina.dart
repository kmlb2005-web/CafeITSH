import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_cocina.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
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
  Timer? _temporizador;
  DateTime _actualizado = Formato.ahoraEnMexico();
  List<Pedido> _pedidos = const <Pedido>[];
  bool _cargando = true;

  /// Token de secuencia: evita que una recarga vieja (el sondeo de 30 s)
  /// publique una lista anterior a la de una acción (hallazgo 4).
  int _secuencia = 0;

  /// Pedido cuya transición está en curso: mantiene deshabilitados los
  /// botones mientras responde el backend (hallazgo 1).
  int? _idPedidoEnAccion;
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
    final int token = ++_secuencia;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final pedidos = await widget.repositorio.listarPedidos();
      if (!mounted || token != _secuencia) return;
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
        _actualizado = Formato.ahoraEnMexico();
        _cargando = false;
      });
    } catch (fallo) {
      if (!mounted || token != _secuencia) return;
      final String mensaje = mensajeDeError(
        fallo,
        'Sin conexión con el servicio de cocina.',
      );
      setState(() {
        // Sin datos que mostrar se conserva el panel de reintento; con la
        // última lista en pantalla no se sustituye el tablero (hallazgo 20).
        _error = _pedidos.isEmpty ? mensaje : null;
        _cargando = false;
      });
    }
  }

  Future<void> _accion(Pedido pedido, String accion) async {
    // Cierre contra un segundo toque llegado antes de repintar los botones.
    if (_idPedidoEnAccion != null) return;
    setState(() {
      _cargando = true;
      _idPedidoEnAccion = pedido.id;
    });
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
    } catch (fallo) {
      if (!mounted) return;
      final String mensaje = mensajeDeError(
        fallo,
        'No se pudo actualizar el pedido.',
      );
      setState(() => _cargando = false);
      // El error de la transición no sustituye el tablero (hallazgo 20).
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    } finally {
      if (mounted) setState(() => _idPedidoEnAccion = null);
    }
  }

  String _tiempo(Pedido pedido) {
    final referencia = pedido.fechaHoraEntrega ?? pedido.creadoEn;
    if (referencia == null) return 'Sin hora de recogida';
    final minutos = Formato.ahoraEnMexico().difference(referencia).inMinutes;
    if (minutos >= 0) {
      return 'Recogida hace $minutos min';
    }
    return 'Faltan ${-minutos} min';
  }

  bool _retrasado(Pedido pedido) {
    final referencia = pedido.fechaHoraEntrega ?? pedido.creadoEn;
    if (referencia == null) return false;
    return Formato.ahoraEnMexico().difference(referencia).inMinutes > 0;
  }

  Widget _acciones(Pedido pedido) {
    final bool ocupado = _idPedidoEnAccion != null;
    switch (pedido.estado) {
      case 'PAGADO':
        return FilledButton(
          onPressed: ocupado ? null : () => _accion(pedido, 'preparacion'),
          child: const Text('Iniciar preparación'),
        );
      case 'EN_PREPARACION':
        return FilledButton(
          onPressed: ocupado ? null : () => _accion(pedido, 'listo'),
          child: const Text('Terminado'),
        );
      case 'LISTO':
        return FilledButton(
          onPressed: ocupado ? null : () => _accion(pedido, 'entregado'),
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
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Tablero de cocina',
            subtitulo: 'Prepara y entrega los pedidos',
            ilustracion: ModuloIlustracion.cocina,
            redondearInferior: true,
          ),
          Expanded(
            child: RefreshIndicator(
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
                    mensajeVacio: _pedidos.isEmpty
                        ? 'No hay pedidos en cocina.'
                        : '',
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            '${pedido.folio} · ${pedido.nombreVisible}',
                                            style: const TextStyle(
                                              color: TemaCafeteria.azulMarino,
                                              fontWeight: FontWeight.w800,
                                              fontSize:
                                                  TemaCafeteria.textoTitulo,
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
                                        fontSize: TemaCafeteria.textoEtiqueta,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ...pedido.items.map(
                                      (ItemPedido item) => Text(
                                        '${item.cantidad} × ${item.nombreProducto}',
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
          ),
        ],
      ),
    );
  }
}
