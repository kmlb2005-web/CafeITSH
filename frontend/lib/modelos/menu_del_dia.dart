import 'producto.dart';

class MenuDelDia {
  final int id;
  final String fecha;
  final bool publicado;
  final List<Producto> productos;

  const MenuDelDia({
    required this.id,
    required this.fecha,
    required this.publicado,
    required this.productos,
  });

  factory MenuDelDia.desdeJson(Map<String, dynamic> datos) {
    final datosProductos = datos['productos'];
    final productos = <Producto>[];
    if (datosProductos is List<dynamic>) {
      for (final dato in datosProductos) {
        if (dato is Map<String, dynamic>) {
          productos.add(Producto.desdeJson(dato));
        }
      }
    }
    return MenuDelDia(
      id: (datos['id'] as num?)?.toInt() ?? 0,
      fecha: datos['fecha']?.toString() ?? '',
      publicado: datos['publicado'] as bool? ?? false,
      productos: productos,
    );
  }
}
