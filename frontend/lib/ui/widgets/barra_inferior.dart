import 'package:flutter/material.dart';

import '../navegacion/experiencias_por_rol.dart';
import '../navegacion/destino_navegacion.dart';

class BarraInferior extends StatelessWidget {
  final int indice;
  final ValueChanged<int> alCambiar;
  final List<DestinoNavegacion> destinos;

  BarraInferior({
    super.key,
    required this.indice,
    required this.alCambiar,
    List<DestinoNavegacion>? destinos,
  }) : destinos =
           destinos ?? ExperienciasPorRol.destinos(ExperienciasPorRol.cliente);

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: indice,
      onDestinationSelected: alCambiar,
      destinations: destinos
          .map(
            (DestinoNavegacion destino) => NavigationDestination(
              icon: Icon(destino.icono),
              selectedIcon: Icon(destino.iconoActivo),
              label: destino.etiqueta,
            ),
          )
          .toList(),
    );
  }
}
