import 'dart:typed_data';

/// Imagen elegida por el ADMIN desde su equipo antes de subirla
/// (spec 013): bytes, nombre original y tipo MIME reportado.
class ImagenElegida {
  final Uint8List bytes;
  final String nombre;
  final String tipo;

  const ImagenElegida({
    required this.bytes,
    required this.nombre,
    required this.tipo,
  });

  /// Tipo MIME efectivo: si el navegador no informa el tipo, se deriva
  /// del nombre del archivo. El backend admite JPG, PNG, WebP y GIF.
  String get tipoEfectivo {
    if (tipo.isNotEmpty) return tipo;
    final punto = nombre.lastIndexOf('.');
    final extension = punto >= 0
        ? nombre.substring(punto + 1).toLowerCase()
        : '';
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'application/octet-stream';
    }
  }
}
