import '../widgets/iconos_cafeteria.dart';
import 'destino_navegacion.dart';

class ExperienciasPorRol {
  static const String cliente = 'CLIENTE';
  static const String administrador = 'ADMIN';
  static const String caja = 'CAJA';
  static const String cocina = 'COCINA';

  static String normalizar(String? rol) {
    switch (rol) {
      case administrador:
      case caja:
      case cocina:
        return rol!;
      default:
        return cliente;
    }
  }

  static String titulo(String? rol) {
    switch (normalizar(rol)) {
      case administrador:
        return 'Panel de administración';
      case caja:
        return 'Panel de caja';
      case cocina:
        return 'Tablero de cocina';
      default:
        return 'Cafetería ITSH';
    }
  }

  static List<DestinoNavegacion> destinos(String? rol) {
    switch (normalizar(rol)) {
      case administrador:
        return const <DestinoNavegacion>[
          DestinoNavegacion(
            id: 'inicio',
            etiqueta: 'Inicio',
            icono: IconosCafeteria.inicio,
            iconoActivo: IconosCafeteria.inicioActivo,
          ),
          DestinoNavegacion(
            id: 'administracion',
            etiqueta: 'Administrar',
            icono: IconosCafeteria.administracion,
            iconoActivo: IconosCafeteria.administracion,
          ),
          DestinoNavegacion(
            id: 'menuDia',
            etiqueta: 'Menú del día',
            icono: IconosCafeteria.calendario,
            iconoActivo: IconosCafeteria.calendario,
          ),
          DestinoNavegacion(
            id: 'pedidos',
            etiqueta: 'Pedidos',
            icono: IconosCafeteria.pedidos,
            iconoActivo: IconosCafeteria.pedidosActivo,
          ),
          DestinoNavegacion(
            id: 'perfil',
            etiqueta: 'Perfil',
            icono: IconosCafeteria.perfil,
            iconoActivo: IconosCafeteria.perfilActivo,
          ),
        ];
      case caja:
        return const <DestinoNavegacion>[
          DestinoNavegacion(
            id: 'inicio',
            etiqueta: 'Inicio',
            icono: IconosCafeteria.inicio,
            iconoActivo: IconosCafeteria.inicioActivo,
          ),
          DestinoNavegacion(
            id: 'caja',
            etiqueta: 'Caja',
            icono: IconosCafeteria.caja,
            iconoActivo: IconosCafeteria.caja,
          ),
          DestinoNavegacion(
            id: 'entregas',
            etiqueta: 'Entregas',
            icono: IconosCafeteria.listo,
            iconoActivo: IconosCafeteria.listo,
          ),
          DestinoNavegacion(
            id: 'perfil',
            etiqueta: 'Perfil',
            icono: IconosCafeteria.perfil,
            iconoActivo: IconosCafeteria.perfilActivo,
          ),
        ];
      case cocina:
        return const <DestinoNavegacion>[
          DestinoNavegacion(
            id: 'tablero',
            etiqueta: 'Tablero',
            icono: IconosCafeteria.cocina,
            iconoActivo: IconosCafeteria.cocina,
          ),
          DestinoNavegacion(
            id: 'perfil',
            etiqueta: 'Perfil',
            icono: IconosCafeteria.perfil,
            iconoActivo: IconosCafeteria.perfilActivo,
          ),
        ];
      default:
        return const <DestinoNavegacion>[
          DestinoNavegacion(
            id: 'inicio',
            etiqueta: 'Inicio',
            icono: IconosCafeteria.inicio,
            iconoActivo: IconosCafeteria.inicioActivo,
          ),
          DestinoNavegacion(
            id: 'pedidos',
            etiqueta: 'Pedidos',
            icono: IconosCafeteria.pedidos,
            iconoActivo: IconosCafeteria.pedidosActivo,
          ),
          DestinoNavegacion(
            id: 'avisos',
            etiqueta: 'Avisos',
            icono: IconosCafeteria.avisos,
            iconoActivo: IconosCafeteria.avisosActivo,
          ),
          DestinoNavegacion(
            id: 'perfil',
            etiqueta: 'Perfil',
            icono: IconosCafeteria.perfil,
            iconoActivo: IconosCafeteria.perfilActivo,
          ),
        ];
    }
  }
}
