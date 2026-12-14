class Categoria {
  final int id;
  final String nombre;

  const Categoria({required this.id, required this.nombre});

  factory Categoria.desdeJson(Map<String, dynamic> datos) {
    return Categoria(
      id: (datos['id'] as num?)?.toInt() ?? 0,
      nombre: datos['nombre']?.toString() ?? '',
    );
  }
}
