import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/modelos/categoria.dart';
import 'package:cafeitsh_app/modelos/corte_caja.dart';
import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_caja.dart';
import 'package:cafeitsh_app/ui/tema.dart';

const Producto _americano = Producto(
  id: 1,
  nombre: 'Café americano',
  descripcion: 'Café negro de olla',
  precio: 25,
  disponible: true,
  categoria: 'Bebidas calientes',
);

const Producto _capuchino = Producto(
  id: 2,
  nombre: 'Capuchino',
  descripcion: 'Espresso con leche espumada',
  precio: 40,
  disponible: true,
  categoria: 'Bebidas calientes',
);

Pedido _pedido({required int id, required String estado}) => Pedido(
  id: id,
  estado: estado,
  fechaHoraEntrega: DateTime(2026, 12, 7, 13, 30),
  metodoPagoPreferido: 'EFECTIVO_EN_CAJA',
  total: 65,
  clienteNombre: 'Vianey',
  items: const <ItemPedido>[],
  creadoEn: null,
);

RepositorioCaja _caja() => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-12-07',
    zonaHoraria: 'America/Mexico_City',
    totalCobrado: 90,
    cantidadPagos: 2,
    desglosePorMetodo: <DesglosePago>[
      DesglosePago(metodoPago: 'EFECTIVO', cantidad: 2, monto: 90),
    ],
    cancelados: CanceladosCorte(cantidad: 1, montoPagadoCancelado: 15),
  ),
  pagar: (int id, Map<String, dynamic> datos) async {},
  cancelar: (int id, Map<String, dynamic> datos) async {},
  entregado: (int id) async {},
);

RepositorioMenu _menu() => RepositorioMenu.prueba(
  categorias: () async => const <Categoria>[
    Categoria(id: 1, nombre: 'Bebidas calientes'),
  ],
  productos: (int? categoriaId) async => const <Producto>[
    _americano,
    _capuchino,
  ],
);

RepositorioPedidos _pedidos({List<Pedido> pedidos = const <Pedido>[]}) =>
    RepositorioPedidos.prueba(
      crear: (Map<String, dynamic> _) async => throw UnimplementedError(),
      listar: () async => pedidos,
      obtener: (int id) async => throw UnimplementedError(),
      cancelar: (int id, Map<String, dynamic> datos) async {},
    );

Widget _contenedor() => MaterialApp(
  theme: TemaCafeteria.tema(),
  home: PantallaCaja(
    repositorio: _caja(),
    repositorioPedidos: _pedidos(
      pedidos: <Pedido>[
        _pedido(id: 1, estado: 'PENDIENTE'),
        _pedido(id: 2, estado: 'PAGADO'),
      ],
    ),
    repositorioMenu: _menu(),
  ),
);

void _tamano(WidgetTester tester, double ancho) {
  tester.view.physicalSize = Size(ancho, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('en escritorio Capturar muestra catálogo y pedido actual', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    await tester.pumpWidget(_contenedor());
    await tester.pumpAndSettle();

    expect(find.text('Pedido actual'), findsOneWidget);
    expect(find.text('Registrar y cobrar'), findsOneWidget);
    expect(find.text('Café americano'), findsOneWidget);
    expect(find.text('Capuchino'), findsOneWidget);
  });

  testWidgets('en ancho menor el total y la acción quedan fijos', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 430);
    await tester.pumpWidget(_contenedor());
    await tester.pumpAndSettle();

    expect(find.text('Pedido actual'), findsNothing);
    expect(find.text('0 producto(s)'), findsOneWidget);
    expect(find.text('Registrar y cobrar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tocar un producto lo agrega al pedido actual', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    await tester.pumpWidget(_contenedor());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();

    expect(find.text('Café americano'), findsNWidgets(2));
    expect(find.text('1 ×'), findsOneWidget);
  });

  testWidgets('Cobrar agrupa pendientes y pagados con sus acciones', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    await tester.pumpWidget(_contenedor());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cobrar'));
    await tester.pumpAndSettle();

    expect(find.text('Por cobrar'), findsOneWidget);
    expect(find.text('Pagados · pendientes de entrega'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Cobrar'), findsOneWidget);
    expect(find.text('Cancelar'), findsNWidgets(2));
    expect(find.text('Vianey'), findsNWidgets(2));
  });

  testWidgets('Corte muestra el resumen y el desglose por método', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    await tester.pumpWidget(_contenedor());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Corte'));
    await tester.pumpAndSettle();

    expect(find.text('Total cobrado'), findsOneWidget);
    expect(find.text('\$90.00'), findsWidgets);
    expect(find.text('Desglose por método'), findsOneWidget);
    expect(find.text('Efectivo'), findsOneWidget);
    expect(find.text('2 pago(s)'), findsOneWidget);
  });

  for (final double ancho in <double>[360, 430, 600, 900, 1200]) {
    testWidgets('Caja sin desbordes a $ancho px', (WidgetTester tester) async {
      _tamano(tester, ancho);
      await tester.pumpWidget(_contenedor());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Cobrar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Corte'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
