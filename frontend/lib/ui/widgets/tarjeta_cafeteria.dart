import 'package:flutter/material.dart';

import '../tema.dart';

class TarjetaCafeteria extends StatelessWidget {
  final String? titulo;
  final String? subtitulo;
  final IconData? icono;

  /// Contenido alternativo para el espacio del icono (spec 013): por
  /// ejemplo la miniatura de la imagen de un producto.
  final Widget? contenidoIcono;
  final Widget? child;
  final Widget? trailing;
  final VoidCallback? alTocar;
  final Color? colorIcono;
  final EdgeInsetsGeometry padding;

  const TarjetaCafeteria({
    super.key,
    this.titulo,
    this.subtitulo,
    this.icono,
    this.contenidoIcono,
    this.child,
    this.trailing,
    this.alTocar,
    this.colorIcono,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (icono != null || contenidoIcono != null) ...<Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colorIcono == null
                        ? TemaCafeteria.acento
                        : colorIcono!.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child:
                      contenidoIcono ??
                      Icon(
                        icono,
                        color: colorIcono ?? TemaCafeteria.naranja,
                        size: 26,
                      ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (titulo != null)
                      Text(
                        titulo!,
                        style: const TextStyle(
                          color: TemaCafeteria.azulMarino,
                          fontSize: TemaCafeteria.textoSubtitulo,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    if (subtitulo != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        subtitulo!,
                        style: const TextStyle(
                          color: TemaCafeteria.textoSuave,
                          fontSize: TemaCafeteria.textoAyuda,
                        ),
                      ),
                    ],
                    if (child != null) ...<Widget>[
                      const SizedBox(height: 8),
                      child!,
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 12),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
