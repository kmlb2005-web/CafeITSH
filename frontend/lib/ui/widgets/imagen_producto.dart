import 'package:flutter/material.dart';

import '../../config/configuracion_api.dart';
import '../tema.dart';
import 'iconos_cafeteria.dart';

/// Imagen de un producto servida por el backend (spec 013). Cuando el
/// producto no tiene imagen, o la carga falla, se muestra el ícono
/// actual como respaldo: nunca queda un espacio vacío ni un error.
class ImagenProducto extends StatelessWidget {
  final int productoId;
  final String? imagen;

  const ImagenProducto({
    super.key,
    required this.productoId,
    required this.imagen,
  });

  bool get _tieneImagen => imagen != null && imagen!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (!_tieneImagen) return _respaldo();
    return Image.network(
      ConfiguracionApi.uri('/api/imagenes/productos/$productoId').toString(),
      fit: BoxFit.cover,
      // Mientras carga se muestra el mismo respaldo: sin parpadeos.
      loadingBuilder: (BuildContext context, Widget child, carga) =>
          carga == null ? child : _respaldo(),
      errorBuilder: (BuildContext context, Object error, StackTrace? pista) =>
          _respaldo(),
    );
  }

  Widget _respaldo() {
    return Container(
      color: TemaCafeteria.acento,
      alignment: Alignment.center,
      child: const Icon(
        IconosCafeteria.producto,
        color: TemaCafeteria.naranja,
        size: 34,
      ),
    );
  }
}
