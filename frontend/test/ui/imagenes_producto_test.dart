import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/estado/carrito.dart';
import 'package:cafeitsh_app/modelos/categoria_admin.dart';
import 'package:cafeitsh_app/modelos/imagen_elegida.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_detalle_producto.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/formularios_operativos.dart';
import 'package:cafeitsh_app/ui/widgets/iconos_cafeteria.dart';
import 'package:cafeitsh_app/ui/widgets/tarjeta_producto.dart';

/// PNG válido de 1×1 para las vistas previas de las pruebas.
final Uint8List _pngValido = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

Producto _producto({String? imagen}) => Producto(
  id: 7,
  nombre: 'Latte',
  descripcion: 'Espresso con leche',
  precio: 45,
  disponible: true,
  categoria: 'Bebidas',
  imagen: imagen,
);

Widget _envoltura(Widget hijo) => MaterialApp(
  theme: TemaCafeteria.tema(),
  home: Scaffold(body: hijo),
);

/// Monta el formulario de producto con el selector y el guardado
/// inyectados para las pruebas (spec 013).
Future<void> _montarFormulario(
  WidgetTester tester, {
  required Future<ImagenElegida?> Function() elegir,
  required Future<void> Function(
    Map<String, dynamic> datos,
    ImagenElegida? imagen,
  )
  alGuardar,
}) async {
  // Viewport alto para que el formulario completo sea visible.
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    _envoltura(
      SingleChildScrollView(
        child: FormularioProducto(
          categorias: const <CategoriaAdmin>[
            CategoriaAdmin(id: 1, nombre: 'Bebidas', activa: true),
          ],
          alElegirImagen: elegir,
          alGuardar: alGuardar,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _llenarProducto(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'Latte nuevo');
  await tester.enterText(find.byType(TextField).at(2), '45.00');
  await tester.tap(find.byType(DropdownButtonFormField<int>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Bebidas'));
  await tester.pumpAndSettle();
}

void main() {
  group('visualización de imágenes con respaldo (HU-04)', () {
    testWidgets('la tarjeta muestra el ícono actual cuando no hay imagen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(
          TarjetaProducto(
            producto: _producto(),
            alAgregar: () {},
            alAbrir: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(IconosCafeteria.producto), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la tarjeta muestra la imagen del producto cuando existe', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(
          TarjetaProducto(
            producto: _producto(imagen: 'latte.png'),
            alAgregar: () {},
            alAbrir: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el detalle muestra el respaldo actual sin imagen', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: TemaCafeteria.tema(),
          home: PantallaDetalleProducto(
            producto: _producto(),
            carrito: Carrito(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(IconosCafeteria.producto), findsWidgets);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el detalle muestra la imagen del producto cuando existe', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: TemaCafeteria.tema(),
          home: PantallaDetalleProducto(
            producto: _producto(imagen: 'latte.png'),
            carrito: Carrito(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('carga y vista previa de imagen (HU-06)', () {
    testWidgets('elegir imagen genera vista previa y se envía al guardar', (
      WidgetTester tester,
    ) async {
      Map<String, dynamic>? datosRecibidos;
      ImagenElegida? imagenRecibida;

      await _montarFormulario(
        tester,
        elegir: () async => ImagenElegida(
          bytes: _pngValido,
          nombre: 'latte.png',
          tipo: 'image/png',
        ),
        alGuardar: (Map<String, dynamic> datos, ImagenElegida? imagen) async {
          datosRecibidos = datos;
          imagenRecibida = imagen;
        },
      );

      await tester.tap(find.byKey(const Key('elegir-imagen-producto')));
      await tester.pumpAndSettle();

      expect(find.text('Vista previa: latte.png'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      await _llenarProducto(tester);
      await tester.tap(find.text('Crear producto'));
      await tester.pumpAndSettle();

      expect(datosRecibidos, isNotNull);
      expect(datosRecibidos!['nombre'], 'Latte nuevo');
      expect(imagenRecibida, isNotNull);
      expect(imagenRecibida!.nombre, 'latte.png');
      expect(imagenRecibida!.tipoEfectivo, 'image/png');
      expect(tester.takeException(), isNull);
    });

    testWidgets('permite quitar la imagen elegida antes de guardar', (
      WidgetTester tester,
    ) async {
      await _montarFormulario(
        tester,
        elegir: () async => ImagenElegida(
          bytes: _pngValido,
          nombre: 'latte.png',
          tipo: 'image/png',
        ),
        alGuardar: (Map<String, dynamic> datos, ImagenElegida? imagen) async {},
      );

      await tester.tap(find.byKey(const Key('elegir-imagen-producto')));
      await tester.pumpAndSettle();
      expect(find.text('Vista previa: latte.png'), findsOneWidget);

      await tester.tap(find.text('Quitar'));
      await tester.pumpAndSettle();

      expect(find.text('Vista previa: latte.png'), findsNothing);
      expect(
        find.text('Sin imagen. JPG, PNG, WebP o GIF hasta 2 MB.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('rechaza una imagen mayor a 2 MB sin guardarla', (
      WidgetTester tester,
    ) async {
      await _montarFormulario(
        tester,
        elegir: () async => ImagenElegida(
          bytes: Uint8List(2 * 1024 * 1024 + 1),
          nombre: 'grande.png',
          tipo: 'image/png',
        ),
        alGuardar: (Map<String, dynamic> datos, ImagenElegida? imagen) async {},
      );

      await tester.tap(find.byKey(const Key('elegir-imagen-producto')));
      await tester.pumpAndSettle();

      expect(find.text('La imagen no puede superar 2 MB.'), findsOneWidget);
      expect(find.textContaining('Vista previa'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rechaza un tipo de archivo no permitido', (
      WidgetTester tester,
    ) async {
      await _montarFormulario(
        tester,
        elegir: () async => ImagenElegida(
          bytes: utf8.encode('no es una imagen'),
          nombre: 'nota.txt',
          tipo: 'text/plain',
        ),
        alGuardar: (Map<String, dynamic> datos, ImagenElegida? imagen) async {},
      );

      await tester.tap(find.byKey(const Key('elegir-imagen-producto')));
      await tester.pumpAndSettle();

      expect(
        find.text('Tipo de archivo no permitido. Usa JPG, PNG, WebP o GIF.'),
        findsOneWidget,
      );
      expect(find.textContaining('Vista previa'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin selector de plataforma se informa al usuario', (
      WidgetTester tester,
    ) async {
      await _montarFormulario(
        tester,
        elegir: () async => null,
        alGuardar: (Map<String, dynamic> datos, ImagenElegida? imagen) async {},
      );

      await tester.tap(find.byKey(const Key('elegir-imagen-producto')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'La selección de imágenes está disponible en la versión web.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
