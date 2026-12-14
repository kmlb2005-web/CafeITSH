import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/estado/avisos.dart';
import 'package:cafeitsh_app/modelos/categoria.dart';
import 'package:cafeitsh_app/modelos/corte_caja.dart';
import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_avisos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_caja.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/encabezado_pantalla.dart';
import 'package:cafeitsh_app/ui/widgets/pestanas_pastilla.dart';

Widget _contenedor(Widget hijo) =>
    MaterialApp(theme: TemaCafeteria.tema(), home: hijo);

RepositorioPedidos _pedidos() => RepositorioPedidos.prueba(
  crear: (Map<String, dynamic> _) async => throw UnimplementedError(),
  listar: () async => const <Pedido>[],
  obtener: (int id) async => throw UnimplementedError(),
  cancelar: (int id, Map<String, dynamic> datos) async {},
);

RepositorioCaja _caja() => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-12-07',
    zonaHoraria: 'America/Mexico_City',
    totalCobrado: 0,
    cantidadPagos: 0,
    desglosePorMetodo: <DesglosePago>[],
    cancelados: CanceladosCorte(cantidad: 0, montoPagadoCancelado: 0),
  ),
  pagar: (int id, Map<String, dynamic> datos) async =>
      throw UnimplementedError(),
  cancelar: (int id, Map<String, dynamic> datos) async {},
  entregado: (int id) async {},
);

RepositorioMenu _menu() => RepositorioMenu.prueba(
  categorias: () async => const <Categoria>[],
  productos: (int? categoriaId) async => const <Producto>[],
);

void main() {
  testWidgets('el encabezado muestra título, subtítulo e ilustración', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        const Scaffold(
          body: EncabezadoPantalla(
            titulo: 'Pedidos archivados',
            subtitulo: 'Consulta tus pedidos anteriores',
            ilustracion: ModuloIlustracion.pedidos,
          ),
        ),
      ),
    );

    expect(find.text('Pedidos archivados'), findsOneWidget);
    expect(find.text('Consulta tus pedidos anteriores'), findsOneWidget);
    expect(find.byType(IlustracionModulo), findsOneWidget);
  });

  testWidgets('el encabezado ofrece volver solo si hay ruta anterior', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        const Scaffold(
          body: EncabezadoPantalla(
            titulo: 'Raíz',
            ilustracion: ModuloIlustracion.inicio,
          ),
        ),
      ),
    );
    expect(find.byTooltip('Volver'), findsNothing);

    Navigator.of(tester.element(find.byType(EncabezadoPantalla))).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const Scaffold(
          body: EncabezadoPantalla(
            titulo: 'Detalle',
            ilustracion: ModuloIlustracion.productos,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Volver'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Raíz'), findsOneWidget);
  });

  testWidgets('encabezado a 360 px sin desbordes', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _contenedor(
        const Scaffold(
          body: EncabezadoPantalla(
            titulo: 'Panel de administración',
            subtitulo: 'Resumen general de la cafetería del ITSH',
            ilustracion: ModuloIlustracion.administracion,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Panel de administración'), findsOneWidget);
  });

  testWidgets('avisos usa el encabezado estándar', (WidgetTester tester) async {
    final avisos = Avisos();
    await tester.pumpWidget(_contenedor(PantallaAvisos(avisos: avisos)));
    await tester.pumpAndSettle();

    expect(find.byType(EncabezadoPantalla), findsOneWidget);
    expect(find.text('Avisos'), findsOneWidget);
    expect(find.text('Notificaciones de tus pedidos'), findsOneWidget);
    avisos.dispose();
  });

  testWidgets('caja conserva sus pestañas dentro del encabezado', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(),
          repositorioPedidos: _pedidos(),
          repositorioMenu: _menu(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(EncabezadoPantalla),
        matching: find.byType(PestanasPastilla),
      ),
      findsOneWidget,
    );
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Capturar'), findsOneWidget);
    expect(find.text('Cobrar'), findsOneWidget);
    expect(find.text('Corte'), findsOneWidget);
  });
}
