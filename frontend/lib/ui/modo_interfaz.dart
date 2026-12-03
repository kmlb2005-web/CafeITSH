import 'navegacion/experiencias_por_rol.dart';

enum DisposicionInterfaz { movil, escritorio }

class ModoInterfaz {
  const ModoInterfaz._();

  static DisposicionInterfaz paraRol(String? rol) {
    final normalizado = ExperienciasPorRol.normalizar(rol);
    if (normalizado == ExperienciasPorRol.cliente) {
      return DisposicionInterfaz.movil;
    }
    return DisposicionInterfaz.escritorio;
  }

  static bool esEscritorio(String? rol) {
    return paraRol(rol) == DisposicionInterfaz.escritorio;
  }

  static bool esCliente(String? rol) {
    return ExperienciasPorRol.normalizar(rol) == ExperienciasPorRol.cliente;
  }
}
