class Usuario {
  final int id;
  final String nombre;
  final String correo;
  final String rol;
  final bool activo;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.activo,
  });

  factory Usuario.desdeJson(Map<String, dynamic> datos) {
    return Usuario(
      id: (datos['id'] as num?)?.toInt() ?? 0,
      nombre: datos['nombre']?.toString() ?? '',
      correo: datos['correo']?.toString() ?? '',
      rol: datos['rol']?.toString() ?? 'CLIENTE',
      activo: datos['activo'] as bool? ?? true,
    );
  }

  String get rolVisible {
    switch (rol) {
      case 'ADMIN':
        return 'Administrador';
      case 'CAJA':
        return 'Cajero';
      case 'COCINA':
        return 'Cocinero';
      default:
        return 'Cliente';
    }
  }
}
