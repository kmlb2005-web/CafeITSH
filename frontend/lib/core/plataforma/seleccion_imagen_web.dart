// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:html';
import 'dart:typed_data';

import '../../modelos/imagen_elegida.dart';

/// Selector de archivo de imagen en la web con `dart:html` (sin
/// dependencias nuevas — spec 013). Si el usuario cancela el selector,
/// el navegador emite el evento `cancel` (o ninguno en navegadores que
/// no lo soportan) y la función devuelve null: no hay selección.
Future<ImagenElegida?> elegirImagenPlataforma() async {
  final entrada = InputElement(type: 'file')
    ..setAttribute('accept', 'image/jpeg,image/png,image/webp,image/gif');

  // Solo `change` se dispara cuando hay archivo; al cancelar se emite
  // `cancel` y, en algunos navegadores, ninguno de los dos. Se completa
  // con el primero que llegue para no quedar en espera para siempre.
  final completado = Completer<void>();
  void alCambiar(Event evento) {
    if (!completado.isCompleted) completado.complete();
  }

  entrada.onChange.listen(alCambiar);
  const EventStreamProvider<Event>('cancel')
      .forElement(entrada)
      .listen(alCambiar);
  entrada.click();
  await completado.future;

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
