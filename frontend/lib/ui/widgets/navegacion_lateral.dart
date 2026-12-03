import 'package:flutter/material.dart';

import '../tema.dart';
import '../navegacion/destino_navegacion.dart';

class NavegacionLateral extends StatelessWidget {
  final int indice;
  final List<DestinoNavegacion> destinos;
  final ValueChanged<int> alCambiar;

  const NavegacionLateral({
    super.key,
    required this.indice,
    required this.destinos,
    required this.alCambiar,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      selectedIndex: indice,
      onDestinationSelected: alCambiar,
      backgroundColor: TemaCafeteria.blanco,
      indicatorColor: TemaCafeteria.acento,
      leading: Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 12),
        child: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: TemaCafeteria.azulMarino,
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
          child: const Icon(Icons.coffee_rounded, color: TemaCafeteria.blanco),
        ),
      ),
      destinations: destinos
          .map(
            (DestinoNavegacion destino) => NavigationRailDestination(
              icon: Icon(destino.icono),
              selectedIcon: Icon(destino.iconoActivo),
              label: Text(destino.etiqueta),
            ),
          )
          .toList(),
    );
  }
}
