import 'package:flutter/material.dart';

import '../tema.dart';
import 'iconos_cafeteria.dart';

class FilaDeshabilitada extends StatelessWidget {
  final IconData icono;
  final String texto;
  final String detalle;

  const FilaDeshabilitada({
    super.key,
    required this.icono,
    required this.texto,
    this.detalle = 'Acción no disponible para tu rol',
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.62,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icono, color: TemaCafeteria.azulMarino),
          title: Text(texto),
          subtitle: Text(detalle),
          trailing: const Icon(
            IconosCafeteria.bloqueado,
            size: 18,
            color: TemaCafeteria.textoSuave,
          ),
          enabled: false,
        ),
      ),
    );
  }
}
