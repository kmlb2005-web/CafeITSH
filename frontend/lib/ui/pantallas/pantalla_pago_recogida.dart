import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../estado/carrito.dart';
import '../../estado/validador_entrega.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/pasos_compra.dart';

class PantallaPagoRecogida extends StatefulWidget {
  final Carrito carrito;
  final RepositorioPedidos repositorio;
  final ValueChanged<Pedido> alPedidoCreado;
  final DateTime? entregaInicial;
  final DateTime? referencia;

  const PantallaPagoRecogida({
    super.key,
    required this.carrito,
    required this.repositorio,
    required this.alPedidoCreado,
    this.entregaInicial,
    this.referencia,
  });

  @override
  State<PantallaPagoRecogida> createState() => _PantallaPagoRecogidaState();
}

class _PantallaPagoRecogidaState extends State<PantallaPagoRecogida> {
  late List<DateTime> _sugerencias;
  late DateTime _seleccionada;
  bool _procesando = false;
  String? _error;

  /// true solo cuando `_error` viene de la red o del servidor (se puede
  /// reintentar); los errores de validación nunca ofrecen "Reintentar" para
  /// no crear ni cobrar un pedido que el usuario no pidió.
  bool _errorReintentable = false;
  Pedido? _pedidoCreado;

  /// Sin sugerencias el horario de servicio de hoy ya terminó: no se puede
  /// crear ni pagar un pedido.
  bool get _horarioCerrado => _sugerencias.isEmpty;

  @override
  void initState() {
    super.initState();
    _sugerencias = ValidadorEntrega.sugerencias(ahora: widget.referencia);
    _seleccionada =
        widget.entregaInicial ??
        (_sugerencias.isNotEmpty
            ? _sugerencias.first
            : ValidadorEntrega.horaMinima(ahora: widget.referencia));
  }

  String _hora(DateTime fecha) {
    final dos = (int valor) => valor.toString().padLeft(2, '0');
    return '${dos(fecha.hour)}:${dos(fecha.minute)}';
  }

  Future<void> _elegirOtraHora() async {
    final hoy = ValidadorEntrega.ahoraEnMexico(referencia: widget.referencia);
    final inicio = DateTime(hoy.year, hoy.month, hoy.day);
    final fecha = await showDatePicker(
      context: context,
      initialDate: _seleccionada,
      firstDate: inicio,
      lastDate: inicio,
    );
    if (fecha == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_seleccionada),
    );
    if (hora == null || !mounted) return;
    final candidata = DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
      hora.hour,
      hora.minute,
    );
    final problema = ValidadorEntrega.validar(
      candidata,
      ahora: widget.referencia,
    );
    if (problema != null) {
      setState(() {
        _error = problema;
        _errorReintentable = false;
      });
      return;
    }
    setState(() {
      _seleccionada = candidata;
      // La hora cambió: el pedido creado con la selección anterior ya no aplica.
      _pedidoCreado = null;
      _error = null;
      _errorReintentable = false;
    });
  }

  /// Cambio de hora desde los chips de sugerencia: descarta el pedido creado
  /// con la selección anterior y limpia cualquier error previo.
  void _elegirSugerencia(DateTime fecha) {
    setState(() {
      _seleccionada = fecha;
      _pedidoCreado = null;
      _error = null;
      _errorReintentable = false;
    });
  }

  Future<void> _confirmar() async {
    final problema = ValidadorEntrega.validar(
      _seleccionada,
      ahora: widget.referencia,
    );
    if (problema != null) {
      setState(() {
        _error = problema;
        _errorReintentable = false;
      });
      return;
    }
    if (widget.carrito.estaVacio) {
      setState(() {
        _error = 'Agrega productos antes de continuar.';
        _errorReintentable = false;
      });
      return;
    }
    setState(() {
      _procesando = true;
      _error = null;
      _errorReintentable = false;
    });
    try {
      final pedidoCreado =
          _pedidoCreado ??
          await widget.repositorio.crearPedido(<String, dynamic>{
            'fechaHoraEntrega': _seleccionada.toIso8601String(),
            'items': widget.carrito.toSolicitud(),
          });
      // El botón pasa a indicar que se está registrando el pago, no que se
      // esté creando otro pedido.
      if (mounted) setState(() => _pedidoCreado = pedidoCreado);
      final pedido = await widget.repositorio.pagarSimulado(pedidoCreado.id);
      if (!mounted) return;
      _pedidoCreado = null;
      widget.carrito.limpiar();
      widget.alPedidoCreado(pedido);
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      final validacion = fallo.mensajeDeCampo('fechaHoraEntrega');
      setState(() {
        _error = validacion ?? fallo.mensaje;
        // Un rechazo del servidor sobre la fecha de entrega es una
        // validación: reintentar no cambiaría el resultado.
        _errorReintentable = validacion == null;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = mensajeDeError(
          fallo,
          _pedidoCreado == null
              ? 'No se pudo crear el pedido.'
              : 'No se pudo registrar el pago simulado.',
        );
        _errorReintentable = true;
      });
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = Formato.dinero(widget.carrito.subtotal);
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Pago y recogida',
            subtitulo: 'Elige la hora y confirma tu pedido',
            ilustracion: ModuloIlustracion.pago,
          ),
          Expanded(
            child: SafeArea(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints restricciones) {
                  final ancho = restricciones.maxWidth;
                  final contenido = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const PasosCompra(activo: 2),
                      _aviso(),
                      const SizedBox(height: 20),
                      _horarios(),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            const Icon(
                              IconosCafeteria.error,
                              size: 18,
                              color: TemaCafeteria.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: TemaCafeteria.error,
                                ),
                              ),
                            ),
                            // Solo los fallos de red/servidor se pueden
                            // reintentar: un error de validación no debe
                            // crear ni cobrar un pedido por su cuenta.
                            if (_errorReintentable) ...<Widget>[
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: _procesando ? null : _confirmar,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      _metodoPago(),
                    ],
                  );
                  if (ancho >= 900) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 3, child: contenido),
                          const SizedBox(width: 24),
                          SizedBox(width: 360, child: _resumen(subtotal)),
                        ],
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      contenido,
                      const SizedBox(height: 12),
                      _resumen(subtotal),
                      const SizedBox(height: 100),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: const BoxDecoration(
          color: TemaCafeteria.blanco,
          border: Border(top: BorderSide(color: TemaCafeteria.borde)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ElevatedButton.icon(
                onPressed: _procesando || _horarioCerrado ? null : _confirmar,
                icon: const Icon(IconosCafeteria.listo),
                label: _procesando
                    ? Text(
                        _pedidoCreado == null
                            ? 'Creando pedido...'
                            : 'Registrando pago...',
                      )
                    : const Text('Pagar y confirmar'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pago simulado · tu pedido quedará Pagado',
                style: TextStyle(
                  fontSize: TemaCafeteria.textoEtiqueta,
                  color: TemaCafeteria.textoSuave,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aviso() {
    return Card(
      color: TemaCafeteria.acento,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            const Icon(
              IconosCafeteria.reloj,
              size: 28,
              color: TemaCafeteria.naranja,
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Recogida en cafetería',
                    style: TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontSize: TemaCafeteria.textoBoton,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Pide con al menos 10 minutos de anticipación. Recoges en el mostrador de la cafetería.',
                    style: TextStyle(
                      color: TemaCafeteria.textoSuave,
                      fontSize: TemaCafeteria.textoAyuda,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _horarios() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(
                  IconosCafeteria.calendario,
                  color: TemaCafeteria.azulMarino,
                ),
                SizedBox(width: 10),
                Text(
                  'Hora de recogida',
                  style: TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontSize: TemaCafeteria.textoTitulo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                ..._sugerencias.map(
                  (fecha) => ChoiceChip(
                    label: IconTheme(
                      data: IconThemeData(
                        color: fecha == _seleccionada
                            ? TemaCafeteria.blanco
                            : TemaCafeteria.azulMarino,
                        size: 15,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(IconosCafeteria.reloj),
                          const SizedBox(width: 6),
                          Text(_hora(fecha)),
                        ],
                      ),
                    ),
                    selected: fecha == _seleccionada,
                    // Mientras se procesa el pago no se puede cambiar la hora.
                    onSelected: _procesando
                        ? null
                        : (_) => _elegirSugerencia(fecha),
                  ),
                ),
                ActionChip(
                  label: const IconTheme(
                    data: IconThemeData(
                      color: TemaCafeteria.azulMarino,
                      size: 15,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(IconosCafeteria.calendario),
                        SizedBox(width: 6),
                        Text('Otra hora'),
                      ],
                    ),
                  ),
                  onPressed: _procesando ? null : _elegirOtraHora,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_horarioCerrado)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: TemaCafeteria.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(
                    TemaCafeteria.radioControl,
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      IconosCafeteria.error,
                      size: 20,
                      color: TemaCafeteria.error,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'El horario de servicio de hoy ya terminó. '
                        'Vuelve mañana a partir de las 08:00.',
                        style: TextStyle(color: TemaCafeteria.error),
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'Seleccionada: ${_hora(_seleccionada)}',
                style: const TextStyle(
                  color: TemaCafeteria.azulMarino,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _metodoPago() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Row(
          children: <Widget>[
            Icon(IconosCafeteria.pago, color: TemaCafeteria.azulMarino),
            SizedBox(width: 10),
            Text(
              'Método de pago',
              style: TextStyle(
                color: TemaCafeteria.azulMarino,
                fontSize: TemaCafeteria.textoTitulo,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(
              IconosCafeteria.pago,
              color: TemaCafeteria.azulMarino,
            ),
            title: const Text('Pago simulado'),
            subtitle: const Text(
              'El pago real se hace en caja; aquí solo se registra un pago simulado.',
            ),
            trailing: const Icon(
              Icons.check_circle,
              color: TemaCafeteria.exito,
            ),
          ),
        ),
        const Align(
          alignment: Alignment.centerLeft,
          child: Chip(label: Text('SIMULADO')),
        ),
      ],
    );
  }

  Widget _resumen(String subtotal) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(IconosCafeteria.carrito, color: TemaCafeteria.azulMarino),
                SizedBox(width: 10),
                Text(
                  'Resumen de compra',
                  style: TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontSize: TemaCafeteria.textoTitulo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...widget.carrito.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${item.cantidad} × ${item.producto.nombre}',
                        style: const TextStyle(
                          color: TemaCafeteria.textoSuave,
                          fontSize: TemaCafeteria.textoAyuda,
                        ),
                      ),
                    ),
                    Text(
                      Formato.dinero(item.subtotal),
                      style: const TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontSize: TemaCafeteria.textoAyuda,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TemaCafeteria.acento,
                borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text(
                    'Total',
                    style: TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontSize: TemaCafeteria.textoTituloMediano,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtotal,
                    style: const TextStyle(
                      color: TemaCafeteria.naranja,
                      fontSize: TemaCafeteria.textoTituloMediano,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
