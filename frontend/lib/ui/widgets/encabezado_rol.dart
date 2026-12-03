import 'package:flutter/material.dart';

import '../tema.dart';
import 'iconos_cafeteria.dart';

class EncabezadoRol extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final VoidCallback? alCerrarSesion;

  const EncabezadoRol({
    super.key,
    required this.titulo,
    required this.icono,
    this.alCerrarSesion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: TemaCafeteria.azulMarino,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: <Widget>[
            Icon(icono, color: TemaCafeteria.blanco, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'Cafetería ITSH',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TemaCafeteria.acento,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TemaCafeteria.blanco,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (alCerrarSesion != null)
              IconButton(
                onPressed: alCerrarSesion,
                icon: const Icon(IconosCafeteria.cerrarSesion),
                color: TemaCafeteria.blanco,
                tooltip: 'Cerrar sesión',
              ),
          ],
        ),
      ),
    );
  }
}
