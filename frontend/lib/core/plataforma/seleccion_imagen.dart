import '../../modelos/imagen_elegida.dart';
import 'seleccion_imagen_stub.dart'
    if (dart.library.io) 'seleccion_imagen_io.dart'
    if (dart.library.html) 'seleccion_imagen_web.dart';

/// Selecciona un archivo de imagen del equipo (spec 013). En web usa el
/// input del navegador (`dart:html`, sin dependencias nuevas). En
/// móvil/iOS no hay selector sin `file_picker` (pendiente de
/// autorización) y devuelve null para que la interfaz lo informe.
Future<ImagenElegida?> elegirImagen() => elegirImagenPlataforma();
