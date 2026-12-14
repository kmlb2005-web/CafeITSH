import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../estado/avisos.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaEstadoPedido extends StatefulWidget {
  final Pedido pedidoInicial;
  final RepositorioPedidos repositorio;
  final ValueChanged<Pedido> alVerPedidoListo;
  final Avisos? avisos;

  const PantallaEstadoPedido({
    super.key,
    required this.pedidoInicial,
    required this.repositorio,
    required this.alVerPedidoListo,
    this.avisos,
  });

  @override
  State<PantallaEstadoPedido> createState() => _PantallaEstadoPedidoState();
}

class _PantallaEstadoPedidoState extends State<PantallaEstadoPedido> {
  static const List<String> _pasos = <String>[
    'Pendiente',
    'Pagado',
    'En preparación',
    'Listo',
    'Entregado',
  ];

  late Pedido _pedido;
  Timer? _temporizador;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pedido = widget.pedidoInicial;
    if (_pedido.estado == 'LISTO') {
      widget.avisos?.registrarListo(
        _pedido.id,
        _pedido.actualizadoEn ?? _pedido.creadoEn,
      );
    }
    _temporizador = Timer.periodic(const Duration(seconds: 10), (_) {
      _actualizar();
    });
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  Future<void> _actualizar() async {
    try {
      final pedido = await widget.repositorio.obtenerPedido(_pedido.id);
      if (!mounted) return;
      if (pedido.estado == 'LISTO') {
        widget.avisos?.registrarListo(pedido.id, pedido.actualizadoEn);
      }
      if (pedido.estado == 'ENTREGADO' || pedido.estado == 'CANCELADO') {
        _temporizador?.cancel();
      }
      setState(() {
        _pedido = pedido;
        _error = null;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(() => _error = fallo.mensaje);
    } catch (fallo) {
      if (!mounted) return;
      setState(
        () =>
            _error = mensajeDeError(fallo, 'No se pudo actualizar el estado.'),
      );
    }
  }

  int get _indiceEstado {
    const estados = <String>[
      'PENDIENTE',
      'PAGADO',
      'EN_PREPARACION',
      'LISTO',
      'ENTREGADO',
    ];
    final indice = estados.indexOf(_pedido.estado);
    return indice < 0 ? 0 : indice;
  }

  void _mostrarRecibo() {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Recibo ${_pedido.folio}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ..._pedido.items.map(
                  (ItemPedido item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${item.cantidad}x ${item.nombreProducto}',
                            style: const TextStyle(
                              color: TemaCafeteria.azulMarino,
                            ),
                          ),
                        ),
                        Text(
                          Formato.dinero(item.subtotal),
                          style: const TextStyle(
                            color: TemaCafeteria.azulMarino,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 20),
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Total',
                        style: TextStyle(
                          color: TemaCafeteria.azulMarino,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      Formato.dinero(_pedido.total),
                      style: const TextStyle(
                        color: TemaCafeteria.naranja,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool listo = _pedido.estado == 'LISTO';
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          EncabezadoPantalla(
            titulo: 'Pedido ${_pedido.folio}',
            subtitulo: 'Seguimiento de tu pedido',
            ilustracion: ModuloIlustracion.pedidos,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints restricciones) {
                final bool ancho = restricciones.maxWidth >= 700;
                final EdgeInsets padding = EdgeInsets.all(ancho ? 24 : 16);
                final Widget cabecera = _tarjetaCabecera(listo);
                final Widget lineaTiempo = _tarjetaLineaTiempo();
                final Widget resumen = _tarjetaResumen();
                return ListView(
                  padding: padding,
                  children: <Widget>[
                    if (ancho)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: cabecera),
                          const SizedBox(width: 16),
                          Expanded(child: lineaTiempo),
                        ],
                      )
                    else ...<Widget>[
                      cabecera,
                      const SizedBox(height: 16),
                      lineaTiempo,
                    ],
                    const SizedBox(height: 16),
                    resumen,
                    const SizedBox(height: 16),
                    TarjetaCafeteria(
                      icono: IconosCafeteria.pedidos,
                      titulo: 'Ver recibo',
                      subtitulo: 'Consulta el detalle de tu compra',
                      alTocar: _mostrarRecibo,
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: TemaCafeteria.textoSuave,
                      ),
                    ),
                    if (listo) ...<Widget>[
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: () => widget.alVerPedidoListo(_pedido),
                        icon: const Icon(IconosCafeteria.listo),
                        label: const Text('Ver aviso de pedido listo'),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaCabecera(bool listo) {
    return TarjetaCafeteria(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: listo
                      ? TemaCafeteria.exito.withValues(alpha: 0.12)
                      : TemaCafeteria.acento,
                  borderRadius: BorderRadius.circular(
                    TemaCafeteria.radioMediano,
                  ),
                ),
                child: Icon(
                  listo ? IconosCafeteria.listo : IconosCafeteria.reloj,
                  color: listo ? TemaCafeteria.exito : TemaCafeteria.naranja,
                  size: 32,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    listo
                        ? '¡Tu pedido está listo!'
                        : 'Seguimiento de tu pedido',
                    style: const TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontSize: TemaCafeteria.textoTituloGrande,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pedido ${_pedido.folio}',
                    style: const TextStyle(color: TemaCafeteria.textoSuave),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _etiquetaEstado(_pedido.estadoVisible),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              const Icon(
                IconosCafeteria.calendario,
                size: 18,
                color: TemaCafeteria.naranja,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Recoges a las ${Formato.fechaHora(_pedido.fechaHoraEntrega)}',
                  style: const TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TemaCafeteria.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(TemaCafeteria.radioPequeno),
                border: Border.all(
                  color: TemaCafeteria.error.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: TemaCafeteria.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tarjetaLineaTiempo() {
    final bool cancelado = _pedido.estado == 'CANCELADO';
    final List<String> pasos = cancelado
        ? const <String>['Pendiente', 'Cancelado']
        : _pasos;
    final int indiceActual = cancelado ? pasos.length - 1 : _indiceEstado;
    return TarjetaCafeteria(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Estado del pedido',
            style: TextStyle(
              color: TemaCafeteria.azulMarino,
              fontSize: TemaCafeteria.textoTituloMediano,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < pasos.length; i++)
            _pasoLineaTiempo(
              etiqueta: pasos[i],
              indice: i,
              indiceActual: indiceActual,
              ultimo: i == pasos.length - 1,
              cancelado: cancelado && i == pasos.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _pasoLineaTiempo({
    required String etiqueta,
    required int indice,
    required int indiceActual,
    required bool ultimo,
    bool cancelado = false,
  }) {
    final bool completado = indice <= indiceActual;
    final bool actual = indice == indiceActual;
    final Color colorPaso = cancelado
        ? TemaCafeteria.error
        : TemaCafeteria.naranja;
    final Color color = completado ? colorPaso : TemaCafeteria.borde;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 34,
          child: Column(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: completado ? colorPaso : TemaCafeteria.blanco,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: color, width: 2),
                ),
                child: Icon(
                  cancelado ? IconosCafeteria.error : _iconoPaso(indice),
                  size: 18,
                  color: completado
                      ? TemaCafeteria.blanco
                      : TemaCafeteria.textoSuave,
                ),
              ),
              if (!ultimo)
                Container(
                  width: 2,
                  height: 28,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: indice < indiceActual
                      ? colorPaso
                      : TemaCafeteria.borde,
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 6, bottom: ultimo ? 0 : 18),
            child: Text(
              etiqueta,
              style: TextStyle(
                color: completado
                    ? TemaCafeteria.azulMarino
                    : TemaCafeteria.textoSuave,
                fontWeight: actual ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  IconData _iconoPaso(int indice) {
    switch (indice) {
      case 0:
        return IconosCafeteria.pedidos;
      case 1:
        return IconosCafeteria.pago;
      case 2:
        return IconosCafeteria.cocina;
      case 3:
        return IconosCafeteria.listo;
      case 4:
        return Icons.handshake_outlined;
      default:
        return IconosCafeteria.reloj;
    }
  }

  Widget _tarjetaResumen() {
    return TarjetaCafeteria(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Resumen',
            style: TextStyle(
              color: TemaCafeteria.azulMarino,
              fontSize: TemaCafeteria.textoTituloMediano,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          ..._pedido.items.map(
            (ItemPedido item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: TemaCafeteria.acento,
                      borderRadius: BorderRadius.circular(
                        TemaCafeteria.radioPequeno,
                      ),
                    ),
                    child: const Icon(
                      IconosCafeteria.producto,
                      color: TemaCafeteria.naranja,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${item.cantidad}x ${item.nombreProducto}',
                      style: const TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    Formato.dinero(item.subtotal),
                    style: const TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 24),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontSize: TemaCafeteria.textoSubtitulo,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                Formato.dinero(_pedido.total),
                style: const TextStyle(
                  color: TemaCafeteria.naranja,
                  fontSize: TemaCafeteria.textoTituloMediano,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _etiquetaEstado(String estado) {
    final bool cancelado = _pedido.estado == 'CANCELADO';
    final Color color = cancelado ? TemaCafeteria.error : TemaCafeteria.naranja;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cancelado
            ? TemaCafeteria.error.withValues(alpha: 0.1)
            : TemaCafeteria.acento,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: color,
          fontSize: TemaCafeteria.textoEtiqueta,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
