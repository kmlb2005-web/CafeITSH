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
import 'package:cafeitsh_app/modelos/respuesta_chat_ia.dart';
import 'package:cafeitsh_app/modelos/resumen_ia.dart';
import 'package:cafeitsh_app/repositorios/repositorio_autenticacion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_cocina.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/navegacion/destino_navegacion.dart';
import 'package:cafeitsh_app/ui/navegacion/experiencias_por_rol.dart';
import 'package:cafeitsh_app/ui/pantallas/navegacion_principal.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/iconos_cafeteria.dart';

Map<String, dynamic> _respuestaUsuario(String rol) => <String, dynamic>{
  'token': 'token-de-prueba',
  'tipo': 'Bearer',
  'usuario': <String, dynamic>{
    'id': 1,
    'nombre': 'Prueba',
    'correo': 'prueba@itsh.edu.mx',
    'rol': rol,
    'activo': true,
  },
};

RepositorioAutenticacion _autenticacion(String rol) =>
    RepositorioAutenticacion.prueba(
      login: (String correo, String contrasena) async => _respuestaUsuario(rol),
      registro: (String nombre, String correo, String contrasena) async =>
          _respuestaUsuario(rol)['usuario'] as Map<String, dynamic>,
      perfil: () async =>
          _respuestaUsuario(rol)['usuario'] as Map<String, dynamic>,
    );

RepositorioMenu _menu() => RepositorioMenu.prueba(
  categorias: () async => const <Categoria>[],
  productos: (int? categoriaId) async => const <Producto>[
    Producto(
      id: 1,
      nombre: 'Latte',
      descripcion: 'Espresso con leche',
      precio: 45,
      disponible: true,
      categoria: 'Bebidas',
    ),
  ],
);

Pedido _pedido({required String estado}) => Pedido(
  id: 1,
  estado: estado,
  fechaHoraEntrega: null,
  metodoPagoPreferido: 'EFECTIVO_EN_CAJA',
  total: 45,
  clienteNombre: 'Vianey',
  items: const <ItemPedido>[],
  creadoEn: null,
);

RepositorioPedidos _pedidos() => RepositorioPedidos.prueba(
  crear: (Map<String, dynamic> solicitud) async => _pedido(estado: 'PENDIENTE'),
  listar: () async => <Pedido>[_pedido(estado: 'PAGADO')],
  obtener: (int id) async => _pedido(estado: 'PAGADO'),
  cancelar: (int id, Map<String, dynamic> datos) async {},
);

RepositorioAdministracion _administracion() => RepositorioAdministracion.prueba(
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
  usuarios: () async => const <Usuario>[
    Usuario(
      id: 1,
      nombre: 'Admin',
      correo: 'admin@itsh.edu.mx',
      rol: 'ADMIN',
      activo: true,
    ),
  ],
  crearCategoria: (String nombre) async {},
  actualizarCategoria: (int id, Map<String, dynamic> datos) async {},
  desactivarCategoria: (int id) async {},
  crearProducto: (Map<String, dynamic> datos) async => const ProductoAdmin(
    id: 1,
    nombre: 'Latte',
    descripcion: 'Espresso con leche',
    precio: 45,
    disponible: true,
    categoriaId: 1,
    categoriaNombre: 'Bebidas',
  ),
  actualizarProducto: (int id, Map<String, dynamic> datos) async {},
  desactivarProducto: (int id) async {},
  crearUsuario: (Map<String, dynamic> datos) async {},
  actualizarUsuario: (int id, Map<String, dynamic> datos) async {},
);

RepositorioAsistenteIa _asistenteIa() => RepositorioAsistenteIa.prueba(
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
  chat: (m, h) async => const RespuestaChatIa(
    respuesta: 'ok',
    resumenContexto: null,
    generadoEn: '2026-11-30T12:00:00',
  ),
);

RepositorioCaja _caja() => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-11-28',
    zonaHoraria: 'America/Mexico_City',
    totalCobrado: 90,
    cantidadPagos: 2,
    desglosePorMetodo: <DesglosePago>[
      DesglosePago(metodoPago: 'EFECTIVO', cantidad: 2, monto: 90),
    ],
    cancelados: CanceladosCorte(cantidad: 0, montoPagadoCancelado: 0),
  ),
  pagar: (int id, Map<String, dynamic> datos) async {},
  cancelar: (int id, Map<String, dynamic> datos) async {},
  entregado: (int id) async {},
);

RepositorioCocina _cocina() => RepositorioCocina.prueba(
  listar: () async => <Pedido>[_pedido(estado: 'PAGADO')],
  preparacion: (int id) async {},
  listo: (int id) async {},
  entregado: (int id) async {},
);

Widget _navegacion(String rol) => MaterialApp(
  theme: TemaCafeteria.tema(),
  home: NavegacionPrincipal(
    carrito: Carrito(),
    avisos: Avisos(),
    repositorioAutenticacion: _autenticacion(rol),
    repositorioMenu: _menu(),
    repositorioPedidos: _pedidos(),
    repositorioAdministracion: _administracion(),
    repositorioAsistenteIa: _asistenteIa(),
    repositorioCaja: _caja(),
    repositorioCocina: _cocina(),
    alCerrarSesion: () {},
  ),
);

void main() {
  setUp(() => Sesion.cerrar());
  tearDown(() => Sesion.cerrar());

  test('paleta del tema usa los colores aprobados', () {
    final tema = TemaCafeteria.tema();
    expect(tema.colorScheme.primary, TemaCafeteria.azulMarino);
    expect(tema.colorScheme.secondary, TemaCafeteria.naranja);
    expect(tema.scaffoldBackgroundColor, TemaCafeteria.fondo);
    expect(tema.cardTheme.color, TemaCafeteria.blanco);
    expect(TemaCafeteria.acento, const Color(0xFFFDF0E5));
    expect(TemaCafeteria.textoSuave, const Color(0xFF7A859A));
  });

  test('destinos por rol muestran panel diferenciado', () {
    final administrador = ExperienciasPorRol.destinos('ADMIN');
    final caja = ExperienciasPorRol.destinos('CAJA');
    final cocina = ExperienciasPorRol.destinos('COCINA');
    expect(
      administrador.map((DestinoNavegacion destino) => destino.etiqueta),
      contains('Administrar'),
    );
    expect(
      caja.map((DestinoNavegacion destino) => destino.etiqueta),
      containsAll(<String>['Caja', 'Entregas']),
    );
    expect(
      cocina.map((DestinoNavegacion destino) => destino.etiqueta),
      contains('Tablero'),
    );
  });

  testWidgets('administrador siempre ve navegación de escritorio', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    Sesion.iniciar(
      token: 'token-de-prueba',
      usuario: const Usuario(
        id: 1,
        nombre: 'Prueba',
        correo: 'admin@itsh.edu.mx',
        rol: 'ADMIN',
        activo: true,
      ),
    );

    await tester.pumpWidget(_navegacion('ADMIN'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Administrar'), findsOneWidget);
    expect(find.text('Panel de administración'), findsOneWidget);

    await tester.tap(find.byIcon(IconosCafeteria.administracion).first);
    await tester.pumpAndSettle();

    expect(find.text('Administración'), findsOneWidget);
    expect(find.text('Asistente IA'), findsWidgets);
    expect(
      find.text('Administra catálogos, usuarios y consulta el asistente IA.'),
      findsOneWidget,
    );
    expect(find.text('Bebidas'), findsOneWidget);

    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    expect(find.text('Latte'), findsOneWidget);
  });

  testWidgets('cocina en escritorio usa navegación lateral y tablero', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    Sesion.iniciar(
      token: 'token-de-prueba',
      usuario: const Usuario(
        id: 2,
        nombre: 'Prueba',
        correo: 'cocina@itsh.edu.mx',
        rol: 'COCINA',
        activo: true,
      ),
    );

    await tester.pumpWidget(_navegacion('COCINA'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Tablero de cocina'), findsOneWidget);
    expect(find.textContaining('#1'), findsOneWidget);
    expect(find.textContaining('Pagado'), findsOneWidget);
  });

  testWidgets('cliente siempre ve barra inferior aunque la ventana sea ancha', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    Sesion.iniciar(
      token: 'token-de-prueba',
      usuario: const Usuario(
        id: 3,
        nombre: 'Cliente',
        correo: 'cliente@itsh.edu.mx',
        rol: 'CLIENTE',
        activo: true,
      ),
    );

    await tester.pumpWidget(_navegacion('CLIENTE'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });
}
