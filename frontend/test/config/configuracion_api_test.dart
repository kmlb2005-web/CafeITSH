import 'package:cafeitsh_app/config/configuracion_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConfiguracionApi.urlBasePara', () {
    test('el define explícito gana en cualquier plataforma', () {
      expect(
        ConfiguracionApi.urlBasePara(
          esWeb: true,
          plataforma: TargetPlatform.android,
          urlDefinida: 'https://api.cafeitsh.mx',
        ),
        'https://api.cafeitsh.mx',
      );
    });

    test('web usa localhost', () {
      expect(
        ConfiguracionApi.urlBasePara(
          esWeb: true,
          plataforma: TargetPlatform.android,
        ),
        'http://localhost:8081',
      );
    });

    test('emulador Android usa 10.0.2.2', () {
      expect(
        ConfiguracionApi.urlBasePara(
          esWeb: false,
          plataforma: TargetPlatform.android,
        ),
        'http://10.0.2.2:8081',
      );
    });

    test('escritorio usa localhost', () {
      expect(
        ConfiguracionApi.urlBasePara(
          esWeb: false,
          plataforma: TargetPlatform.windows,
        ),
        'http://localhost:8081',
      );
    });

    test('uri compone la ruta sobre la URL base', () {
      expect(ConfiguracionApi.uri('/api/auth/login').path, '/api/auth/login');
      expect(ConfiguracionApi.uri('/api/auth/login').hasAuthority, isTrue);
    });
  });
}
