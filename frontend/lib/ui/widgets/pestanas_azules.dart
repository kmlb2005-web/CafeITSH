import 'package:flutter/material.dart';

import '../tema.dart';

/// Banda azul para las pestañas de los módulos internos (spec 017, 5.5):
/// reproduce la franja del encabezado de Caja para que las pestañas de todos
/// los roles compartan el mismo fondo azul, con etiquetas blancas e indicador
/// naranja.
class PestanasAzules extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const PestanasAzules({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(8, 4, 8, 0),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: const BoxDecoration(
        color: TemaCafeteria.azulCaja,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(TemaCafeteria.radioTarjeta),
        ),
      ),
      child: child,
    );
  }
}
