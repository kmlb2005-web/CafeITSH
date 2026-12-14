import 'package:flutter/material.dart';

import '../tema.dart';

/// Etiqueta de una pestaña tipo pastilla (spec 022): texto con su icono.
class Pastilla {
  final String etiqueta;
  final IconData icono;

  const Pastilla(this.etiqueta, this.icono);
}

/// Pestañas tipo pastilla dentro de la banda azul de los apartados internos
/// (spec 022): reproduce el estilo de «Pedidos archivados» — píldora activa en
/// blanco con texto azul, inactiva con borde blanco al 35 % y subrayado
/// naranja animado debajo — para que ADMIN, CAJA y COCINA compartan el mismo
/// aspecto.
///
/// Se impulsa con un [TabController] para conservar el `TabBarView` y el
/// arranque animado de la pestaña; el comportamiento no cambia, solo la
/// presentación. Las etiquetas deben conservar su texto: las pruebas hacen
/// `tap` sobre ellas.
class PestanasPastilla extends StatelessWidget {
  final TabController control;
  final List<Pastilla> pestanas;

  const PestanasPastilla({
    super.key,
    required this.control,
    required this.pestanas,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: control,
      builder: (BuildContext context, Widget? _) {
        return Wrap(
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            for (int indice = 0; indice < pestanas.length; indice++)
              _pastilla(pestanas[indice], indice),
          ],
        );
      },
    );
  }

  Widget _pastilla(Pastilla pastilla, int indice) {
    final bool activa = control.index == indice;
    final Color color = activa ? TemaCafeteria.azulCaja : TemaCafeteria.blanco;
    final Color borde = activa
        ? TemaCafeteria.blanco
        : TemaCafeteria.blanco.withValues(alpha: 0.35);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Material(
          color: activa ? TemaCafeteria.blanco : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => control.animateTo(indice),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borde),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(pastilla.icono, size: 17, color: color),
                  const SizedBox(width: 6),
                  Text(
                    pastilla.etiqueta,
                    style: TextStyle(
                      color: color,
                      fontSize: TemaCafeteria.textoAyuda,
                      fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 3,
          width: activa ? 56 : 0,
          decoration: BoxDecoration(
            color: TemaCafeteria.naranja,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}
