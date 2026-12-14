class Producto {
  final int id;
  final String nombre;
  final String descripcion;
  final double precio;
  final bool disponible;
  final String categoria;
  final bool activo;
  final bool especial;

  /// Nombre del archivo de imagen subido (spec 013); null si no tiene.
  final String? imagen;

  const Producto({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    required this.disponible,
    required this.categoria,
    this.activo = true,
    this.especial = false,
    this.imagen,
  });

  factory Producto.desdeJson(Map<String, dynamic> datos) {
    final datosCategoria = datos['categoria'];
    final nombreCategoria = datosCategoria is Map<String, dynamic>
        ? datosCategoria['nombre']?.toString() ?? ''
        : '';
    return Producto(
      id: (datos['id'] as num?)?.toInt() ?? 0,
      nombre: datos['nombre']?.toString() ?? '',
      descripcion: datos['descripcion']?.toString() ?? '',
      precio: double.tryParse(datos['precio']?.toString() ?? '0') ?? 0,
      disponible: datos['disponible'] as bool? ?? true,
      categoria: nombreCategoria,
      activo: datos['activo'] as bool? ?? true,
      especial: datos['especial'] as bool? ?? false,
      imagen: datos['imagen']?.toString(),
    );
  }

  bool get sePuedeVender => activo && disponible;
}
