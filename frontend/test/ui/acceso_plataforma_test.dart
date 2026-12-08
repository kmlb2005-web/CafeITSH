import 'package:cafeitsh_app/config/modo_aplicacion.dart';
import 'package:cafeitsh_app/core/almacenamiento/sesion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_autenticacion.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_bienvenida.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Map<String, dynamic>> _iniciarSesionConRol(
  String rol,
  String correo,
  String contrasena,
) async {
  return <String, dynamic>{
    'token': 'token-de-prueba',
    'tipo': 'Bearer',
    'usuario': <String, dynamic>{
      'id': 1,
      'nombre': 'Usuario de prueba',
      'correo': correo,
      'rol': rol,
      'activo': true,
    },
  };
}

Future<Map<String, dynamic>> _registrar(
  String nombre,
  String correo,
  String contrasena,
) async {
  return <String, dynamic>{
    'id': 2,
    'nombre': nombre,
    'correo': correo,
    'rol': 'CLIENTE',
    'activo': true,
  };
}

Future<Map<String, dynamic>> _perfil() async {
  return <String, dynamic>{
    'id': 1,
    'nombre': 'Usuario de prueba',
    'correo': 'usuario@itsh.edu.mx',
    'rol': 'CLIENTE',
    'activo': true,
  };
}

RepositorioAutenticacion _autenticacion(
  String rol, {
  Future<Map<String, dynamic>> Function(String, String)? login,
}) {
  return RepositorioAutenticacion.prueba(
    login:
        login ??
        (String correo, String contrasena) =>
            _iniciarSesionConRol(rol, correo, contrasena),
    registro: _registrar,
    perfil: _perfil,
  );
}

Future<bool> _iniciarSesionEnPantalla(
  WidgetTester tester, {
  required ModoAplicacion modo,
  required String rol,
}) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  var autenticado = false;
  await tester.pumpWidget(
    MaterialApp(
      home: PantallaBienvenida(
        repositorio: _autenticacion(rol),
        alAutenticar: () => autenticado = true,
        modo: modo,
      ),
    ),
  );
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'usuario@itsh.edu.mx',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'contraseña123');
  await tester.tap(find.widgetWithText(ElevatedButton, 'Entrar'));
  await tester.pumpAndSettle();
  return autenticado;
}

void main() {
  setUp(() => Sesion.cerrar());
  tearDown(() => Sesion.cerrar());

  testWidgets('la app del cliente rechaza a un rol interno', (
    WidgetTester tester,
  ) async {
    final autenticado = await _iniciarSesionEnPantalla(
      tester,
      modo: ModoAplicacion.cliente,
      rol: 'ADMIN',
    );

    expect(autenticado, isFalse);
    expect(Sesion.autenticado, isFalse);
    expect(find.textContaining('versión web'), findsOneWidget);
  });

  testWidgets('el panel web rechaza al cliente', (WidgetTester tester) async {
    final autenticado = await _iniciarSesionEnPantalla(
      tester,
      modo: ModoAplicacion.panel,
      rol: 'CLIENTE',
    );

    expect(autenticado, isFalse);
    expect(Sesion.autenticado, isFalse);
    expect(find.textContaining('app móvil'), findsOneWidget);
  });

  testWidgets('el panel web admite al personal', (WidgetTester tester) async {
    final autenticado = await _iniciarSesionEnPantalla(
      tester,
      modo: ModoAplicacion.panel,
      rol: 'CAJA',
    );

    expect(autenticado, isTrue);
    expect(Sesion.autenticado, isTrue);
  });

  testWidgets('el registro de cuentas solo se muestra en la app del cliente', (
    WidgetTester tester,
  ) async {
    Future<void> mostrar(ModoAplicacion modo) {
      return tester.pumpWidget(
        MaterialApp(
          home: PantallaBienvenida(
            repositorio: _autenticacion('CLIENTE'),
            alAutenticar: () {},
            modo: modo,
          ),
        ),
      );
    }

    await mostrar(ModoAplicacion.panel);
    expect(find.text('Crear cuenta'), findsNothing);
    expect(find.text('¿Eres alumno o docente? Crea tu cuenta'), findsNothing);

    await mostrar(ModoAplicacion.cliente);
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.text('¿Eres alumno o docente? Crea tu cuenta'), findsOneWidget);
  });
}
