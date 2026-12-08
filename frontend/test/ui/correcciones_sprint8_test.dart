import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/core/almacenamiento/sesion.dart';
import 'package:cafeitsh_app/core/red/excepciones.dart';
import 'package:cafeitsh_app/estado/avisos.dart';
import 'package:cafeitsh_app/estado/carrito.dart';
import 'package:cafeitsh_app/modelos/categoria.dart';
import 'package:cafeitsh_app/modelos/corte_caja.dart';
import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/modelos/usuario.dart';
import 'package:cafeitsh_app/repositorios/repositorio_autenticacion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_avisos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_caja.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_estado_pedido.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_inicio.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_mis_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_perfil.dart';
import 'package:cafeitsh_app/ui/tema.dart';

const Producto _latte = Producto(
  id: 1,
  nombre: 'Latte',
  descripcion: 'Espresso con leche',
  precio: 45,
  disponible: true,
  categoria: 'Bebidas',
);

Widget _contenedor(Widget hijo) =>
    MaterialApp(theme: TemaCafeteria.tema(), home: hijo);

Pedido _pedido({required String estado, int id = 7}) => Pedido(
  id: id,
  estado: estado,
  tipo: 'ANTICIPADO',
  fechaHoraEntrega: null,
  metodoPagoPreferido: 'EFECTIVO_EN_CAJA',
  total: 45,
  clienteNombre: 'Vianey',
  items: const <ItemPedido>[],
  creadoEn: DateTime(2026, 12, 6, 8),
);

RepositorioPedidos _pedidos({List<Pedido> lista = const <Pedido>[]}) =>
    RepositorioPedidos.prueba(
      crear: (Map<String, dynamic> _) async => _pedido(estado: 'PENDIENTE'),
      listar: () async => lista,
      obtener: (int id) async => lista.firstWhere(
        (Pedido pedido) => pedido.id == id,
        orElse: () => lista.first,
      ),
      cancelar: (int id, Map<String, dynamic> datos) async {},
    );

RepositorioCaja _caja({
  Future<Pedido> Function(int id, Map<String, dynamic> datos)? pagar,
}) => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-12-06',
    zonaHoraria: 'America/Mexico_City',
    totalCobrado: 0,
    cantidadPagos: 0,
    desglosePorMetodo: <DesglosePago>[],
    cancelados: CanceladosCorte(cantidad: 0, montoPagadoCancelado: 0),
  ),
  pagar:
      pagar ??
      (int id, Map<String, dynamic> datos) async => _pedido(estado: 'PAGADO'),
  cancelar: (int id, Map<String, dynamic> datos) async {},
  entregado: (int id) async {},
);

RepositorioMenu _menu() => RepositorioMenu.prueba(
  categorias: () async => const <Categoria>[],
  productos: (int? categoriaId) async => const <Producto>[_latte],
);

void main() {
  setUp(() {
    Sesion.cerrar();
    Sesion.alExpirar = null;
  });

  tearDown(() {
    Sesion.cerrar();
    Sesion.alExpirar = null;
  });

  test('sesión expirada por 401 notifica a la interfaz una sola vez', () {
    int avisos = 0;
    Sesion.alExpirar = () => avisos++;
    Sesion.iniciar(
      token: 'jwt',
      usuario: const Usuario(
        id: 1,
        nombre: 'Ana',
        correo: 'ana@itsh.edu.mx',
        rol: 'CAJA',
        activo: true,
      ),
    );

    Sesion.cerrarPorExpiracion();

    expect(avisos, 1);
    expect(Sesion.autenticado, isFalse);
    Sesion.cerrarPorExpiracion();
    expect(avisos, 1);
  });

  test('el carrito elimina un producto por completo', () {
    final carrito = Carrito();
    carrito.agregar(_latte, 2);
    expect(carrito.items, hasLength(1));

    carrito.eliminar(_latte.id);

    expect(carrito.estaVacio, isTrue);
    carrito.dispose();
  });

  testWidgets('el aviso abre su pedido con "Ver pedido"', (
    WidgetTester tester,
  ) async {
    final avisos = Avisos()..registrarListo(7, DateTime(2026, 12, 6, 9));
    int? pedidoAbierto;
    await tester.pumpWidget(
      _contenedor(
        PantallaAvisos(
          avisos: avisos,
          alVerPedido: (Aviso aviso) => pedidoAbierto = aviso.pedidoId,
        ),
      ),
    );

    await tester.tap(find.text('Ver pedido'));

    expect(pedidoAbierto, 7);
    avisos.dispose();
  });

  testWidgets(
    'el buscador del inicio espera el debounce y no se desmonta mientras llegan los resultados',
    (WidgetTester tester) async {
      final pendiente = Completer<List<Producto>>();
      int llamadas = 0;
      String? ultimoNombre;
      final repositorio = RepositorioMenu.prueba(
        categorias: () async => const <Categoria>[],
        productos: (int? categoriaId) async => const <Producto>[_latte],
        productosConNombre: (int? categoriaId, String? nombre) {
          llamadas++;
          ultimoNombre = nombre;
          return pendiente.future;
        },
      );
      await tester.pumpWidget(
        _contenedor(
          Scaffold(
            body: PantallaInicio(
              repositorio: repositorio,
              carrito: Carrito(),
              alAbrirProducto: (_) {},
              alVerCarrito: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(llamadas, 0);

      await tester.enterText(find.byType(TextField), 'lat');
      await tester.pump(const Duration(milliseconds: 200));
      expect(llamadas, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(llamadas, 1);
      expect(ultimoNombre, 'lat');

      // La respuesta sigue pendiente: el campo conserva texto y no se
      // reemplaza por el indicador de carga.
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'lat',
      );

      pendiente.complete(const <Producto>[_latte]);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('el cobro de caja cierra el diálogo tras el pago exitoso', (
    WidgetTester tester,
  ) async {
    int? idPagado;
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(
            pagar: (int id, Map<String, dynamic> datos) async {
              idPagado = id;
              return _pedido(estado: 'PAGADO');
            },
          ),
          repositorioPedidos: _pedidos(
            lista: <Pedido>[_pedido(estado: 'PENDIENTE')],
          ),
          repositorioMenu: _menu(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cobrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cobrar'));
    await tester.pumpAndSettle();

    // El diálogo ofrece una salida explícita (spec 014, F5).
    expect(find.text('Cerrar'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'TR-001');
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar pago'));
    await tester.pumpAndSettle();

    expect(idPagado, 7);
    expect(find.text('Registrar pago'), findsNothing);
    expect(find.text('Cerrar'), findsNothing);
  });

  testWidgets('"Repetir pedido" solo se ofrece para pedidos entregados', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaMisPedidos(
          repositorio: _pedidos(
            lista: <Pedido>[
              _pedido(estado: 'ENTREGADO', id: 5),
              _pedido(estado: 'CANCELADO', id: 6),
            ],
          ),
          alRepetir: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('Repetir pedido'), findsOneWidget);
  });

  testWidgets(
    'la línea de tiempo de un pedido cancelado no muestra pasos futuros',
    (WidgetTester tester) async {
      final pedido = _pedido(estado: 'CANCELADO');
      await tester.pumpWidget(
        _contenedor(
          PantallaEstadoPedido(
            pedidoInicial: pedido,
            repositorio: _pedidos(lista: <Pedido>[pedido]),
            alVerPedidoListo: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Cancelado'), findsWidgets);
      expect(find.text('Pagado'), findsNothing);
      expect(find.text('En preparación'), findsNothing);
      expect(find.text('Entregado'), findsNothing);

      // Desmonta la pantalla para cancelar el sondeo periódico.
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('el perfil en error ofrece reintentar y cerrar sesión', (
    WidgetTester tester,
  ) async {
    bool cerrada = false;
    int llamadas = 0;
    await tester.pumpWidget(
      _contenedor(
        PantallaPerfil(
          repositorio: RepositorioAutenticacion.prueba(
            login: (String correo, String contrasena) async =>
                throw const ExcepcionApi('Credenciales inválidas.'),
            registro: (String nombre, String correo, String contrasena) async =>
                throw const ExcepcionApi('No disponible.'),
            perfil: () async {
              llamadas++;
              throw const ExcepcionApi('Sin conexión con el servidor.');
            },
          ),
          alCerrarSesion: () => cerrada = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sin conexión con el servidor.'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(llamadas, 2);

    await tester.tap(find.text('Cerrar sesión'));
    expect(cerrada, isTrue);
  });
}
