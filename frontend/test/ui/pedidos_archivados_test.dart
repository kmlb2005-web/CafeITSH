import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_mis_pedidos.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/pestanas_azules.dart';

Widget _contenedor(Widget hijo) =>
    MaterialApp(theme: TemaCafeteria.tema(), home: hijo);

Pedido _pedido({
  required String estado,
  int id = 1,
  DateTime? entrega,
  List<ItemPedido> items = const <ItemPedido>[],
  double total = 45,
}) => Pedido(
  id: id,
  estado: estado,
  tipo: 'ANTICIPADO',
  fechaHoraEntrega: entrega ?? DateTime(2026, 12, 6, 21, 43),
  metodoPagoPreferido: 'EFECTIVO_EN_CAJA',
  total: total,
  clienteNombre: 'Vianey',
  items: items,
  creadoEn: DateTime(2026, 12, 6, 20, 30),
);

RepositorioPedidos _repositorio() => RepositorioPedidos.prueba(
  crear: (Map<String, dynamic> _) async => _pedido(estado: 'PENDIENTE'),
  listar: () async => const <Pedido>[],
  obtener: (int id) async => _pedido(estado: 'ENTREGADO', id: id),
  cancelar: (int id, Map<String, dynamic> datos) async {},
);

Widget _archivados(List<Pedido> pedidos) => PantallaMisPedidos(
  repositorio: _repositorio(),
  titulo: 'Pedidos archivados',
  subtitulo: 'Consulta tus pedidos anteriores',
  pestanaInicial: 1,
  soloLectura: true,
  cargarPedidos: () async => pedidos,
);

void main() {
  testWidgets('archivados abre en Historial y muestra las tarjetas reales', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        _archivados(<Pedido>[
          _pedido(
            estado: 'ENTREGADO',
            id: 222,
            items: const <ItemPedido>[
              ItemPedido(
                productoId: 1,
                nombreProducto: 'Latte',
                cantidad: 1,
                precioUnitario: 10,
                subtotal: 10,
              ),
            ],
            total: 10,
          ),
          _pedido(estado: 'PAGADO', id: 300),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pedidos archivados'), findsOneWidget);
    expect(find.text('Consulta tus pedidos anteriores'), findsOneWidget);
    expect(find.byType(PestanasAzules), findsOneWidget);
    // Historial seleccionada: el pedido terminado es visible y el activo no.
    expect(find.text('Pedido #222'), findsOneWidget);
    expect(find.text('Pedido #300'), findsNothing);
    expect(find.text('Entregado'), findsOneWidget);
    expect(find.text('1 producto(s)'), findsOneWidget);
    expect(find.text('\$10.00'), findsOneWidget);

    await tester.tap(find.text('En curso'));
    await tester.pumpAndSettle();
    expect(find.text('Pedido #300'), findsOneWidget);
    expect(find.text('Pedido #222'), findsNothing);
  });

  testWidgets('la flecha abre el detalle del pedido y "Cerrar" lo cierra', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        _archivados(<Pedido>[
          _pedido(
            estado: 'ENTREGADO',
            id: 180,
            items: const <ItemPedido>[
              ItemPedido(
                productoId: 1,
                nombreProducto: 'Latte',
                cantidad: 2,
                precioUnitario: 23,
                subtotal: 46,
              ),
            ],
            total: 46,
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ver detalle del pedido'));
    await tester.pumpAndSettle();

    expect(find.text('2x Latte'), findsOneWidget);
    expect(find.text('\$46.00'), findsWidgets);

    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('2x Latte'), findsNothing);
  });

  testWidgets('el pie pagina la lista ya cargada', (WidgetTester tester) async {
    final pedidos = <Pedido>[
      for (int i = 1; i <= 10; i++)
        _pedido(
          estado: 'ENTREGADO',
          id: i,
          entrega: DateTime(2026, 12, 6, 20, i),
        ),
    ];
    await tester.pumpWidget(_contenedor(_archivados(pedidos)));
    await tester.pumpAndSettle();

    expect(find.text('Mostrando 1 – 8 de 10 pedidos'), findsOneWidget);
    expect(find.text('Pedido #9'), findsNothing);

    await tester.tap(find.byTooltip('Página siguiente'));
    await tester.pumpAndSettle();

    expect(find.text('Mostrando 9 – 10 de 10 pedidos'), findsOneWidget);
    expect(find.text('Pedido #9'), findsOneWidget);
    expect(find.text('Pedido #1'), findsNothing);

    await tester.tap(find.byTooltip('Página anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Mostrando 1 – 8 de 10 pedidos'), findsOneWidget);
  });

  testWidgets('archivados a 360 px sin desbordes', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _contenedor(
        _archivados(<Pedido>[
          _pedido(
            estado: 'ENTREGADO',
            id: 222,
            items: const <ItemPedido>[
              ItemPedido(
                productoId: 1,
                nombreProducto: 'Latte',
                cantidad: 1,
                precioUnitario: 10,
                subtotal: 10,
              ),
            ],
            total: 10,
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Pedido #222'), findsOneWidget);
  });
}
