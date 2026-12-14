class CategoriaAdmin {
  final int id;
  final String nombre;
  final bool activa;

  const CategoriaAdmin({
    required this.id,
    required this.nombre,
    required this.activa,
  });

  factory CategoriaAdmin.desdeJson(Map<String, dynamic> datos) {
    return CategoriaAdmin(
      id: (datos['id'] as num?)?.toInt() ?? 0,
      nombre: datos['nombre']?.toString() ?? '',
      activa: datos['activa'] as bool? ?? true,
    );
  }

  String get estadoVisible => activa ? 'Activa' : 'Inactiva';
}
