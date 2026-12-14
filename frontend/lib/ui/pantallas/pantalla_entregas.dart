import 'dart:async';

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
  Timer? _temporizador;
  List<Pedido> _pedidos = const <Pedido>[];
  bool _cargando = true;

  /// Token de secuencia: evita que una recarga vieja (el sondeo de 30 s)
  /// publique una lista anterior a la de una acción (hallazgo 4).
  int _secuencia = 0;

  /// Entrega en curso: mantiene deshabilitado el botón mientras responde el
  /// backend (mismo criterio que cocina, hallazgo 1).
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
      final pedidos = await widget.repositorio.listarPedidos(false);
      if (!mounted || token != _secuencia) return;
      setState(() {
        _pedidos = pedidos
            .where((Pedido pedido) => pedido.estado == 'LISTO')
            .toList();
        _cargando = false;
      });
    } catch (fallo) {
      if (!mounted || token != _secuencia) return;
      final String mensaje = mensajeDeError(
        fallo,
        'No se pudo cargar la lista de entregas.',
      );
      setState(() {
        // Sin datos que mostrar se conserva el panel de reintento; con la
        // última lista en pantalla no se sustituye el contenido (hallazgo 20).
        _error = _pedidos.isEmpty ? mensaje : null;
        _cargando = false;
      });
    }
  }

  /// Spec 009: entregar exige confirmar antes de ejecutar la transición.
  Future<bool> _confirmarEntrega(Pedido pedido) async {
    final bool? respuesta = await showDialog<bool>(
      context: context,
      builder: (BuildContext contexto) => AlertDialog(
        title: const Text('Marcar entregado'),
        content: Text('¿Confirmar la entrega del pedido ${pedido.folio}?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Entregar'),
          ),
        ],
      ),
    );
    return respuesta ?? false;
  }

  Future<void> _entregar(Pedido pedido) async {
    // Cierre contra un segundo toque llegado antes de repintar el botón.
    if (_idPedidoEnAccion != null) return;
    if (!await _confirmarEntrega(pedido)) return;
    if (!mounted) return;
    setState(() {
      _cargando = true;
      _idPedidoEnAccion = pedido.id;
    });
    try {
      await widget.repositorioCaja.marcarEntregado(pedido.id);
      await _cargar();
    } catch (fallo) {
      if (!mounted) return;
      final String mensaje = mensajeDeError(
        fallo,
        'No se pudo marcar la entrega.',
      );
      setState(() => _cargando = false);
      // El error de la entrega no sustituye la lista (hallazgo 20).
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    } finally {
      if (mounted) setState(() => _idPedidoEnAccion = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Entregas',
            subtitulo: 'Pedidos listos para entregar',
            ilustracion: ModuloIlustracion.entregas,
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
                    cargando: _cargando && _pedidos.isEmpty,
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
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
                                        onPressed: _idPedidoEnAccion != null
                                            ? null
                                            : () => _entregar(pedido),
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
          ),
        ],
      ),
    );
  }
}
