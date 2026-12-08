import 'package:cafeitsh_app/config/modo_aplicacion.dart';
import 'package:cafeitsh_app/core/acceso/acceso_por_plataforma.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AccesoPorPlataforma', () {
    test('la app del cliente solo admite CLIENTE', () {
      expect(
        AccesoPorPlataforma.puedeEntrar('CLIENTE', ModoAplicacion.cliente),
        isTrue,
      );
      for (final rol in <String>['ADMIN', 'CAJA', 'COCINA']) {
        expect(
          AccesoPorPlataforma.puedeEntrar(rol, ModoAplicacion.cliente),
          isFalse,
          reason: rol,
        );
      }
    });

    test('el panel web admite al personal y no al cliente', () {
      for (final rol in <String>['ADMIN', 'CAJA', 'COCINA']) {
        expect(
          AccesoPorPlataforma.puedeEntrar(rol, ModoAplicacion.panel),
          isTrue,
          reason: rol,
        );
      }
      expect(
        AccesoPorPlataforma.puedeEntrar('CLIENTE', ModoAplicacion.panel),
        isFalse,
      );
    });

    test('un rol nulo o desconocido se trata como CLIENTE', () {
      expect(
        AccesoPorPlataforma.puedeEntrar(null, ModoAplicacion.cliente),
        isTrue,
      );
      expect(
        AccesoPorPlataforma.puedeEntrar('DESCONOCIDO', ModoAplicacion.panel),
        isFalse,
      );
    });

    test('los mensajes de rechazo son distintos por modo', () {
      final cliente = AccesoPorPlataforma.mensajeRechazo(
        ModoAplicacion.cliente,
      );
      final panel = AccesoPorPlataforma.mensajeRechazo(ModoAplicacion.panel);
      expect(cliente, contains('versión web'));
      expect(panel, contains('app móvil'));
      expect(cliente, isNot(equals(panel)));
    });
  });
}
