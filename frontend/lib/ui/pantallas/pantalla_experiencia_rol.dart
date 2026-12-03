import 'package:flutter/material.dart';

import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../modelos/producto.dart';
import '../../repositorios/repositorio_menu.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../navegacion/experiencias_por_rol.dart';
import '../tema.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaExperienciaRol extends StatefulWidget {
  final String rol;
  final String destino;
  final RepositorioMenu repositorioMenu;
  final RepositorioPedidos repositorioPedidos;
  final VoidCallback? alCerrarSesion;

  const PantallaExperienciaRol({
    super.key,
    required this.rol,
    required this.destino,
    required this.repositorioMenu,
    required this.repositorioPedidos,
    this.alCerrarSesion,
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
        _error = 'No se pudo cargar la información del panel.';
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: double.infinity,
          color: TemaCafeteria.azulMarino,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: <Widget>[
                const Icon(Icons.coffee_rounded, color: TemaCafeteria.blanco),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Cafetería ITSH',
                    style: TextStyle(
                      color: TemaCafeteria.blanco,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (widget.alCerrarSesion != null)
                  IconButton(
                    onPressed: widget.alCerrarSesion,
                    icon: const Icon(IconosCafeteria.cerrarSesion),
                    color: TemaCafeteria.blanco,
                    tooltip: 'Cerrar sesión',
                  ),
              ],
            ),
          ),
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
              return RefreshIndicator(
                onRefresh: _cargar,
                child: ListView(
                  padding: EdgeInsets.all(padding),
                  children: <Widget>[
                    _encabezado(ancho),
                    const SizedBox(height: 20),
                    PanelEstado(
                      cargando: _cargando,
                      error: _error,
                      mensajeVacio: '',
                      child: _contenido(columnas),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _encabezado(double ancho) {
    final rol = ExperienciasPorRol.normalizar(widget.rol);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _tituloDestino(),
                style: TextStyle(
                  color: TemaCafeteria.azulMarino,
                  fontSize: ancho < 600 ? 22 : 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Vista de $rol',
                style: const TextStyle(color: TemaCafeteria.textoSuave),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Chip(
          avatar: const Icon(
            IconosCafeteria.usuarios,
            size: 18,
            color: TemaCafeteria.azulMarino,
          ),
          label: Text(rol),
        ),
      ],
    );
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
    switch (ExperienciasPorRol.normalizar(widget.rol)) {
      case ExperienciasPorRol.administrador:
        return <Widget>[
          const TarjetaCafeteria(
            titulo: 'Usuarios y roles',
            subtitulo: 'Alta, edición y desactivación en Administrar',
            icono: IconosCafeteria.usuarios,
          ),
          const TarjetaCafeteria(
            titulo: 'Menú de la cafetería',
            subtitulo: 'Administra categorías y productos',
            icono: IconosCafeteria.producto,
          ),
          const TarjetaCafeteria(
            titulo: 'Pedidos',
            subtitulo: 'Revisa la operación del día',
            icono: IconosCafeteria.pedidos,
          ),
        ];
      case ExperienciasPorRol.caja:
        return <Widget>[
          const TarjetaCafeteria(
            titulo: 'Cobro en caja',
            subtitulo: 'Registra pagos en la sección Caja',
            icono: IconosCafeteria.caja,
          ),
          const TarjetaCafeteria(
            titulo: 'Pedidos listos',
            subtitulo: 'Entrega pedidos desde la sección Entregas',
            icono: IconosCafeteria.listo,
          ),
          const TarjetaCafeteria(
            titulo: 'Corte del día',
            subtitulo: 'Consulta totales y métodos de pago',
            icono: IconosCafeteria.pago,
          ),
        ];
      default:
        return <Widget>[
          const TarjetaCafeteria(
            titulo: 'Pedidos pagados',
            subtitulo: 'Inicia la preparación desde el Tablero',
            icono: IconosCafeteria.cocina,
          ),
          const TarjetaCafeteria(
            titulo: 'En preparación',
            subtitulo: 'Marca listo y entrega desde el Tablero',
            icono: IconosCafeteria.reloj,
          ),
          const TarjetaCafeteria(
            titulo: 'Pedidos retrasados',
            subtitulo: 'Revisa el indicador de tiempo del tablero',
            icono: IconosCafeteria.pedidos,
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
