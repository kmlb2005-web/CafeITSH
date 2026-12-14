import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/modelos/categoria_admin.dart';
import 'package:cafeitsh_app/modelos/corte_caja.dart';
import 'package:cafeitsh_app/modelos/mensaje_chat_ia.dart';
import 'package:cafeitsh_app/modelos/pedido.dart';
import 'package:cafeitsh_app/modelos/producto_admin.dart';
import 'package:cafeitsh_app/modelos/resumen_ia.dart';
import 'package:cafeitsh_app/modelos/respuesta_chat_ia.dart';
import 'package:cafeitsh_app/modelos/usuario.dart';
import 'package:cafeitsh_app/repositorios/repositorio_administracion.dart';
import 'package:cafeitsh_app/repositorios/repositorio_asistente_ia.dart';
import 'package:cafeitsh_app/repositorios/repositorio_caja.dart';
import 'package:cafeitsh_app/repositorios/repositorio_pedidos.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_administracion.dart';
import 'package:cafeitsh_app/ui/pantallas/pantalla_entregas.dart';
import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/encabezado_pantalla.dart';
import 'package:cafeitsh_app/ui/widgets/pestanas_pastilla.dart';

/// Pruebas de la unificación de pestañas tipo pastilla (spec 022).
Widget _contenedor(Widget hijo) =>
    MaterialApp(theme: TemaCafeteria.tema(), home: hijo);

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
  chat: (String mensaje, List<MensajeChatIa> historial) async =>
      const RespuestaChatIa(
        respuesta: 'ok',
        resumenContexto: null,
        generadoEn: '2026-12-14T12:00:00',
      ),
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

RepositorioPedidos _pedidos() => RepositorioPedidos.prueba(
  crear: (Map<String, dynamic> _) async => throw UnimplementedError(),
  listar: () async => const <Pedido>[],
  obtener: (int id) async => throw UnimplementedError(),
  cancelar: (int id, Map<String, dynamic> datos) async {},
);

RepositorioCaja _caja() => RepositorioCaja.prueba(
  corte: (String? fecha) async => const CorteCaja(
    fecha: '2026-12-14',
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

BoxDecoration _decoracionEncabezado(WidgetTester tester) {
  final contenedor = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(EncabezadoPantalla),
          matching: find.byType(Container),
        )
        .first,
  );
  return contenedor.decoration! as BoxDecoration;
}

/// Material de la pastilla que contiene el texto indicado.
Material _pastillaDe(WidgetTester tester, String texto) {
  return tester.widget<Material>(
    find.ancestor(of: find.text(texto), matching: find.byType(Material)).first,
  );
}

void main() {
  testWidgets('administración muestra sus pestañas como pastillas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracion(
          repositorio: _administracion(),
          repositorioAsistenteIa: _asistenteIa(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PestanasPastilla), findsOneWidget);
    // Sin TabBar de texto: la presentación es la de «Pedidos archivados».
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Categorías'), findsOneWidget);
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Usuarios'), findsOneWidget);
    expect(find.text('Asistente IA'), findsOneWidget);
  });

  testWidgets('tocar una pastilla cambia la pestaña activa', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaAdministracion(
          repositorio: _administracion(),
          repositorioAsistenteIa: _asistenteIa(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_pastillaDe(tester, 'Categorías').color, TemaCafeteria.blanco);
    expect(_pastillaDe(tester, 'Usuarios').color, Colors.transparent);

    await tester.tap(find.text('Usuarios'));
    await tester.pumpAndSettle();

    expect(_pastillaDe(tester, 'Categorías').color, Colors.transparent);
    expect(_pastillaDe(tester, 'Usuarios').color, TemaCafeteria.blanco);
    // El contenido de la pestaña elegida queda a la vista.
    expect(find.text('Nuevo usuario'), findsOneWidget);
  });

  testWidgets('entregas cierra el banner con esquinas redondeadas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        PantallaEntregas(repositorio: _pedidos(), repositorioCaja: _caja()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(EncabezadoPantalla), findsOneWidget);
    expect(
      _decoracionEncabezado(tester).borderRadius,
      const BorderRadius.vertical(
        bottom: Radius.circular(TemaCafeteria.radioTarjeta),
      ),
    );
  });

  testWidgets('un encabezado sin redondear conserva las esquinas rectas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _contenedor(
        const Scaffold(
          body: EncabezadoPantalla(
            titulo: 'Clientes',
            ilustracion: ModuloIlustracion.pedidos,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_decoracionEncabezado(tester).borderRadius, isNull);
  });
}
