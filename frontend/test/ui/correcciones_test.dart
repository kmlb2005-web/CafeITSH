import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/estado/carrito.dart';
import 'package:cafeitsh_app/modelos/categoria.dart';
import 'package:cafeitsh_app/modelos/corte_caja.dart';
import 'package:cafeitsh_app/modelos/formato.dart';
import 'package:cafeitsh_app/modelos/menu_del_dia.dart';
import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/modelos/usuario.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_cocina.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_caja.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_cocina.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_entregas.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_menu_dia.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_pago_recogida.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/formularios_operativos.dart';
import 'package:cafeitsh_app/ui/widgets/panel_estado.dart';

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

Pedido _pedido({
  required String estado,
  int id = 7,
  String tipo = 'ANTICIPADO',
  DateTime? fechaHoraEntrega,
  DateTime? creadoEn,
  DateTime? actualizadoEn,
  List<ItemPedido> items = const <ItemPedido>[],
}) => Pedido(
  id: id,
  estado: estado,
  tipo: tipo,
  fechaHoraEntrega: fechaHoraEntrega,
  metodoPagoPreferido: 'EFECTIVO_EN_CAJA',
  total: 45,
  clienteNombre: 'Vianey',
  items: items,
  creadoEn: creadoEn,
  actualizadoEn: actualizadoEn,
);

RepositorioPedidos _pedidos({
  required Future<Pedido> Function(Map<String, dynamic>) crear,
  Future<Pedido> Function(int)? pagarSimulado,
  List<Pedido> lista = const <Pedido>[],
}) => RepositorioPedidos.prueba(
  crear: crear,
  listar: () async => lista,
  obtener: (int id) async => lista.first,
  cancelar: (int id, Map<String, dynamic> datos) async {},
  pagarSimulado: pagarSimulado,
);

RepositorioCaja _caja({
  Future<Pedido> Function(Map<String, dynamic>)? registrarMostrador,
}) => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-11-29',
    zonaHoraria: 'America/Mexico_City',
    totalCobrado: 0,
    cantidadPagos: 0,
    desglosePorMetodo: <DesglosePago>[],
    cancelados: CanceladosCorte(cantidad: 0, montoPagadoCancelado: 0),
  ),
  pagar: (int id, Map<String, dynamic> datos) async {},
  cancelar: (int id, Map<String, dynamic> datos) async {},
  entregado: (int id) async {},
  registrarMostrador: registrarMostrador,
);

RepositorioMenu _menu({
  Future<List<Producto>> Function()? productosAdministracion,
  Future<MenuDelDia?> Function(String)? menuPublicado,
  Future<MenuDelDia> Function(String)? crearMenu,
  Future<MenuDelDia> Function(int)? publicarMenu,
  Future<List<Producto>> Function(int)? listarMenuProductos,
  Future<Producto> Function(int, Map<String, dynamic>)? agregarProductoMenu,
  Future<Producto> Function(int, int, Map<String, dynamic>)?
  actualizarProductoMenu,
}) => RepositorioMenu.prueba(
  categorias: () async => const <Categoria>[],
  productos: (int? categoriaId) async => const <Producto>[_latte],
  productosAdministracion: productosAdministracion,
  menuPublicado: menuPublicado,
  crearMenu: crearMenu,
  publicarMenu: publicarMenu,
  listarMenuProductos: listarMenuProductos,
  agregarMenuProducto: agregarProductoMenu,
  actualizarMenuProducto: actualizarProductoMenu,
);

void main() {
  test('fecha operativa usa UTC-6 sin horario de verano', () {
    expect(
      Formato.fechaOperativa(referencia: DateTime.utc(2026, 11, 29, 5, 30)),
      '2026-11-28',
    );
    expect(
      Formato.fechaOperativa(referencia: DateTime.utc(2026, 3, 8, 5, 30)),
      '2026-03-07',
    );
  });

  test('hora con segundos para la última actualización', () {
    expect(
      Formato.horaConSegundos(DateTime(2026, 11, 29, 9, 5, 7)),
      '09:05:07',
    );
  });

  testWidgets('pago simulado usa solicitud válida y reintenta sin duplicar', (
    WidgetTester tester,
  ) async {
    final solicitudes = <Map<String, dynamic>>[];
    final pagos = <int>[];
    var fallarPago = true;
    Pedido? entregado;
    final carrito = Carrito();
    carrito.agregar(_latte);

    await tester.pumpWidget(
      _contenedor(
        PantallaPagoRecogida(
          carrito: carrito,
          entregaInicial: DateTime(2026, 11, 29, 9, 10),
          referencia: DateTime.utc(2026, 11, 29, 15),
          repositorio: _pedidos(
            crear: (Map<String, dynamic> solicitud) async {
              solicitudes.add(solicitud);
              return _pedido(estado: 'PENDIENTE');
            },
            pagarSimulado: (int id) async {
              pagos.add(id);
              if (fallarPago) {
                fallarPago = false;
                throw Exception('fallo de red');
              }
              return _pedido(estado: 'PAGADO');
            },
          ),
          alPedidoCreado: (Pedido pedido) => entregado = pedido,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('El pago real se hace en caja'), findsOneWidget);
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Pagar y confirmar'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Pagar y confirmar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(solicitudes, hasLength(1));
    expect(solicitudes.first.containsKey('metodoPagoPreferido'), isFalse);
    expect(solicitudes.first['items'], isNotEmpty);
    expect(pagos, <int>[7]);
    expect(find.text('Reintentar'), findsWidgets);

    await tester.ensureVisible(find.text('Reintentar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reintentar').last);
    await tester.pumpAndSettle();

    expect(solicitudes, hasLength(1));
    expect(pagos, <int>[7, 7]);
    expect(entregado?.estado, 'PAGADO');
  });

  testWidgets('formulario de usuario solo ofrece CAJA y COCINA', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        Scaffold(
          body: FormularioUsuario(alGuardar: (Map<String, dynamic> _) async {}),
        ),
      ),
    );

    final DropdownButtonFormField<String> selector = tester.widget(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(selector.initialValue, 'CAJA');
    expect(find.text('Administrador'), findsNothing);
    expect(find.text('Cliente'), findsNothing);
  });

  testWidgets('editar usuario ajeno muestra un rol válido', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        Scaffold(
          body: FormularioUsuario(
            usuario: const Usuario(
              id: 1,
              nombre: 'Cliente',
              correo: 'cliente@itsh.edu.mx',
              rol: 'CLIENTE',
              activo: true,
            ),
            alGuardar: (_) async {},
          ),
        ),
      ),
    );

    final DropdownButtonFormField<String> selector = tester.widget(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(selector.initialValue, 'CAJA');
  });

  testWidgets('administrador crea menú, conserva id y edita ya publicado', (
    WidgetTester tester,
  ) async {
    final fechasCreadas = <String>[];
    final idsPublicados = <int>[];
    final idsConsultados = <int>[];
    final datosAgregados = <Map<String, dynamic>>[];
    final datosActualizados = <Map<String, dynamic>>[];
    var productos = <Producto>[];
    var publicado = false;

    final repositorio = _menu(
      productosAdministracion: () async => const <Producto>[_latte],
      menuPublicado: (String fecha) async => publicado
          ? MenuDelDia(
              id: 42,
              fecha: fecha,
              publicado: true,
              productos: productos,
            )
          : null,
      crearMenu: (String fecha) async {
        fechasCreadas.add(fecha);
        return MenuDelDia(
          id: 42,
          fecha: fecha,
          publicado: false,
          productos: const <Producto>[],
        );
      },
      publicarMenu: (int id) async {
        idsPublicados.add(id);
        publicado = true;
        return MenuDelDia(
          id: id,
          fecha: Formato.fechaOperativa(),
          publicado: true,
          productos: productos,
        );
      },
      listarMenuProductos: (int id) async {
        idsConsultados.add(id);
        return productos;
      },
      agregarProductoMenu: (int id, Map<String, dynamic> datos) async {
        datosAgregados.add(<String, dynamic>{'id': id, ...datos});
        productos = <Producto>[
          Producto(
            id: datos['productoId'] as int,
            nombre: _latte.nombre,
            descripcion: _latte.descripcion,
            precio: datos['precio'] as double,
            disponible: datos['disponible'] as bool,
            categoria: _latte.categoria,
            especial: datos['especial'] as bool,
          ),
        ];
        return productos.first;
      },
      actualizarProductoMenu:
          (int id, int productoId, Map<String, dynamic> datos) async {
            datosActualizados.add(<String, dynamic>{
              'id': id,
              'productoId': productoId,
              ...datos,
            });
            productos = <Producto>[
              Producto(
                id: productoId,
                nombre: _latte.nombre,
                descripcion: _latte.descripcion,
                precio: datos['precio'] as double,
                disponible: datos['disponible'] as bool,
                categoria: _latte.categoria,
                especial: datos['especial'] as bool,
              ),
            ];
            return productos.first;
          },
    );

    await tester.pumpWidget(
      _contenedor(PantallaMenuDia(repositorio: repositorio)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Crear menú'));
    await tester.pumpAndSettle();

    expect(fechasCreadas, <String>[Formato.fechaOperativa()]);
    expect(idsConsultados, contains(42));
    expect(find.text('Agregar producto'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Publicar'));
    await tester.pumpAndSettle();

    expect(idsPublicados, <int>[42]);
    expect(find.text('Agregar producto'), findsOneWidget);
    expect(find.textContaining('Publicado', skipOffstage: false), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Agregar producto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '50');
    await tester.tap(find.widgetWithText(FilledButton, 'Agregar'));
    await tester.pumpAndSettle();

    expect(datosAgregados, hasLength(1));
    expect(datosAgregados.first['id'], 42);

    await tester.tap(
      find.byIcon(Icons.edit_outlined, skipOffstage: false).first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '55');
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(datosActualizados, hasLength(1));
    expect(datosActualizados.first['productoId'], 1);
    expect(datosActualizados.first['precio'], 55.0);
    expect(find.textContaining('55.00', skipOffstage: false), findsWidgets);
  });

  testWidgets('búsqueda remota por nombre llega al repositorio', (
    WidgetTester tester,
  ) async {
    String? nombre;
    final repositorio = RepositorioMenu.prueba(
      categorias: () async => const <Categoria>[],
      productos: (int? categoriaId) async => const <Producto>[_latte],
      productosConNombre: (int? categoriaId, String? texto) async {
        nombre = texto;
        return const <Producto>[_latte];
      },
    );

    final productos = await repositorio.listarProductos(null, 'lat');
    expect(nombre, 'lat');
    expect(productos, hasLength(1));
  });

  testWidgets('mostrador registra sin fecha anticipada ni montos manuales', (
    WidgetTester tester,
  ) async {
    final solicitudes = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(
            registrarMostrador: (Map<String, dynamic> solicitud) async {
              solicitudes.add(solicitud);
              return _pedido(estado: 'PAGADO', id: 9);
            },
          ),
          repositorioPedidos: _pedidos(
            crear: (Map<String, dynamic> _) async {
              return _pedido(estado: 'PENDIENTE');
            },
          ),
          repositorioMenu: _menu(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Registrar y cobrar'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar y cobrar'));
    await tester.pumpAndSettle();

    expect(solicitudes, hasLength(1));
    expect(solicitudes.first.containsKey('fechaHoraEntrega'), isFalse);
    expect(solicitudes.first.containsKey('total'), isFalse);
    expect(solicitudes.first['items'], <Map<String, dynamic>>[
      <String, dynamic>{'productoId': 1, 'cantidad': 1},
    ]);
  });

  testWidgets('cocina muestra tipo, horas, segundos y refresco cada 30s', (
    WidgetTester tester,
  ) async {
    var consultas = 0;
    final registro = DateTime(2026, 11, 29, 9, 10, 11);
    final recoleccion = DateTime(2026, 11, 29, 12, 30, 45);
    await tester.pumpWidget(
      _contenedor(
        PantallaCocina(
          repositorio: RepositorioCocina.prueba(
            listar: () async {
              consultas++;
              return <Pedido>[
                _pedido(
                  estado: 'PAGADO',
                  tipo: 'MOSTRADOR',
                  fechaHoraEntrega: recoleccion,
                  creadoEn: registro,
                  actualizadoEn: DateTime(2026, 11, 29, 9, 12, 13),
                ),
              ];
            },
            preparacion: (int id) async {},
            listo: (int id) async {},
            entregado: (int id) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.textContaining('Mostrador'), findsOneWidget);
    expect(find.textContaining('Registro: 09:10:11'), findsOneWidget);
    expect(find.textContaining('Recolección: 12:30:45'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'Actualizado: \d{2}:\d{2}:\d{2}')),
      findsWidgets,
    );
    expect(find.text('Cancelar'), findsNothing);

    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(consultas, greaterThanOrEqualTo(2));
  });

  testWidgets('entregas muestra productos y cantidades', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaEntregas(
          repositorio: _pedidos(
            crear: (Map<String, dynamic> _) async =>
                _pedido(estado: 'PENDIENTE'),
            lista: <Pedido>[
              _pedido(
                estado: 'LISTO',
                items: <ItemPedido>[
                  ItemPedido(
                    productoId: 1,
                    nombreProducto: 'Latte',
                    cantidad: 2,
                    precioUnitario: 45,
                    subtotal: 90,
                  ),
                ],
              ),
            ],
          ),
          repositorioCaja: _caja(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 × Latte'), findsOneWidget);
    expect(find.textContaining('#7'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Marcar entregado'),
      findsOneWidget,
    );
  });

  testWidgets('panel de estado ofrece reintentar en lugar de entendido', (
    WidgetTester tester,
  ) async {
    var reintentos = 0;
    await tester.pumpWidget(
      _contenedor(
        PanelEstado(
          cargando: false,
          error: 'No se pudo guardar.',
          mensajeVacio: '',
          alReintentar: () => reintentos++,
          child: const SizedBox.shrink(),
        ),
      ),
    );

    expect(find.widgetWithText(FilledButton, 'Reintentar'), findsOneWidget);
    expect(find.text('Entendido'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Reintentar'));
    expect(reintentos, 1);
  });

  testWidgets('caja reintentará la misma escritura que falló', (
    WidgetTester tester,
  ) async {
    final solicitudes = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(
            registrarMostrador: (Map<String, dynamic> solicitud) async {
              solicitudes.add(solicitud);
              if (solicitudes.length == 1) throw Exception('fallo de red');
              return _pedido(estado: 'PAGADO', id: 11);
            },
          ),
          repositorioPedidos: _pedidos(
            crear: (Map<String, dynamic> _) async {
              return _pedido(estado: 'PENDIENTE');
            },
          ),
          repositorioMenu: _menu(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Registrar y cobrar'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar y cobrar'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Reintentar'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Reintentar'));
    await tester.pumpAndSettle();

    expect(solicitudes, hasLength(2));
    expect(solicitudes.first, solicitudes.last);
    expect(find.textContaining('#11'), findsWidgets);
  });
}
