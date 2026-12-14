import 'package:flutter/material.dart';

import '../tema.dart';
import 'iconos_cafeteria.dart';

class ControlCantidad extends StatelessWidget {
  final int cantidad;
  final ValueChanged<int> alCambiar;

  /// Versión densa para listas operativas (por ejemplo, el mostrador de Caja
  /// en la spec 015): botones e indicador más pequeños sin cambiar el
  /// comportamiento del control.
  final bool compacto;

  /// Límite inferior opcional. Al definirlo, el botón de quitar se
  /// deshabilita en ese valor (por defecto se deshabilita en 0, que es el
  /// comportamiento del carrito, donde bajar de 1 elimina el ítem).
  final int? min;

  /// Límite superior opcional: al definirlo, el botón de agregar se
  /// deshabilita al alcanzarlo en lugar de pulsarse sin efecto.
  final int? max;

  const ControlCantidad({
    super.key,
    required this.cantidad,
    required this.alCambiar,
    this.compacto = false,
    this.min,
    this.max,
  });

  @override
  Widget build(BuildContext context) {
    final double lado = compacto ? 30 : 36;
    final double tamanoIcono = compacto ? 16 : 20;
    final int limiteInferior = min ?? 0;
    final int? tope = max;

    Widget boton({
      required IconData icono,
      required int delta,
      required bool principal,
      required String descripcion,
    }) {
      final bool sinRango = principal
          ? (tope != null && cantidad >= tope)
          : cantidad <= limiteInferior;
      return IconButton(
        onPressed: sinRango ? null : () => alCambiar(delta),
        tooltip: descripcion,
        icon: Icon(icono, size: tamanoIcono),
        constraints: BoxConstraints.tightFor(width: lado, height: lado),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: principal
              ? TemaCafeteria.naranja
              : Colors.transparent,
          foregroundColor: principal
              ? TemaCafeteria.blanco
              : TemaCafeteria.azulMarino,
          disabledBackgroundColor: principal
              ? TemaCafeteria.borde
              : Colors.transparent,
          disabledForegroundColor: TemaCafeteria.textoSuave,
          minimumSize: Size.square(lado),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: TemaCafeteria.borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          boton(
            icono: IconosCafeteria.quitar,
            delta: -1,
            principal: false,
            descripcion: 'Quitar uno',
          ),
          SizedBox(
            width: compacto ? 26 : 32,
            child: Text(
              '$cantidad',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: TemaCafeteria.azulMarino,
                fontWeight: FontWeight.w800,
                fontSize: compacto
                    ? TemaCafeteria.textoCuerpo
                    : TemaCafeteria.textoSubtitulo,
              ),
            ),
          ),
          boton(
            icono: IconosCafeteria.agregar,
            delta: 1,
            principal: true,
            descripcion: 'Agregar uno',
          ),
        ],
      ),
    );
  }
}
