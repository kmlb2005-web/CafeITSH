import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/core/almacenamiento/sesion.dart';
import 'package:cafeitsh_app/estado/avisos.dart';
import 'package:cafeitsh_app/estado/carrito.dart';
import 'package:cafeitsh_app/modelos/categoria.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/repositorios/repositorio_autenticacion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_avisos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_bienvenida.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_carrito.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_inicio.dart';
import 'package:cafeitsh_app/ui/widgets/barra_inferior.dart';

Future<Map<String, dynamic>> _iniciarSesion(
  String correo,
  String contrasena,
) async {
  return <String, dynamic>{
    'token': 'token-de-prueba',
    'tipo': 'Bearer',
    'usuario': <String, dynamic>{
      'id': 1,
      'nombre': 'Vianey Cazares',
      'correo': correo,
      'rol': 'CLIENTE',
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
    'nombre': 'Vianey Cazares',
    'correo': 'vianey@itsh.edu.mx',
    'rol': 'CLIENTE',
    'activo': true,
  };
}

RepositorioAutenticacion _autenticacion() {
  return RepositorioAutenticacion.prueba(
    login: _iniciarSesion,
    registro: _registrar,
    perfil: _perfil,
  );
}

void main() {
  setUp(() => Sesion.cerrar());
  tearDown(() => Sesion.cerrar());

  testWidgets('Bienvenida permite iniciar sesión con JWT propio', (
    WidgetTester tester,
  ) async {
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
          repositorio: _autenticacion(),
          alAutenticar: () => autenticado = true,
        ),
      ),
    );

    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'vianey@itsh.edu.mx',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'contraseña123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Entrar'));
    await tester.pumpAndSettle();

    expect(autenticado, isTrue);
    expect(Sesion.token, 'token-de-prueba');
  });

  testWidgets('Inicio muestra menú sin búsqueda', (WidgetTester tester) async {
    final repositorio = RepositorioMenu.prueba(
      categorias: () async => <Categoria>[
        const Categoria(id: 1, nombre: 'Bebidas'),
      ],
      productos: (int? categoriaId) async => <Producto>[
        const Producto(
          id: 1,
          nombre: 'Latte',
          descripcion: 'Espresso con leche',
          precio: 45,
          disponible: true,
          categoria: 'Bebidas',
        ),
      ],
    );
    final carrito = Carrito();

    await tester.pumpWidget(
      MaterialApp(
        home: PantallaInicio(
          repositorio: repositorio,
          carrito: carrito,
          alAbrirProducto: (_) {},
          alVerCarrito: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Latte'), findsWidgets);
    expect(find.text('Todo'), findsOneWidget);
    expect(find.text('Bebidas'), findsWidgets);
    expect(find.text('Búsqueda por texto no disponible'), findsNothing);
  });

  testWidgets('Carrito muestra subtotal y total sin IVA', (
    WidgetTester tester,
  ) async {
    final carrito = Carrito();
    carrito.agregar(
      const Producto(
        id: 1,
        nombre: 'Latte',
        descripcion: '',
        precio: 45,
        disponible: true,
        categoria: 'Bebidas',
      ),
      2,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PantallaCarrito(carrito: carrito, alContinuar: () {}),
      ),
    );

    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('IVA (16%)'), findsNothing);
    expect(find.text('Promociones'), findsNothing);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('\$90.00'), findsWidgets);
  });

  testWidgets('Avisos sin contenido registrado', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PantallaAvisos(avisos: Avisos())),
    );
    expect(find.text('Sin avisos registrados'), findsOneWidget);
    expect(find.text('Promociones'), findsNothing);
  });

  testWidgets('Barra inferior cambia de destino', (WidgetTester tester) async {
    var seleccion = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BarraInferior(
            indice: 0,
            alCambiar: (valor) => seleccion = valor,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pedidos'));
    expect(seleccion, 1);
  });
}
