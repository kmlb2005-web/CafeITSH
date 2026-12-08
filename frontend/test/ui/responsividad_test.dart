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
import 'package:cafeitsh_app/modelos/respuesta_chat_ia.dart';
import 'package:cafeitsh_app/modelos/resumen_ia.dart';
import 'package:cafeitsh_app/modelos/usuario.dart';
import 'package:cafeitsh_app/repositorios/repositorio_asistente_ia.dart';
import 'package:cafeitsh_app/repositorios/repositorio_administracion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_autenticacion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_cocina.dart';
import 'package:cafeitsh_app/repositorios/repositorio_menu.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/navegacion_principal.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_detalle_producto.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/iconos_cafeteria.dart';
import 'package:cafeitsh_app/ui/widgets/tarjeta_producto.dart';

// ---------------------------------------------------------------------------
// Dobletes de prueba (mismo patrón que rediseno_test)
// ---------------------------------------------------------------------------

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
  categorias: () async => const <Categoria>[
    Categoria(id: 1, nombre: 'Bebidas'),
  ],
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
      DesglosePago(metodoPago: 'EFECTIVO', cantidad: 1, monto: 90),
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

void _tamano(WidgetTester tester, double ancho, double alto) {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void _sesion(String rol) {
  Sesion.iniciar(
    token: 'token-de-prueba',
    usuario: Usuario(
      id: 1,
      nombre: 'Prueba',
      correo: 'prueba@itsh.edu.mx',
      rol: rol,
      activo: true,
    ),
  );
}

Widget _navegacion() => MaterialApp(
  theme: TemaCafeteria.tema(),
  home: NavegacionPrincipal(
    carrito: Carrito(),
    avisos: Avisos(),
    repositorioAutenticacion: _autenticacion('CLIENTE'),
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

  group('interfaz del cliente responsiva (HU-01, HU-02)', () {
    for (final double ancho in <double>[360, 430, 1200]) {
      testWidgets('menú sin desbordes a $ancho px', (
        WidgetTester tester,
      ) async {
        _tamano(tester, ancho, 900);
        _sesion('CLIENTE');

        await tester.pumpWidget(_navegacion());
        await tester.pumpAndSettle();

        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(TarjetaProducto), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('en ventana ancha el contenido queda centrado y acotado', (
      WidgetTester tester,
    ) async {
      _tamano(tester, 1200, 900);
      _sesion('CLIENTE');

      await tester.pumpWidget(_navegacion());
      await tester.pumpAndSettle();

      final Size anchoTarjeta = tester.getSize(
        find.byType(TarjetaProducto).first,
      );
      final Offset inicioTarjeta = tester.getTopLeft(
        find.byType(TarjetaProducto).first,
      );

      // Columna centrada de máximo 480 px (spec 011).
      expect(anchoTarjeta.width, lessThanOrEqualTo(480));
      expect(
        inicioTarjeta.dx,
        moreOrLessEquals((1200 - anchoTarjeta.width) / 2, epsilon: 8),
      );
      expect(tester.takeException(), isNull);
    });

    for (final double ancho in <double>[360, 1200]) {
      testWidgets('detalle de producto con imagen a $ancho px', (
        WidgetTester tester,
      ) async {
        _tamano(tester, ancho, 900);
        await tester.pumpWidget(
          MaterialApp(
            theme: TemaCafeteria.tema(),
            home: PantallaDetalleProducto(
              producto: const Producto(
                id: 1,
                nombre: 'Latte',
                descripcion: 'Espresso con leche',
                precio: 45,
                disponible: true,
                categoria: 'Bebidas',
                imagen: 'latte.png',
              ),
              carrito: Carrito(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('paneles internos responsivos (HU-05)', () {
    for (final double ancho in <double>[600, 900, 1200, 1440]) {
      testWidgets('administración a $ancho px sin desbordes', (
        WidgetTester tester,
      ) async {
        _tamano(tester, ancho, 900);
        _sesion('ADMIN');

        await tester.pumpWidget(_navegacion());
        await tester.pumpAndSettle();

        // El rail de escritorio (spec 011) y la navegación por pestañas.
        expect(find.byType(NavigationRail), findsOneWidget);

        await tester.tap(find.byIcon(IconosCafeteria.administracion).first);
        await tester.pumpAndSettle();

        expect(find.text('Productos'), findsOneWidget);
        await tester.tap(find.text('Productos'));
        await tester.pumpAndSettle();

        expect(find.text('Latte'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
