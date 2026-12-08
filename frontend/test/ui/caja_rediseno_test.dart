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
import 'package:cafeitsh_app/ui/widgets/encabezado_pantalla.dart';

Widget _contenedor(Widget hijo) =>
    MaterialApp(theme: TemaCafeteria.tema(), home: hijo);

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

RepositorioCaja _caja() => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-12-07',
    zonaHoraria: 'America/Mexico_City',
    totalCobrado: 0,
    cantidadPagos: 0,
    desglosePorMetodo: <DesglosePago>[],
    cancelados: CanceladosCorte(cantidad: 0, montoPagadoCancelado: 0),
  ),
  pagar: (int id, Map<String, dynamic> datos) async {},
  cancelar: (int id, Map<String, dynamic> datos) async {},
  entregado: (int id) async {},
);

RepositorioPedidos _pedidos() => RepositorioPedidos.prueba(
  crear: (Map<String, dynamic> _) async => throw UnimplementedError(),
  listar: () async => const <Pedido>[],
  obtener: (int id) async => throw UnimplementedError(),
  cancelar: (int id, Map<String, dynamic> datos) async {},
);

void main() {
  testWidgets('el encabezado de Caja usa su identidad azul y sus pestañas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(),
          repositorioPedidos: _pedidos(),
          repositorioMenu: RepositorioMenu.prueba(
            categorias: () async => const <Categoria>[],
            productos: (int? categoriaId) async => const <Producto>[
              _americano,
              _capuchino,
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final encabezado = tester.widget<EncabezadoPantalla>(
      find.byType(EncabezadoPantalla),
    );
    expect(encabezado.colorFondo, TemaCafeteria.azulCaja);
    expect(encabezado.colorTitulo, TemaCafeteria.blanco);
    expect(find.text('Caja'), findsOneWidget);
    expect(find.text('Capturar'), findsOneWidget);
    expect(find.text('Cobrar'), findsOneWidget);
    expect(find.text('Corte'), findsOneWidget);
  });

  testWidgets('Capturar lista productos por su nombre real sin burbujas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(),
          repositorioPedidos: _pedidos(),
          repositorioMenu: RepositorioMenu.prueba(
            categorias: () async => const <Categoria>[
              Categoria(id: 1, nombre: 'Bebidas calientes'),
            ],
            productos: (int? categoriaId) async => const <Producto>[
              _americano,
              _capuchino,
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Café americano'), findsOneWidget);
    expect(find.text('Capuchino'), findsOneWidget);
    // Los filtros ya no son etiquetas tipo burbuja.
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(Chip), findsNothing);
    expect(find.byType(DropdownButton<int>), findsOneWidget);
  });

  testWidgets('el filtro de categoría sigue consultando por categoría', (
    WidgetTester tester,
  ) async {
    final consultas = <int?>[];
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(),
          repositorioPedidos: _pedidos(),
          repositorioMenu: RepositorioMenu.prueba(
            categorias: () async => const <Categoria>[
              Categoria(id: 1, nombre: 'Bebidas calientes'),
            ],
            productos: (int? categoriaId) async {
              consultas.add(categoriaId);
              return categoriaId == 1
                  ? const <Producto>[_americano]
                  : const <Producto>[_americano, _capuchino];
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Capuchino'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bebidas calientes').last);
    await tester.pumpAndSettle();

    expect(consultas.last, 1);
    expect(find.text('Café americano'), findsOneWidget);
    expect(find.text('Capuchino'), findsNothing);
  });

  testWidgets('la lista compacta suma cantidades y actualiza el total', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(),
          repositorioPedidos: _pedidos(),
          repositorioMenu: RepositorioMenu.prueba(
            categorias: () async => const <Categoria>[],
            productos: (int? categoriaId) async => const <Producto>[
              _americano,
              _capuchino,
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 producto(s)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('1 producto(s)'), findsOneWidget);
    expect(find.text('\$25.00'), findsWidgets);
  });
}
