import 'dart:html';
import 'dart:typed_data';

import '../../modelos/imagen_elegida.dart';

/// Selector de archivo de imagen en la web con `dart:html` (sin
/// dependencias nuevas — spec 013). Si el usuario cancela, el navegador
/// no dispara el evento y la función queda en espera: simplemente no
/// se selecciona nada.
Future<ImagenElegida?> elegirImagenPlataforma() async {
  final entrada = InputElement(type: 'file')
    ..setAttribute('accept', 'image/jpeg,image/png,image/webp,image/gif');
  final cambios = entrada.onChange.first;
  entrada.click();
  await cambios;

  final archivos = entrada.files;
  if (archivos == null || archivos.isEmpty) return null;
  final archivo = archivos.first;

  final lector = FileReader();
  lector.readAsArrayBuffer(archivo);
  await lector.onLoad.first;
  final contenido = lector.result;
  if (contenido is! Uint8List) return null;

  return ImagenElegida(
    bytes: contenido,
    nombre: archivo.name,
    tipo: archivo.type,
  );
}
