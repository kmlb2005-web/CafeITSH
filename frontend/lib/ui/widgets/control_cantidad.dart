import 'package:flutter/material.dart';

import '../tema.dart';
import 'iconos_cafeteria.dart';

class ControlCantidad extends StatelessWidget {
  final int cantidad;
  final ValueChanged<int> alCambiar;

  const ControlCantidad({
    super.key,
    required this.cantidad,
    required this.alCambiar,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton.outlined(
          onPressed: () => alCambiar(-1),
          icon: const Icon(IconosCafeteria.quitar),
          style: IconButton.styleFrom(
            foregroundColor: TemaCafeteria.azulMarino,
            side: const BorderSide(color: TemaCafeteria.azulMarino),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$cantidad',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TemaCafeteria.azulMarino,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
        IconButton.outlined(
          onPressed: () => alCambiar(1),
          icon: const Icon(IconosCafeteria.agregar),
          style: IconButton.styleFrom(
            foregroundColor: TemaCafeteria.naranja,
            side: const BorderSide(color: TemaCafeteria.naranja),
          ),
        ),
      ],
    );
  }
}
