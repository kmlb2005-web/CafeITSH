import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/formato.dart';
import '../../modelos/pedido.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/formularios_operativos.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';
import '../widgets/pestanas_azules.dart';
import '../widgets/tarjeta_cafeteria.dart';

/// Lista de pedidos del cliente o del archivo histórico del ADMIN
/// (spec 014: composición con encabezado ilustrado, pestañas tipo pastilla,
/// tarjetas horizontales y pie de conteo con paginación local).
class PantallaMisPedidos extends StatefulWidget {
  final RepositorioPedidos repositorio;
  final ValueChanged<Pedido>? alSeguir;
  final ValueChanged<Pedido>? alRepetir;
  final Future<List<Pedido>> Function()? cargarPedidos;
  final bool soloLectura;
  final String titulo;
  final String subtitulo;
  final int pestanaInicial;

  const PantallaMisPedidos({
    super.key,
    required this.repositorio,
    this.alSeguir,
    this.alRepetir,
    this.cargarPedidos,
    this.soloLectura = false,
    this.titulo = 'Mis pedidos',
    this.subtitulo = 'Consulta el estado de tus pedidos',
    this.pestanaInicial = 0,
  });

  @override
  State<PantallaMisPedidos> createState() => _PantallaMisPedidosState();
}

class _PantallaMisPedidosState extends State<PantallaMisPedidos>
    with SingleTickerProviderStateMixin {
  static const int _porPagina = 8;

  late final TabController _control;
  final List<int> _paginas = <int>[0, 0];
  List<Pedido> _pedidos = <Pedido>[];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _control = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.pestanaInicial,
    );
    _cargar();
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final pedidos = widget.cargarPedidos != null
          ? await widget.cargarPedidos!()
          : await widget.repositorio.listarPedidos(false);
      if (!mounted) return;
      setState(() {
        _pedidos = pedidos;
        _cargando = false;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = fallo.mensaje;
        _cargando = false;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = mensajeDeError(fallo, 'No se pudo cargar tus pedidos.');
        _cargando = false;
      });
    }
  }

  Future<void> _cancelar(Pedido pedido) async {
    await mostrarFormulario(
      context: context,
      titulo: 'Cancelar pedido',
      contenido: (VoidCallback cerrar) => FormularioCancelacionCliente(
        pedido: pedido,
        alCancelar: (Map<String, dynamic> datos) async {
          await widget.repositorio.cancelarPedido(pedido.id, datos);
          await _cargar();
          if (mounted) cerrar();
        },
      ),
    );
  }

  /// Detalle de solo lectura con los datos ya cargados del pedido: el archivo
  /// histórico no tiene endpoint de consulta por id (solo la lista), así que
  /// no se inventa una llamada al backend.
  Future<void> _verDetalle(Pedido pedido) {
    final Color colorEstado = _colorEstado(pedido.estado);
    const TextStyle suave = TextStyle(color: TemaCafeteria.textoSuave);
    return showDialog<void>(
      context: context,
      builder: (BuildContext contexto) => AlertDialog(
        title: Text('Pedido ${pedido.folio}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _etiquetaEstado(
                    pedido.estadoVisible,
                    colorEstado,
                    pedido.estado,
                  ),
                  Text(pedido.nombreVisible, style: suave),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Entrega: ${Formato.fechaHora(pedido.fechaHoraEntrega)}',
                style: suave,
              ),
              if (pedido.creadoEn != null)
                Text(
                  'Creado: ${Formato.fechaHora(pedido.creadoEn)}',
                  style: suave,
                ),
              const Divider(height: 20),
              if (pedido.items.isEmpty)
                const Text(
                  'Sin productos registrados en el pedido.',
                  style: suave,
                )
              else
                ...pedido.items.map(
                  (ItemPedido item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${item.cantidad}x ${item.nombreProducto}',
                            style: const TextStyle(
                              color: TemaCafeteria.azulMarino,
                            ),
                          ),
                        ),
                        Text(
                          Formato.dinero(item.subtotal),
                          style: const TextStyle(
                            color: TemaCafeteria.azulMarino,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const Divider(height: 20),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Total',
                      style: TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    Formato.dinero(pedido.total),
                    style: const TextStyle(
                      color: TemaCafeteria.naranja,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  List<Pedido> _filtrar(bool activos) {
    return _pedidos.where((pedido) {
      return activos ? pedido.estaActivo : !pedido.estaActivo;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints restricciones) {
          final bool compacto = restricciones.maxWidth < 600;
          final double margen = compacto ? 16 : 24;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              EncabezadoPantalla(
                titulo: widget.titulo,
                subtitulo: widget.subtitulo,
                ilustracion: ModuloIlustracion.pedidos,
              ),
              PestanasAzules(
                padding: EdgeInsets.fromLTRB(margen, 8, margen, 10),
                child: _pestanas(),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: PanelEstado(
                  cargando: _cargando,
                  error: _error,
                  mensajeVacio: '',
                  alReintentar: _error == null ? null : _cargar,
                  child: TabBarView(
                    controller: _control,
                    children: <Widget>[
                      _lista(_filtrar(true), true, 0, compacto),
                      _lista(_filtrar(false), false, 1, compacto),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _pestanas() {
    return AnimatedBuilder(
      animation: _control,
      builder: (BuildContext context, Widget? _) {
        return Wrap(
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            _pastilla('En curso', IconosCafeteria.reloj, 0),
            _pastilla('Historial', IconosCafeteria.pedidos, 1),
          ],
        );
      },
    );
  }

  Widget _pastilla(String texto, IconData icono, int indice) {
    final bool activa = _control.index == indice;
    final Color color = activa ? TemaCafeteria.azulCaja : TemaCafeteria.blanco;
    final Color borde = activa
        ? TemaCafeteria.blanco
        : TemaCafeteria.blanco.withValues(alpha: 0.35);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Material(
          color: activa ? TemaCafeteria.blanco : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => _control.animateTo(indice),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borde),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icono, size: 17, color: color),
                  const SizedBox(width: 6),
                  Text(
                    texto,
                    style: TextStyle(
                      color: color,
                      fontSize: TemaCafeteria.textoAyuda,
                      fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 3,
          width: activa ? 56 : 0,
          decoration: BoxDecoration(
            color: TemaCafeteria.naranja,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _lista(
    List<Pedido> pedidos,
    bool activos,
    int pestana,
    bool compacto,
  ) {
    final int paginas = pedidos.isEmpty
        ? 1
        : ((pedidos.length + _porPagina - 1) ~/ _porPagina);
    final int pagina = _paginas[pestana].clamp(0, paginas - 1);
    final int inicio = pagina * _porPagina;
    final List<Pedido> visibles = pedidos
        .skip(inicio)
        .take(_porPagina)
        .toList();
    return RefreshIndicator(
      onRefresh: _cargar,
      color: TemaCafeteria.naranja,
      child: Column(
        children: <Widget>[
          Expanded(
            child: pedidos.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      TarjetaCafeteria(
                        icono: IconosCafeteria.pedidos,
                        titulo: activos
                            ? 'Sin pedidos en curso'
                            : 'Sin historial',
                        subtitulo: activos
                            ? 'No tienes pedidos en curso.'
                            : 'Aún no tienes pedidos anteriores.',
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    itemCount: visibles.length,
                    itemBuilder: (BuildContext context, int indice) {
                      return _tarjetaPedido(
                        visibles[indice],
                        activos,
                        compacto,
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _piePaginacion(
              total: pedidos.length,
              inicio: inicio,
              visibles: visibles.length,
              pagina: pagina,
              paginas: paginas,
              pestana: pestana,
            ),
          ),
        ],
      ),
    );
  }

  Widget _piePaginacion({
    required int total,
    required int inicio,
    required int visibles,
    required int pagina,
    required int paginas,
    required int pestana,
  }) {
    final String rango = total == 0
        ? '0'
        : '${inicio + 1} – ${inicio + visibles}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
        border: Border.all(color: TemaCafeteria.borde),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: <Widget>[
          Text(
            'Mostrando $rango de $total pedidos',
            style: const TextStyle(
              color: TemaCafeteria.textoSuave,
              fontSize: TemaCafeteria.textoEtiqueta,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _botonPagina(
                IconosCafeteria.anterior,
                'Página anterior',
                pagina > 0
                    ? () => setState(() => _paginas[pestana] = pagina - 1)
                    : null,
              ),
              const SizedBox(width: 6),
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: TemaCafeteria.azulMarino,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${pagina + 1}',
                  style: const TextStyle(
                    color: TemaCafeteria.blanco,
                    fontWeight: FontWeight.w700,
                    fontSize: TemaCafeteria.textoAyuda,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _botonPagina(
                IconosCafeteria.siguiente,
                'Página siguiente',
                pagina < paginas - 1
                    ? () => setState(() => _paginas[pestana] = pagina + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _botonPagina(IconData icono, String tooltip, VoidCallback? alTocar) {
    return Material(
      color: alTocar == null
          ? TemaCafeteria.borde.withValues(alpha: 0.5)
          : TemaCafeteria.azulMarino.withValues(alpha: 0.08),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: alTocar,
        tooltip: tooltip,
        iconSize: 18,
        visualDensity: VisualDensity.compact,
        icon: Icon(
          icono,
          color: alTocar == null
              ? TemaCafeteria.textoSuave
              : TemaCafeteria.azulMarino,
        ),
      ),
    );
  }

  Widget _tarjetaPedido(Pedido pedido, bool activos, bool compacto) {
    final Color colorEstado = _colorEstado(pedido.estado);
    final bool seguir = !widget.soloLectura && widget.alSeguir != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: TemaCafeteria.azulMarino.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(
                      TemaCafeteria.radioPequeno,
                    ),
                  ),
                  child: const Icon(
                    IconosCafeteria.pedidos,
                    color: TemaCafeteria.azulMarino,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Pedido ${pedido.folio}',
                        style: const TextStyle(
                          color: TemaCafeteria.azulMarino,
                          fontSize: TemaCafeteria.textoSubtitulo,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 14,
                        runSpacing: 4,
                        children: <Widget>[
                          _detallePedido(
                            IconosCafeteria.calendario,
                            Formato.fechaHora(pedido.fechaHoraEntrega),
                          ),
                          _detallePedido(
                            IconosCafeteria.producto,
                            '${pedido.items.length} producto(s)',
                          ),
                          _detallePedido(
                            IconosCafeteria.pago,
                            Formato.dinero(pedido.total),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // En pantallas anchas la etiqueta y la flecha acompañan al
                // título del pedido.
                if (!compacto) ...<Widget>[
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      _etiquetaEstado(
                        pedido.estadoVisible,
                        colorEstado,
                        pedido.estado,
                      ),
                      const SizedBox(height: 6),
                      _botonAbrir(pedido, seguir),
                    ],
                  ),
                ],
              ],
            ),
            // En móvil la etiqueta y la flecha pasan a una fila propia para
            // que los datos del pedido no se encimen.
            if (compacto) ...<Widget>[
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 8,
                children: <Widget>[
                  _etiquetaEstado(
                    pedido.estadoVisible,
                    colorEstado,
                    pedido.estado,
                  ),
                  _botonAbrir(pedido, seguir),
                ],
              ),
            ],
            if (!widget.soloLectura && activos && pedido.estado == 'PENDIENTE')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _cancelar(pedido),
                  child: const Text('Cancelar pedido'),
                ),
              ),
            if (!widget.soloLectura &&
                !activos &&
                widget.alRepetir != null &&
                pedido.estado == 'ENTREGADO')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => widget.alRepetir!(pedido),
                  icon: const Icon(IconosCafeteria.repetir, size: 18),
                  label: const Text('Repetir pedido'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _botonAbrir(Pedido pedido, bool seguir) {
    return Material(
      color: TemaCafeteria.azulMarino.withValues(alpha: 0.06),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: seguir
            ? () => widget.alSeguir!(pedido)
            : () => _verDetalle(pedido),
        tooltip: seguir ? 'Seguir pedido' : 'Ver detalle del pedido',
        icon: const Icon(
          IconosCafeteria.siguiente,
          color: TemaCafeteria.azulMarino,
        ),
      ),
    );
  }

  Widget _detallePedido(IconData icono, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icono, size: 15, color: TemaCafeteria.textoSuave),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TemaCafeteria.textoSuave,
              fontSize: TemaCafeteria.textoEtiqueta,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _etiquetaEstado(String texto, Color color, String estado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(_iconoEstado(estado), size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: TemaCafeteria.textoEtiqueta,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconoEstado(String estado) {
    switch (estado) {
      case 'PENDIENTE':
        return IconosCafeteria.reloj;
      case 'PAGADO':
        return IconosCafeteria.pago;
      case 'EN_PREPARACION':
        return IconosCafeteria.cocina;
      case 'LISTO':
      case 'ENTREGADO':
        return IconosCafeteria.listo;
      case 'CANCELADO':
        return IconosCafeteria.error;
      default:
        return IconosCafeteria.pedidos;
    }
  }

  Color _colorEstado(String estado) {
    switch (estado) {
      case 'LISTO':
      case 'ENTREGADO':
        return TemaCafeteria.exito;
      case 'CANCELADO':
        return TemaCafeteria.error;
      default:
        return TemaCafeteria.naranja;
    }
  }
}
