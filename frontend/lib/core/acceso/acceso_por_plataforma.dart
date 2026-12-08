import '../../config/modo_aplicacion.dart';
import '../../ui/navegacion/experiencias_por_rol.dart';

/// Regla de acceso por plataforma (spec 018): la app del cliente solo admite
/// CLIENTE y el panel web solo admite ADMIN, CAJA y COCINA.
///
/// Es una medida de producto; la autorización real por rol sigue en el
/// backend y no se sustituye aquí.
class AccesoPorPlataforma {
  const AccesoPorPlataforma._();

  static bool puedeEntrar(String? rol, ModoAplicacion modo) {
    final normalizado = ExperienciasPorRol.normalizar(rol);
    final esCliente = normalizado == ExperienciasPorRol.cliente;
    return modo == ModoAplicacion.cliente ? esCliente : !esCliente;
  }

  static String mensajeRechazo(ModoAplicacion modo) {
    if (modo == ModoAplicacion.cliente) {
      return 'Esta app es para clientes. Si eres caja, cocina o '
          'administrador, usa la versión web del panel.';
    }
    return 'La versión web es para el personal de la cafetería. '
        'Si eres cliente, usa la app móvil.';
  }
}
