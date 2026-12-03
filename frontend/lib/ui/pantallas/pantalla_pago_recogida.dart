import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../estado/carrito.dart';
import '../../estado/validador_entrega.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/iconos_cafeteria.dart';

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
  Pedido? _pedidoCreado;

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
      setState(() => _error = problema);
      return;
    }
    setState(() {
      _seleccionada = candidata;
      _error = null;
    });
  }

  Future<void> _confirmar() async {
    final problema = ValidadorEntrega.validar(
      _seleccionada,
      ahora: widget.referencia,
    );
    if (problema != null) {
      setState(() => _error = problema);
      return;
    }
    if (widget.carrito.estaVacio) {
      setState(() => _error = 'Agrega productos antes de continuar.');
      return;
    }
    setState(() {
      _procesando = true;
      _error = null;
    });
    try {
      final pedidoCreado =
          _pedidoCreado ??
          await widget.repositorio.crearPedido(<String, dynamic>{
            'fechaHoraEntrega': _seleccionada.toIso8601String(),
            'items': widget.carrito.toSolicitud(),
          });
      _pedidoCreado = pedidoCreado;
      final pedido = await widget.repositorio.pagarSimulado(pedidoCreado.id);
      if (!mounted) return;
      _pedidoCreado = null;
      widget.carrito.limpiar();
      widget.alPedidoCreado(pedido);
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(
        () =>
            _error = fallo.mensajeDeCampo('fechaHoraEntrega') ?? fallo.mensaje,
      );
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = _pedidoCreado == null
            ? 'No se pudo crear el pedido.'
            : 'No se pudo registrar el pago simulado.',
      );
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = Formato.dinero(widget.carrito.subtotal);
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      appBar: AppBar(
        leading: TextButton.icon(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          label: const Text('Volver'),
          style: TextButton.styleFrom(
            foregroundColor: TemaCafeteria.blanco,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
        ),
        title: const Text('Pago y recogida'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints restricciones) {
            final ancho = restricciones.maxWidth;
            final contenido = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _pasos(2),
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
                          style: const TextStyle(color: TemaCafeteria.error),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _procesando ? null : _confirmar,
                        child: const Text('Reintentar'),
                      ),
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
                onPressed: _procesando ? null : _confirmar,
                icon: const Icon(IconosCafeteria.listo),
                label: _procesando
                    ? const Text('Creando pedido...')
                    : const Text('Pagar y confirmar'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pago simulado · tu pedido quedará Pagado',
                style: TextStyle(fontSize: 12, color: TemaCafeteria.textoSuave),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pasos(int activo) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _paso('Carrito', IconosCafeteria.carrito, activo >= 1),
            const _LineaPaso(),
            _paso('Pago', IconosCafeteria.pago, activo >= 2),
            const _LineaPaso(),
            _paso('Confirmación', IconosCafeteria.listo, activo >= 3),
          ],
        ),
      ),
    );
  }

  Widget _paso(String etiqueta, IconData icono, bool activo) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: activo ? TemaCafeteria.naranja : TemaCafeteria.acento,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icono,
            size: 18,
            color: activo ? TemaCafeteria.blanco : TemaCafeteria.textoSuave,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          etiqueta,
          style: TextStyle(
            color: activo ? TemaCafeteria.azulMarino : TemaCafeteria.textoSuave,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Pide con al menos 10 minutos de anticipación. Recoges en el mostrador de la cafetería.',
                    style: TextStyle(
                      color: TemaCafeteria.textoSuave,
                      fontSize: 13,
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
                    fontSize: 17,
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
                    onSelected: (_) => setState(() => _seleccionada = fecha),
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
                  onPressed: _elegirOtraHora,
                ),
              ],
            ),
            const SizedBox(height: 14),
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
                fontSize: 17,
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
                    fontSize: 17,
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
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      Formato.dinero(item.subtotal),
                      style: const TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontSize: 13,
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
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtotal,
                    style: const TextStyle(
                      color: TemaCafeteria.naranja,
                      fontSize: 18,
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

class _LineaPaso extends StatelessWidget {
  const _LineaPaso();

  @override
  Widget build(BuildContext context) {
    return Container(width: 28, height: 2, color: TemaCafeteria.borde);
  }
}
