import 'package:flutter/material.dart';

import '../tema.dart';
import 'iconos_cafeteria.dart';

/// Indicador de pasos del flujo de compra del cliente
/// (Carrito → Pago → Confirmación), compartido por el carrito y la pantalla
/// de pago para mantener un solo diseño (spec 014, D7).
class PasosCompra extends StatelessWidget {
  final int activo;

  const PasosCompra({super.key, required this.activo});

  @override
  Widget build(BuildContext context) {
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
            fontSize: TemaCafeteria.textoEtiqueta,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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
