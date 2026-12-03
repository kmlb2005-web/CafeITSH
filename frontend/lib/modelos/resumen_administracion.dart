class ResumenAdministracion {
  final int usuarios;
  final int productos;
  final int menuDelDia;
  final int pedidosArchivados;

  const ResumenAdministracion({
    required this.usuarios,
    required this.productos,
    required this.menuDelDia,
    required this.pedidosArchivados,
  });

  factory ResumenAdministracion.desdeJson(Map<String, dynamic> datos) {
    return ResumenAdministracion(
      usuarios: (datos['usuarios'] as num?)?.toInt() ?? 0,
      productos: (datos['productos'] as num?)?.toInt() ?? 0,
      menuDelDia: (datos['menuDelDia'] as num?)?.toInt() ?? 0,
      pedidosArchivados: (datos['pedidosArchivados'] as num?)?.toInt() ?? 0,
    );
  }
}
