import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/core/almacenamiento/sesion.dart';
import 'package:cafeitsh_app/estado/avisos.dart';
import 'package:cafeitsh_app/estado/carrito.dart';
import 'package:cafeitsh_app/modelos/categoria.dart';
import 'package:cafeitsh_app/modelos/categoria_admin.dart';
import 'package:cafeitsh_app/modelos/corte_caja.dart';
import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/modelos/producto.dart';
import 'package:cafeitsh_app/modelos/producto_admin.dart';
import 'package:cafeitsh_app/modelos/usuario.dart';
import 'package:cafeitsh_app/repositorios/repositorio_administracion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_asistente_ia.dart';
import 'package:cafeitsh_app/modelos/mensaje_chat_ia.dart';
import 'package:cafeitsh_app/modelos/respuesta_chat_ia.dart';
import 'package:cafeitsh_app/modelos/resumen_ia.dart';
import 'package:cafeitsh_app/repositorios/repositorio_autenticacion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_cocina.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/navegacion/experiencias_por_rol.dart';
import 'package:cafeitsh_app/ui/pantallas/navegacion_principal.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_administracion.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_administracion_inicio.dart';
import 'package:cafeitsh_app/modelos/resumen_administracion.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_caja.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_cocina.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_entregas.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_mis_pedidos.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/pestanas_azules.dart';

RepositorioAsistenteIa _asistenteIa() => RepositorioAsistenteIa.prueba(
  resumen: () async => ResumenIa(
    fechaInicio: '2026-11-01',
    fechaFin: '2026-11-30',
    zonaHoraria: 'America/Mexico_City',
    pedidosConsideradosVenta: 0,
    totalVentas: 0,
    ticketPromedio: 0,
    pedidosCancelados: 0,
    montoCancelado: 0,
    pedidosPendientes: 0,
    topProductos: const [],
    horasPico: const [],
    nota: '',
  ),
  chat: (m, h) async => const RespuestaChatIa(
    respuesta: 'ok',
    resumenContexto: null,
    generadoEn: '2026-11-30T12:00:00',
  ),
);

RepositorioAdministracion _administracion({
  Future<void> Function(String nombre)? crearCategoria,
  Future<void> Function(int id, Map<String, dynamic> datos)?
  actualizarCategoria,
  Future<void> Function(int id)? desactivarCategoria,
  Future<void> Function(int id)? eliminarCategoria,
  Future<ProductoAdmin> Function(Map<String, dynamic> datos)? crearProducto,
  Future<void> Function(int id, Map<String, dynamic> datos)? actualizarProducto,
  Future<void> Function(int id)? desactivarProducto,
  Future<void> Function(int id)? eliminarProducto,
  Future<void> Function(Map<String, dynamic> datos)? crearUsuario,
  Future<void> Function(int id, Map<String, dynamic> datos)? actualizarUsuario,
  Future<void> Function(int id)? eliminarUsuario,
  List<Usuario>? usuarios,
  Future<ResumenAdministracion> Function()? resumen,
}) => RepositorioAdministracion.prueba(
  categorias: () async => const <CategoriaAdmin>[
    CategoriaAdmin(id: 1, nombre: 'Bebidas', activa: true),
  ],
  productos: () async => const <ProductoAdmin>[
    ProductoAdmin(
      id: 1,
      nombre: 'Latte',
      descripcion: 'Espresso con leche',
      precio: 45,
      disponible: true,
      categoriaId: 1,
      categoriaNombre: 'Bebidas',
    ),
  ],
  usuarios: () async =>
      usuarios ??
      <Usuario>[
        Usuario(
          id: 1,
          nombre: 'Admin',
          correo: 'admin@itsh.edu.mx',
          rol: 'ADMIN',
          activo: true,
        ),
      ],
  crearCategoria: crearCategoria ?? (String nombre) async {},
  actualizarCategoria:
      actualizarCategoria ?? (int id, Map<String, dynamic> datos) async {},
  desactivarCategoria: desactivarCategoria ?? (int id) async {},
  eliminarCategoria: eliminarCategoria ?? (int id) async {},
  crearProducto:
      crearProducto ??
      (Map<String, dynamic> datos) async => const ProductoAdmin(
        id: 1,
        nombre: 'Latte',
        descripcion: 'Espresso con leche',
        precio: 45,
        disponible: true,
        categoriaId: 1,
        categoriaNombre: 'Bebidas',
      ),
  actualizarProducto:
      actualizarProducto ?? (int id, Map<String, dynamic> datos) async {},
  desactivarProducto: desactivarProducto ?? (int id) async {},
  eliminarProducto: eliminarProducto ?? (int id) async {},
  crearUsuario: crearUsuario ?? (Map<String, dynamic> datos) async {},
  actualizarUsuario:
      actualizarUsuario ?? (int id, Map<String, dynamic> datos) async {},
  eliminarUsuario: eliminarUsuario ?? (int id) async {},
  resumen: resumen,
);

RepositorioCaja _caja({
  Future<void> Function(int id, Map<String, dynamic> datos)? pagar,
  Future<void> Function(int id, Map<String, dynamic> datos)? cancelar,
  Future<void> Function(int id)? entregado,
}) => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-11-28',
    zonaHoraria: 'America/Mexico_City',
    totalCobrado: 90,
    cantidadPagos: 2,
    desglosePorMetodo: <DesglosePago>[
      DesglosePago(metodoPago: 'EFECTIVO', cantidad: 2, monto: 90),
    ],
    cancelados: CanceladosCorte(cantidad: 1, montoPagadoCancelado: 45),
  ),
  pagar: pagar ?? (int id, Map<String, dynamic> datos) async {},
  cancelar: cancelar ?? (int id, Map<String, dynamic> datos) async {},
  entregado: entregado ?? (int id) async {},
);

Pedido _pedido({
  required String estado,
  DateTime? fechaHoraEntrega,
  DateTime? creadoEn,
  int id = 7,
}) => Pedido(
  id: id,
  estado: estado,
  fechaHoraEntrega: fechaHoraEntrega,
  metodoPagoPreferido: 'EFECTIVO_EN_CAJA',
  total: 45,
  clienteNombre: 'Vianey',
  items: const <ItemPedido>[],
  creadoEn: creadoEn,
);

RepositorioPedidos _pedidos({
  required List<Pedido> lista,
  Future<void> Function(int id, Map<String, dynamic> datos)? cancelar,
}) => RepositorioPedidos.prueba(
  crear: (Map<String, dynamic> solicitud) async => _pedido(estado: 'PENDIENTE'),
  listar: () async => lista,
  obtener: (int id) async => lista.first,
  cancelar: cancelar ?? (int id, Map<String, dynamic> datos) async {},
);

RepositorioMenu _menu() => RepositorioMenu.prueba(
  categorias: () async => const <Categoria>[],
  productos: (int? categoriaId) async => const <Producto>[],
);

RepositorioCocina _cocina(
  List<Pedido> pedidos, {
  Future<void> Function(int id)? preparacion,
  Future<void> Function(int id)? listo,
  Future<void> Function(int id)? entregado,
}) => RepositorioCocina.prueba(
  listar: () async => pedidos,
  preparacion: preparacion ?? (int id) async {},
  listo: listo ?? (int id) async {},
  entregado: entregado ?? (int id) async {},
);

Widget _contenedor(Widget hijo) =>
    MaterialApp(theme: TemaCafeteria.tema(), home: hijo);

Widget _navegacion({required String rol, required VoidCallback alCerrar}) =>
    MaterialApp(
      theme: TemaCafeteria.tema(),
      home: NavegacionPrincipal(
        carrito: Carrito(),
        avisos: Avisos(),
        repositorioAutenticacion: RepositorioAutenticacion.prueba(
          login: (String correo, String contrasena) async =>
              <String, dynamic>{},
          registro: (String nombre, String correo, String contrasena) async =>
              <String, dynamic>{},
          perfil: () async => <String, dynamic>{},
        ),
        repositorioMenu: RepositorioMenu.prueba(
          categorias: () async => const <Categoria>[],
          productos: (int? categoriaId) async => const <Producto>[],
        ),
        repositorioPedidos: _pedidos(lista: const <Pedido>[]),
        repositorioAdministracion: _administracion(),
        repositorioAsistenteIa: _asistenteIa(),
        repositorioCaja: _caja(),
        repositorioCocina: _cocina(const <Pedido>[]),
        alCerrarSesion: alCerrar,
      ),
    );

void main() {
  setUp(() => Sesion.cerrar());
  tearDown(() => Sesion.cerrar());

  testWidgets('administración muestra catálogos y usuarios reales', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracion(
          repositorio: _administracion(),
          repositorioAsistenteIa: _asistenteIa(),
          alCerrarSesion: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Administraci'), findsWidgets);
    expect(find.textContaining('Administra'), findsWidgets);
    expect(find.byType(PestanasAzules), findsOneWidget);
    expect(find.text('Bebidas'), findsWidgets);
    expect(find.text('Activa'), findsOneWidget);

    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    expect(find.text('Latte'), findsOneWidget);

    await tester.tap(find.text('Usuarios'));
    await tester.pumpAndSettle();
    expect(find.text('admin@itsh.edu.mx'), findsOneWidget);

    await tester.tap(find.text('Asistente IA'));
    await tester.pumpAndSettle();
    expect(find.text('Asistente IA de negocio'), findsOneWidget);
  });

  testWidgets('asistente IA muestra resumen y responde en chat', (
    WidgetTester tester,
  ) async {
    final asistente = RepositorioAsistenteIa.prueba(
      resumen: () async => const ResumenIa(
        fechaInicio: '2026-11-01',
        fechaFin: '2026-11-30',
        zonaHoraria: 'America/Mexico_City',
        pedidosConsideradosVenta: 8,
        totalVentas: 560,
        ticketPromedio: 70,
        pedidosCancelados: 2,
        montoCancelado: 90,
        pedidosPendientes: 1,
        topProductos: <ProductoVendidoIa>[],
        horasPico: <HoraPicoIa>[],
        nota: 'Resumen de prueba',
      ),
      chat: (String mensaje, List<MensajeChatIa> historial) async =>
          const RespuestaChatIa(
            respuesta: 'Vendiste 8 pedidos.',
            resumenContexto: null,
            generadoEn: '2026-11-30T12:00:00',
          ),
    );

    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracionInicio(
          repositorio: _administracion(
            resumen: () async => const ResumenAdministracion(
              usuarios: 4,
              productos: 10,
              menuDelDia: 3,
              pedidosArchivados: 2,
            ),
          ),
          repositorioAsistenteIa: asistente,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asistente IA de negocio'), findsOneWidget);
    expect(find.text(r'$560.00'), findsWidgets);

    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '¿Cómo van las ventas?');
    await tester.ensureVisible(find.text('Enviar'));
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(find.text('Vendiste 8 pedidos.'), findsOneWidget);
  });

  testWidgets('asistente IA muestra error controlado del chat', (
    WidgetTester tester,
  ) async {
    final asistente = RepositorioAsistenteIa.prueba(
      resumen: () async => const ResumenIa(
        fechaInicio: '2026-11-01',
        fechaFin: '2026-11-30',
        zonaHoraria: 'America/Mexico_City',
        pedidosConsideradosVenta: 0,
        totalVentas: 0,
        ticketPromedio: 0,
        pedidosCancelados: 0,
        montoCancelado: 0,
        pedidosPendientes: 0,
        topProductos: <ProductoVendidoIa>[],
        horasPico: <HoraPicoIa>[],
        nota: '',
      ),
      chat: (String mensaje, List<MensajeChatIa> historial) async {
        throw Exception('Falla IA');
      },
    );

    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracion(
          repositorio: _administracion(),
          repositorioAsistenteIa: asistente,
          alCerrarSesion: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asistente IA'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'hola');
    await tester.ensureVisible(find.text('Enviar'));
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo enviar el mensaje.'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('caja muestra corte real y acciones operativas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(),
          repositorioPedidos: _pedidos(
            lista: <Pedido>[_pedido(estado: 'PENDIENTE')],
          ),
          repositorioMenu: _menu(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Caja'), findsOneWidget);
    expect(find.text('Capturar'), findsOneWidget);
    expect(find.text('Cobrar'), findsOneWidget);
    expect(find.text('Corte'), findsOneWidget);
    expect(find.text('Registrar y cobrar'), findsOneWidget);

    await tester.tap(find.text('Cobrar'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Cobrar'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Cancelar'), findsOneWidget);

    await tester.tap(find.text('Corte'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Total cobrado'), findsOneWidget);
    expect(find.textContaining('2 pago(s)'), findsWidgets);
    expect(find.text('Efectivo'), findsOneWidget);
  });

  testWidgets('cocina marca retraso y muestra transiciones secuenciales', (
    WidgetTester tester,
  ) async {
    final ahora = DateTime.now();
    final pedidos = <Pedido>[
      _pedido(
        estado: 'PAGADO',
        fechaHoraEntrega: ahora.subtract(const Duration(minutes: 5)),
        creadoEn: ahora.subtract(const Duration(minutes: 20)),
      ),
      _pedido(
        id: 8,
        estado: 'EN_PREPARACION',
        fechaHoraEntrega: ahora.add(const Duration(minutes: 15)),
        creadoEn: ahora.subtract(const Duration(minutes: 10)),
      ),
    ];
    await tester.pumpWidget(
      _contenedor(
        PantallaCocina(
          repositorio: _cocina(pedidos),
          repositorioPedidos: _pedidos(lista: const <Pedido>[]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tablero de cocina'), findsOneWidget);
    expect(find.textContaining('Retrasado'), findsWidgets);
    expect(find.text('Iniciar preparación'), findsOneWidget);
    expect(find.text('Terminado'), findsOneWidget);
  });

  testWidgets('entregas solo muestra pedidos listos y entregados', (
    WidgetTester tester,
  ) async {
    final pedidos = <Pedido>[
      _pedido(estado: 'LISTO'),
      _pedido(estado: 'ENTREGADO'),
    ];
    await tester.pumpWidget(
      _contenedor(
        PantallaEntregas(
          repositorio: _pedidos(lista: pedidos),
          repositorioCaja: _caja(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Entregas'), findsOneWidget);
    expect(find.textContaining('#7'), findsOneWidget);
    expect(find.text('Marcar entregado'), findsOneWidget);
  });

  testWidgets('cerrar sesión desde encabezado limpia la sesión', (
    WidgetTester tester,
  ) async {
    Sesion.iniciar(
      token: 'token-de-prueba',
      usuario: const Usuario(
        id: 1,
        nombre: 'Admin',
        correo: 'admin@itsh.edu.mx',
        rol: 'ADMIN',
        activo: true,
      ),
    );
    var cerrada = false;
    await tester.pumpWidget(
      _navegacion(
        rol: ExperienciasPorRol.administrador,
        alCerrar: () {
          Sesion.cerrar();
          cerrada = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Cerrar sesión'), findsOneWidget);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(cerrada, isTrue);
    expect(Sesion.autenticado, isFalse);
  });

  testWidgets('roles operativos no ven repetir pedido', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaMisPedidos(
          repositorio: _pedidos(lista: <Pedido>[_pedido(estado: 'ENTREGADO')]),
          alSeguir: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Repetir pedido'), findsNothing);
  });

  testWidgets('administración crea y desactiva categorías reales', (
    WidgetTester tester,
  ) async {
    Map<String, dynamic>? datosCreados;
    int? idDesactivado;
    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracion(
          repositorioAsistenteIa: _asistenteIa(),
          repositorio: _administracion(
            crearCategoria: (String nombre) async {
              datosCreados = <String, dynamic>{'nombre': nombre};
            },
            desactivarCategoria: (int id) async => idDesactivado = id,
          ),
          alCerrarSesion: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nueva categoría'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Postres');
    await tester.tap(find.widgetWithText(FilledButton, 'Crear categoría'));
    await tester.pumpAndSettle();

    expect(datosCreados, <String, dynamic>{'nombre': 'Postres'});

    await tester.tap(find.text('Desactivar'));
    await tester.pumpAndSettle();
    expect(idDesactivado, 1);
  });

  testWidgets('administración elimina catálogos tras confirmación', (
    WidgetTester tester,
  ) async {
    final eliminados = <String>[];
    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracion(
          repositorioAsistenteIa: _asistenteIa(),
          repositorio: _administracion(
            eliminarCategoria: (int id) async =>
                eliminados.add('categoria:$id'),
            eliminarProducto: (int id) async => eliminados.add('producto:$id'),
          ),
          alCerrarSesion: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '¿Eliminar "Bebidas" de forma permanente? Esta acción no se puede deshacer.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(eliminados, <String>['categoria:1']);

    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(eliminados, <String>['categoria:1', 'producto:1']);
  });

  testWidgets('administración oculta eliminación en cuentas protegidas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracion(
          repositorioAsistenteIa: _asistenteIa(),
          repositorio: _administracion(
            usuarios: <Usuario>[
              Usuario(
                id: 1,
                nombre: 'Admin',
                correo: 'admin@cafeitsh.mx',
                rol: 'ADMIN',
                activo: true,
              ),
              Usuario(
                id: 2,
                nombre: 'Caja temporal',
                correo: 'caja.temporal@cafeitsh.mx',
                rol: 'CAJA',
                activo: true,
              ),
            ],
          ),
          alCerrarSesion: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usuarios'));
    await tester.pumpAndSettle();

    expect(find.text('admin@cafeitsh.mx'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Eliminar'), findsOneWidget);
  });

  testWidgets('caja registra pago real con método y referencia', (
    WidgetTester tester,
  ) async {
    int? idPagado;
    Map<String, dynamic>? datosPago;
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(
            pagar: (int id, Map<String, dynamic> datos) async {
              idPagado = id;
              datosPago = datos;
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
    await tester.enterText(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          )
          .first,
      'TR-001',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar pago'));
    await tester.pumpAndSettle();

    expect(idPagado, 7);
    expect(datosPago, <String, dynamic>{
      'metodoPago': 'EFECTIVO',
      'referencia': 'TR-001',
    });
  });

  testWidgets('caja cancela pedido con motivo y reembolso', (
    WidgetTester tester,
  ) async {
    Map<String, dynamic>? datosCancelados;
    await tester.pumpWidget(
      _contenedor(
        PantallaCaja(
          repositorio: _caja(
            cancelar: (int id, Map<String, dynamic> datos) async {
              datosCancelados = datos;
            },
          ),
          repositorioPedidos: _pedidos(
            lista: <Pedido>[_pedido(estado: 'PAGADO')],
          ),
          repositorioMenu: _menu(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cobrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          )
          .first,
      'Pedido duplicado',
    );
    await tester.tap(find.text('Requiere reembolso'));
    await tester.tap(
      find.widgetWithText(FilledButton, 'Confirmar cancelación'),
    );
    await tester.pumpAndSettle();

    expect(datosCancelados, isNotNull);
    expect(datosCancelados!['motivoCancelacion'], 'Pedido duplicado');
    expect(datosCancelados!['requiereReembolso'], isTrue);
  });

  testWidgets('cocina ejecuta transición a en preparación', (
    WidgetTester tester,
  ) async {
    int? idPreparado;
    await tester.pumpWidget(
      _contenedor(
        PantallaCocina(
          repositorio: _cocina(<Pedido>[
            _pedido(estado: 'PAGADO'),
          ], preparacion: (int id) async => idPreparado = id),
          repositorioPedidos: _pedidos(lista: const <Pedido>[]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar preparación'));
    await tester.pumpAndSettle();

    expect(idPreparado, 7);
  });

  testWidgets('cocina Terminado ejecuta marcar listo', (
    WidgetTester tester,
  ) async {
    int? idListo;
    await tester.pumpWidget(
      _contenedor(
        PantallaCocina(
          repositorio: _cocina(<Pedido>[
            _pedido(estado: 'EN_PREPARACION'),
          ], listo: (int id) async => idListo = id),
          repositorioPedidos: _pedidos(lista: const <Pedido>[]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terminado'));
    await tester.pumpAndSettle();

    expect(idListo, 7);
  });

  testWidgets('entregas marca como entregado desde caja', (
    WidgetTester tester,
  ) async {
    int? idEntregado;
    await tester.pumpWidget(
      _contenedor(
        PantallaEntregas(
          repositorio: _pedidos(lista: <Pedido>[_pedido(estado: 'LISTO')]),
          repositorioCaja: _caja(entregado: (int id) async => idEntregado = id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Marcar entregado'));
    await tester.pumpAndSettle();

    // La entrega es irreversible y la spec 009 pide confirmación previa.
    await tester.tap(find.text('Entregar'));
    await tester.pumpAndSettle();

    expect(idEntregado, 7);
  });

  testWidgets('cliente cancela su pedido pendiente', (
    WidgetTester tester,
  ) async {
    Map<String, dynamic>? datosCancelados;
    await tester.pumpWidget(
      _contenedor(
        PantallaMisPedidos(
          repositorio: _pedidos(
            lista: <Pedido>[_pedido(estado: 'PENDIENTE')],
            cancelar: (int id, Map<String, dynamic> datos) async {
              datosCancelados = datos;
            },
          ),
          alSeguir: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar pedido'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Ya no lo necesito');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Confirmar cancelación'),
    );
    await tester.pumpAndSettle();

    expect(datosCancelados, <String, dynamic>{
      'motivoCancelacion': 'Ya no lo necesito',
    });
    expect(find.text('Registrar pago'), findsNothing);
  });
}
