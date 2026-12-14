class ProductoAdmin {
  final int id;
  final String nombre;
  final String descripcion;
  final double precio;
  final bool disponible;
  final bool activo;
  final bool especial;
  final int categoriaId;
  final String categoriaNombre;

  /// Nombre del archivo de imagen subido (spec 013); null si no tiene.
  final String? imagen;

  const ProductoAdmin({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    required this.disponible,
    required this.categoriaId,
    required this.categoriaNombre,
    this.activo = true,
    this.especial = false,
    this.imagen,
  });

  factory ProductoAdmin.desdeJson(Map<String, dynamic> datos) {
    final datosCategoria = datos['categoria'];
    final categoria = datosCategoria is Map<String, dynamic>
        ? datosCategoria
        : const <String, dynamic>{};
    return ProductoAdmin(
      id: (datos['id'] as num?)?.toInt() ?? 0,
      nombre: datos['nombre']?.toString() ?? '',
      descripcion: datos['descripcion']?.toString() ?? '',
      precio: double.tryParse(datos['precio']?.toString() ?? '0') ?? 0,
      disponible: datos['disponible'] as bool? ?? true,
      activo: datos['activo'] as bool? ?? true,
      especial: datos['especial'] as bool? ?? false,
      categoriaId: (categoria['id'] as num?)?.toInt() ?? 0,
      categoriaNombre: categoria['nombre']?.toString() ?? '',
      imagen: datos['imagen']?.toString(),
    );
  }

  String get estadoVisible {
    final partes = <String>[
      activo ? 'Activo' : 'Inactivo',
      disponible ? 'Disponible' : 'No disponible',
    ];
    if (especial) partes.add('Especial');
    return partes.join(' · ');
  }
}
