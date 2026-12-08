import '../../modelos/imagen_elegida.dart';

/// En móvil/iOS no existe selector de archivos en Flutter sin una
/// dependencia nueva (`file_picker`, pendiente de autorización — spec
/// 013). Se devuelve null para que la interfaz indique que la carga de
/// imágenes está disponible en la versión web.
Future<ImagenElegida?> elegirImagenPlataforma() async => null;
