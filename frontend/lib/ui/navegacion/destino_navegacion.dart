import 'package:flutter/material.dart';

class DestinoNavegacion {
  final String id;
  final String etiqueta;
  final IconData icono;
  final IconData iconoActivo;

  const DestinoNavegacion({
    required this.id,
    required this.etiqueta,
    required this.icono,
    required this.iconoActivo,
  });
}
