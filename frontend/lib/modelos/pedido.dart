class HistorialEstadoPedido {
  final String estado;
  final DateTime? fecha;

  const HistorialEstadoPedido({required this.estado, this.fecha});

  factory HistorialEstadoPedido.desdeJson(Map<String, dynamic> datos) {
    return HistorialEstadoPedido(
      estado: datos['estado']?.toString() ?? '',
      fecha: DateTime.tryParse(datos['fecha']?.toString() ?? ''),
    );
  }
}

class ItemPedido {
  final int productoId;
  final String nombreProducto;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;

  const ItemPedido({
    required this.productoId,
    required this.nombreProducto,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
  });

  factory ItemPedido.desdeJson(Map<String, dynamic> datos) {
    return ItemPedido(
      productoId: (datos['productoId'] as num?)?.toInt() ?? 0,
      nombreProducto: datos['nombreProducto']?.toString() ?? '',
      cantidad: (datos['cantidad'] as num?)?.toInt() ?? 0,
      precioUnitario:
          double.tryParse(datos['precioUnitario']?.toString() ?? '0') ?? 0,
      subtotal: double.tryParse(datos['subtotal']?.toString() ?? '0') ?? 0,
    );
  }
}

class Pedido {
  final int id;
  final String estado;
  final String tipo;
  final DateTime? fechaHoraEntrega;
  final String metodoPagoPreferido;
  final double total;
  final String clienteNombre;
  final String clienteNombreMostrador;
  final List<ItemPedido> items;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;
  final bool archivado;
  final List<HistorialEstadoPedido> historial;

  const Pedido({
    required this.id,
    required this.estado,
    required this.fechaHoraEntrega,
    required this.metodoPagoPreferido,
    required this.total,
    required this.clienteNombre,
    required this.items,
    required this.creadoEn,
    this.tipo = 'ANTICIPADO',
    this.clienteNombreMostrador = '',
    this.actualizadoEn,
    this.archivado = false,
    this.historial = const <HistorialEstadoPedido>[],
  });

  factory Pedido.desdeJson(Map<String, dynamic> datos) {
    final cliente = datos['cliente'];
    final nombreCliente = cliente is Map<String, dynamic>
        ? cliente['nombre']?.toString() ?? ''
        : '';
    final datosItems = datos['items'];
    final items = <ItemPedido>[];
    if (datosItems is List<dynamic>) {
      for (final dato in datosItems) {
        if (dato is Map<String, dynamic>) {
          items.add(ItemPedido.desdeJson(dato));
        }
      }
    }
    final datosHistorial = datos['historialEstados'];
    final historial = <HistorialEstadoPedido>[];
    if (datosHistorial is List<dynamic>) {
      for (final dato in datosHistorial) {
        if (dato is Map<String, dynamic>) {
          historial.add(HistorialEstadoPedido.desdeJson(dato));
        }
      }
    }
    return Pedido(
      id: (datos['id'] as num?)?.toInt() ?? 0,
      estado: datos['estado']?.toString() ?? 'PENDIENTE',
      tipo: datos['tipo']?.toString() ?? 'ANTICIPADO',
      fechaHoraEntrega: DateTime.tryParse(
        datos['fechaHoraEntrega']?.toString() ?? '',
      ),
      metodoPagoPreferido: datos['metodoPagoPreferido']?.toString() ?? '',
      total: double.tryParse(datos['total']?.toString() ?? '0') ?? 0,
      clienteNombre: datos['clienteNombre']?.toString() ?? nombreCliente,
      clienteNombreMostrador: datos['clienteNombreMostrador']?.toString() ?? '',
      items: items,
      creadoEn: DateTime.tryParse(datos['creadoEn']?.toString() ?? ''),
      actualizadoEn: DateTime.tryParse(
        datos['actualizadoEn']?.toString() ?? '',
      ),
      archivado: datos['archivado'] as bool? ?? false,
      historial: historial,
    );
  }

  String get estadoVisible {
    switch (estado) {
      case 'PENDIENTE':
        return 'Pendiente';
      case 'PAGADO':
        return 'Pagado';
      case 'EN_PREPARACION':
        return 'En preparación';
      case 'LISTO':
        return 'Listo';
      case 'ENTREGADO':
        return 'Entregado';
      case 'CANCELADO':
        return 'Cancelado';
      default:
        return estado;
    }
  }

  String get tipoVisible => esMostrador ? 'Mostrador' : 'Anticipado';

  String get nombreVisible {
    if (clienteNombreMostrador.isNotEmpty) return clienteNombreMostrador;
    if (clienteNombre.isNotEmpty) return clienteNombre;
    return 'Mostrador';
  }

  bool get esMostrador => tipo == 'MOSTRADOR';

  bool get estaActivo => estado != 'ENTREGADO' && estado != 'CANCELADO';

  String get folio => '#$id';
}
