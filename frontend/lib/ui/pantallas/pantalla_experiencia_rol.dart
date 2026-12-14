import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../modelos/producto.dart';
import '../../repositorios/repositorio_menu.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../navegacion/experiencias_por_rol.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaExperienciaRol extends StatefulWidget {
  final String rol;
  final String destino;
  final RepositorioMenu repositorioMenu;
  final RepositorioPedidos repositorioPedidos;
  final VoidCallback? alCerrarSesion;
  final ValueChanged<String>? alNavegar;

  const PantallaExperienciaRol({
    super.key,
    required this.rol,
    required this.destino,
    required this.repositorioMenu,
    required this.repositorioPedidos,
    this.alCerrarSesion,
    this.alNavegar,
  });

  @override
  State<PantallaExperienciaRol> createState() => _PantallaExperienciaRolState();
}

class _PantallaExperienciaRolState extends State<PantallaExperienciaRol> {
  bool _cargando = false;
  String? _error;
  List<Producto> _productos = const <Producto>[];
  List<Pedido> _pedidos = const <Pedido>[];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(PantallaExperienciaRol anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.destino != widget.destino || anterior.rol != widget.rol) {
      _cargar();
    }
  }

  Future<void> _cargar() async {
    final necesitaProductos =
        widget.destino == 'administracion' ||
        (widget.rol == ExperienciasPorRol.caja && widget.destino == 'caja');
    final necesitaPedidos =
        widget.destino == 'entregas' ||
        (widget.rol == ExperienciasPorRol.cocina &&
            widget.destino == 'tablero');
    if (!necesitaProductos && !necesitaPedidos) return;

    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final resultados = await Future.wait<dynamic>(<Future<dynamic>>[
        if (necesitaProductos) widget.repositorioMenu.listarProductos(),
        if (necesitaPedidos) widget.repositorioPedidos.listarPedidos(),
      ]);
      var indice = 0;
      final productos = necesitaProductos
          ? (resultados[indice++] as List<Producto>)
          : <Producto>[];
      final pedidos = necesitaPedidos
          ? (resultados[indice++] as List<Pedido>)
          : <Pedido>[];
      if (!mounted) return;
      setState(() {
        _productos = productos;
        _pedidos = pedidos;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = mensajeDeError(
          error,
          'No se pudo cargar la información del panel.',
        );
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        EncabezadoPantalla(
          titulo: _tituloDestino(),
          subtitulo:
              'Cafetería ITSH · Vista de '
              '${ExperienciasPorRol.normalizar(widget.rol)}',
          ilustracion: _ilustracionDestino(),
          redondearInferior: true,
          acciones: <Widget>[
            if (widget.alCerrarSesion != null)
              IconButton(
                onPressed: widget.alCerrarSesion,
                icon: const Icon(IconosCafeteria.cerrarSesion),
                tooltip: 'Cerrar sesión',
              ),
          ],
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final ancho = constraints.maxWidth;
              final padding = ancho < 600 ? 16.0 : 28.0;
              final columnas = ancho >= 1100
                  ? 3
                  : ancho >= 760
                  ? 2
                  : 1;
              final Widget lista = ListView(
                padding: EdgeInsets.all(padding),
                children: <Widget>[
                  PanelEstado(
                    cargando: _cargando,
                    error: _error,
                    mensajeVacio: '',
                    alReintentar: _error == null ? null : _cargar,
                    child: _contenido(columnas),
                  ),
                ],
              );
              if (widget.destino == 'inicio') return lista;
              return RefreshIndicator(onRefresh: _cargar, child: lista);
            },
          ),
        ),
      ],
    );
  }

  ModuloIlustracion _ilustracionDestino() {
    switch (widget.destino) {
      case 'administracion':
        return ModuloIlustracion.administracion;
      case 'caja':
        return ModuloIlustracion.caja;
      case 'entregas':
        return ModuloIlustracion.entregas;
      case 'tablero':
        return ModuloIlustracion.cocina;
      default:
        switch (ExperienciasPorRol.normalizar(widget.rol)) {
          case ExperienciasPorRol.administrador:
            return ModuloIlustracion.administracion;
          case ExperienciasPorRol.caja:
            return ModuloIlustracion.caja;
          case ExperienciasPorRol.cocina:
            return ModuloIlustracion.cocina;
          default:
            return ModuloIlustracion.inicio;
        }
    }
  }

  String _tituloDestino() {
    switch (widget.destino) {
      case 'administracion':
        return 'Administración';
      case 'caja':
        return 'Operación de caja';
      case 'entregas':
        return 'Entregas';
      case 'tablero':
        return 'Tablero de cocina';
      default:
        return ExperienciasPorRol.titulo(widget.rol);
    }
  }

  Widget _contenido(int columnas) {
    switch (widget.destino) {
      case 'administracion':
        return _cuadricula(_tarjetasAdministracion(), columnas);
      case 'caja':
        return _contenidoCaja(columnas);
      case 'entregas':
        return _listaPedidos(<String>{'LISTO', 'ENTREGADO'}, columnas);
      case 'tablero':
        return _listaPedidos(<String>{'PAGADO', 'EN_PREPARACION'}, columnas);
      default:
        return _cuadricula(_tarjetasInicio(), columnas);
    }
  }

  List<Widget> _tarjetasInicio() {
    VoidCallback? irA(String destino) =>
        widget.alNavegar == null ? null : () => widget.alNavegar!(destino);
    switch (ExperienciasPorRol.normalizar(widget.rol)) {
      case ExperienciasPorRol.administrador:
        return <Widget>[
          TarjetaCafeteria(
            titulo: 'Usuarios y roles',
            subtitulo: 'Alta, edición y desactivación en Administrar',
            icono: IconosCafeteria.usuarios,
            alTocar: irA('administracion'),
          ),
          TarjetaCafeteria(
            titulo: 'Menú de la cafetería',
            subtitulo: 'Administra categorías y productos',
            icono: IconosCafeteria.producto,
            alTocar: irA('administracion'),
          ),
          TarjetaCafeteria(
            titulo: 'Pedidos',
            subtitulo: 'Revisa la operación del día',
            icono: IconosCafeteria.pedidos,
            alTocar: irA('pedidos'),
          ),
        ];
      case ExperienciasPorRol.caja:
        return <Widget>[
          TarjetaCafeteria(
            titulo: 'Cobro en caja',
            subtitulo: 'Registra pagos en la sección Caja',
            icono: IconosCafeteria.caja,
            alTocar: irA('caja'),
          ),
          TarjetaCafeteria(
            titulo: 'Pedidos listos',
            subtitulo: 'Entrega pedidos desde la sección Entregas',
            icono: IconosCafeteria.listo,
            alTocar: irA('entregas'),
          ),
          TarjetaCafeteria(
            titulo: 'Corte del día',
            subtitulo: 'Consulta totales y métodos de pago',
            icono: IconosCafeteria.pago,
            alTocar: irA('caja'),
          ),
        ];
      default:
        return <Widget>[
          TarjetaCafeteria(
            titulo: 'Pedidos pagados',
            subtitulo: 'Inicia la preparación desde el Tablero',
            icono: IconosCafeteria.cocina,
            alTocar: irA('tablero'),
          ),
          TarjetaCafeteria(
            titulo: 'En preparación',
            subtitulo: 'Marca listo y entrega desde el Tablero',
            icono: IconosCafeteria.reloj,
            alTocar: irA('tablero'),
          ),
          TarjetaCafeteria(
            titulo: 'Pedidos retrasados',
            subtitulo: 'Revisa el indicador de tiempo del tablero',
            icono: IconosCafeteria.pedidos,
            alTocar: irA('tablero'),
          ),
        ];
    }
  }

  List<Widget> _tarjetasAdministracion() {
    return <Widget>[
      const TarjetaCafeteria(
        titulo: 'Gestionar usuarios',
        subtitulo: 'Alta, edición y desactivación desde Administrar',
        icono: IconosCafeteria.usuarios,
      ),
      const TarjetaCafeteria(
        titulo: 'Catálogo de productos',
        subtitulo: 'Alta, edición y desactivación desde Administrar',
        icono: IconosCafeteria.calendario,
      ),
      ..._productos.map(
        (Producto producto) => TarjetaCafeteria(
          titulo: producto.nombre,
          subtitulo:
              '${producto.categoria} · ${Formato.dinero(producto.precio)} · '
              '${producto.disponible ? 'Disponible' : 'No disponible'}',
          icono: IconosCafeteria.producto,
        ),
      ),
    ];
  }

  Widget _contenidoCaja(int columnas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: TemaCafeteria.acento,
            borderRadius: BorderRadius.circular(TemaCafeteria.radioTarjeta),
          ),
          child: Row(
            children: const <Widget>[
              Icon(
                IconosCafeteria.pago,
                color: TemaCafeteria.naranja,
                size: 32,
              ),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Registra cobros en efectivo o transferencia y consulta '
                  'el corte del día desde la sección Caja.',
                  style: TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _cuadricula(const <Widget>[
          TarjetaCafeteria(
            titulo: '1. Capturar pedido',
            subtitulo: 'Folio y productos del cliente',
            icono: IconosCafeteria.pedidos,
          ),
          TarjetaCafeteria(
            titulo: '2. Confirmar cobro',
            subtitulo: 'Efectivo en caja',
            icono: IconosCafeteria.caja,
          ),
          TarjetaCafeteria(
            titulo: '3. Registrar cobro',
            subtitulo: 'Efectivo o transferencia desde Caja',
            icono: IconosCafeteria.pago,
          ),
        ], columnas),
        const SizedBox(height: 8),
        _listaProductosCaja(columnas),
      ],
    );
  }

  Widget _listaProductosCaja(int columnas) {
    if (_productos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'No hay productos para mostrar.',
          style: TextStyle(color: TemaCafeteria.textoSuave),
        ),
      );
    }
    return _cuadricula(
      _productos
          .map(
            (Producto producto) => TarjetaCafeteria(
              titulo: producto.nombre,
              subtitulo: Formato.dinero(producto.precio),
              icono: IconosCafeteria.producto,
            ),
          )
          .toList(),
      columnas,
    );
  }

  Widget _listaPedidos(Set<String> estados, int columnas) {
    final pedidos = _pedidos
        .where((Pedido pedido) => estados.contains(pedido.estado))
        .toList();
    if (pedidos.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay pedidos en este momento.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TemaCafeteria.textoSuave),
          ),
        ),
      );
    }
    return _cuadricula(
      pedidos
          .map(
            (Pedido pedido) => TarjetaCafeteria(
              titulo:
                  '${pedido.folio} · ${pedido.clienteNombre.isEmpty ? 'Cliente' : pedido.clienteNombre}',
              subtitulo:
                  '${pedido.estadoVisible} · ${Formato.dinero(pedido.total)}',
              icono: pedido.estado == 'LISTO'
                  ? IconosCafeteria.listo
                  : IconosCafeteria.reloj,
            ),
          )
          .toList(),
      columnas,
    );
  }

  Widget _cuadricula(List<Widget> tarjetas, int columnas) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: tarjetas
          .map(
            (Widget tarjeta) =>
                SizedBox(width: _anchoTarjeta(columnas), child: tarjeta),
          )
          .toList(),
    );
  }

  double _anchoTarjeta(int columnas) {
    final anchoTotal = MediaQuery.sizeOf(context).width;
    final padding = anchoTotal < 600 ? 32.0 : 56.0;
    final disponible = anchoTotal - padding;
    return (disponible - (12 * (columnas - 1))) / columnas;
  }
}
