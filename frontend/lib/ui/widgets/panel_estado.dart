import 'package:flutter/material.dart';

import '../tema.dart';
import 'iconos_cafeteria.dart';

class PanelEstado extends StatelessWidget {
  final bool cargando;
  final String? error;
  final String mensajeVacio;
  final Widget child;
  final VoidCallback? alReintentar;

  const PanelEstado({
    super.key,
    required this.cargando,
    required this.error,
    required this.mensajeVacio,
    required this.child,
    this.alReintentar,
  });

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const Center(
        child: CircularProgressIndicator(color: TemaCafeteria.naranja),
      );
    }
    if (error != null) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  IconosCafeteria.error,
                  size: 48,
                  color: TemaCafeteria.error,
                ),
                const SizedBox(height: 12),
                Text(
                  error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TemaCafeteria.azulMarino),
                ),
                const SizedBox(height: 12),
                if (alReintentar != null)
                  FilledButton(
                    onPressed: alReintentar,
                    child: const Text('Reintentar'),
                  )
                else
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: const Text('Entendido'),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    if (mensajeVacio.isNotEmpty) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              mensajeVacio,
              textAlign: TextAlign.center,
              style: const TextStyle(color: TemaCafeteria.textoSuave),
            ),
          ),
        ),
      );
    }
    return child;
  }
}
