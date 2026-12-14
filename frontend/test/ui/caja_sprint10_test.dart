import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/modelos/categoria.dart';
import 'package:cafeitsh_app/modelos/corte_caja.dart';
import 'package:cafeitsh_app/modelos/formato.dart';
import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_caja.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/iconos_cafeteria.dart';
import 'package:cafeitsh_app/ui/widgets/imagen_producto.dart';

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

const Producto _conImagen = Producto(
  id: 3,
  nombre: 'Latte',
  descripcion: 'Espresso con leche',
  precio: 45,
  disponible: true,
  categoria: 'Bebidas calientes',
  imagen: 'latte.png',
);

Pedido _pedido({
  required int id,
  required String estado,
  String cliente = 'Vianey',
  double total = 65,
  List<ItemPedido> items = const <ItemPedido>[],
}) => Pedido(
  id: id,
  estado: estado,
  fechaHoraEntrega: DateTime(2026, 12, 7, 13, 30),
  metodoPagoPreferido: 'EFECTIVO_EN_CAJA',
  total: total,
  clienteNombre: cliente,
  items: items,
  creadoEn: null,
);

CorteCaja _corte({String? fecha}) => CorteCaja(
  fecha: fecha ?? '2026-12-01',
  zonaHoraria: 'America/Mexico_City',
  totalCobrado: 90,
  cantidadPagos: 2,
  desglosePorMetodo: const <DesglosePago>[
    DesglosePago(metodoPago: 'EFECTIVO', cantidad: 2, monto: 90),
  ],
  cancelados: const CanceladosCorte(cantidad: 1, montoPagadoCancelado: 15),
);

RepositorioCaja _caja({List<String?>? fechasConsultadas, CorteCaja? corte}) =>
    RepositorioCaja.prueba(
      corte: (String? fecha) async {
        fechasConsultadas?.add(fecha);
        return corte ?? _corte();
      },
      pagar: (int id, Map<String, dynamic> datos) async {},
      cancelar: (int id, Map<String, dynamic> datos) async {},
      entregado: (int id) async {},
    );

RepositorioMenu _menu({
  List<Producto> productos = const <Producto>[_americano, _capuchino],
}) => RepositorioMenu.prueba(
  categorias: () async => const <Categoria>[
    Categoria(id: 1, nombre: 'Bebidas calientes'),
  ],
  productos: (int? categoriaId) async => productos,
);

RepositorioPedidos _pedidos({List<Pedido> pedidos = const <Pedido>[]}) =>
    RepositorioPedidos.prueba(
      crear: (Map<String, dynamic> _) async => throw UnimplementedError(),
      listar: () async => pedidos,
      obtener: (int id) async => throw UnimplementedError(),
      cancelar: (int id, Map<String, dynamic> datos) async {},
    );

Widget _contenedor({
  RepositorioCaja? caja,
  RepositorioMenu? menu,
  List<Pedido> pedidos = const <Pedido>[],
}) => MaterialApp(
  theme: TemaCafeteria.tema(),
  home: PantallaCaja(
    repositorio: caja ?? _caja(),
    repositorioPedidos: _pedidos(pedidos: pedidos),
    repositorioMenu: menu ?? _menu(),
  ),
);

void _tamano(WidgetTester tester, double ancho) {
  tester.view.physicalSize = Size(ancho, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('el total y la línea del pedido sobreviven al filtro', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    await tester.pumpWidget(_contenedor());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('Café americano'), findsNWidgets(2));
    expect(find.text('\$25.00'), findsWidgets);

    await tester.enterText(
      find.byKey(const Key('caja-busqueda-productos')),
      'capu',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // La tarjeta desaparece del catálogo, pero el pedido y el total la
    // conservan porque el pedido enviado también la incluye.
    expect(find.text('Capuchino'), findsOneWidget);
    expect(find.text('Café americano'), findsOneWidget);
    expect(find.text('\$25.00'), findsWidgets);
  });

  testWidgets('la búsqueda de productos se puede limpiar', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 800);
    await tester.pumpWidget(_contenedor());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('caja-busqueda-productos')),
      'capu',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Café americano'), findsNothing);

    final Finder limpiar = find.descendant(
      of: find.byKey(const Key('caja-busqueda-productos')),
      matching: find.byIcon(IconosCafeteria.cerrar),
    );
    expect(limpiar, findsOneWidget);
    await tester.tap(limpiar);
    await tester.pumpAndSettle();

    expect(find.text('Café americano'), findsOneWidget);
    expect(find.text('Capuchino'), findsOneWidget);
  });

  testWidgets('Cobrar filtra por cliente y ordena por total', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    await tester.pumpWidget(
      _contenedor(
        pedidos: <Pedido>[
          _pedido(id: 1, estado: 'PENDIENTE', cliente: 'Ana', total: 50),
          _pedido(id: 2, estado: 'PENDIENTE', cliente: 'Beto', total: 80),
          _pedido(id: 3, estado: 'PAGADO', cliente: 'Ana', total: 30),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cobrar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('caja-busqueda-pedidos')),
      'ana',
    );
    // La búsqueda de cobrar usa debounce de 350 ms.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);
    expect(find.text('#2'), findsNothing);

    await tester.enterText(find.byKey(const Key('caja-busqueda-pedidos')), '');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hora de entrega'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Total').last);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('#2')).dy,
      lessThan(tester.getTopLeft(find.text('#1')).dy),
    );
  });

  testWidgets('el detalle del pedido se expande y se oculta', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    await tester.pumpWidget(
      _contenedor(
        pedidos: <Pedido>[
          _pedido(
            id: 7,
            estado: 'PENDIENTE',
            items: const <ItemPedido>[
              ItemPedido(
                productoId: 1,
                nombreProducto: 'Concha de vainilla',
                cantidad: 2,
                precioUnitario: 12,
                subtotal: 24,
              ),
            ],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cobrar'));
    await tester.pumpAndSettle();

    expect(find.text('Concha de vainilla'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Productos'));
    await tester.pumpAndSettle();

    expect(find.text('Concha de vainilla'), findsOneWidget);
    expect(find.text('\$24.00'), findsOneWidget);

    await tester.tap(find.text('Ocultar'));
    await tester.pumpAndSettle();
    expect(find.text('Concha de vainilla'), findsNothing);
  });

  testWidgets('Corte consulta la fecha elegida y puede volver a hoy', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 1200);
    final List<String?> fechas = <String?>[];
    await tester.pumpWidget(
      _contenedor(caja: _caja(fechasConsultadas: fechas)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Corte'));
    await tester.pumpAndSettle();

    expect(fechas.last, isNull);
    expect(find.text('Hoy'), findsOneWidget);

    await tester.tap(find.byIcon(IconosCafeteria.calendario));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    await tester.tap(find.text('Consultar'));
    await tester.pumpAndSettle();
    expect(fechas.last, Formato.fechaOperativa());

    await tester.tap(find.text('Hoy'));
    await tester.pumpAndSettle();
    expect(fechas.last, isNull);
  });

  testWidgets('el catálogo muestra la imagen solo cuando existe', (
    WidgetTester tester,
  ) async {
    _tamano(tester, 800);
    await tester.pumpWidget(
      _contenedor(
        menu: _menu(productos: const <Producto>[_americano, _conImagen]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ImagenProducto), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final double ancho in <double>[360, 430, 600, 900, 1200]) {
    testWidgets('Caja 017 sin desbordes a $ancho px', (
      WidgetTester tester,
    ) async {
      _tamano(tester, ancho);
      await tester.pumpWidget(
        _contenedor(
          pedidos: <Pedido>[
            _pedido(
              id: 1,
              estado: 'PENDIENTE',
              items: const <ItemPedido>[
                ItemPedido(
                  productoId: 1,
                  nombreProducto: 'Café americano',
                  cantidad: 1,
                  precioUnitario: 25,
                  subtotal: 25,
                ),
              ],
            ),
            _pedido(id: 2, estado: 'PAGADO', cliente: 'Beto'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Cobrar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(TextButton, 'Productos').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Corte'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
