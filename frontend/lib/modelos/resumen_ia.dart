class ProductoVendidoIa {
  final String nombre;
  final int cantidadVendida;
  final double montoVendido;

  const ProductoVendidoIa({
    required this.nombre,
    required this.cantidadVendida,
    required this.montoVendido,
  });

  factory ProductoVendidoIa.desdeJson(Map<String, dynamic> json) {
    return ProductoVendidoIa(
      nombre: json['nombre']?.toString() ?? '',
      cantidadVendida: (json['cantidadVendida'] as num?)?.toInt() ?? 0,
      montoVendido: (json['montoVendido'] as num?)?.toDouble() ?? 0,
    );
  }
}

class HoraPicoIa {
  final int hora;
  final int cantidadPedidos;

  const HoraPicoIa({required this.hora, required this.cantidadPedidos});

  factory HoraPicoIa.desdeJson(Map<String, dynamic> json) {
    return HoraPicoIa(
      hora: (json['hora'] as num?)?.toInt() ?? 0,
      cantidadPedidos: (json['cantidadPedidos'] as num?)?.toInt() ?? 0,
    );
  }
}

class ResumenIa {
  final String fechaInicio;
  final String fechaFin;
  final String zonaHoraria;
  final int pedidosConsideradosVenta;
  final double totalVentas;
  final double ticketPromedio;
  final int pedidosCancelados;
  final double montoCancelado;
  final int pedidosPendientes;
  final List<ProductoVendidoIa> topProductos;
  final List<HoraPicoIa> horasPico;
  final String nota;

  const ResumenIa({
    required this.fechaInicio,
    required this.fechaFin,
    required this.zonaHoraria,
    required this.pedidosConsideradosVenta,
    required this.totalVentas,
    required this.ticketPromedio,
    required this.pedidosCancelados,
    required this.montoCancelado,
    required this.pedidosPendientes,
    required this.topProductos,
    required this.horasPico,
    required this.nota,
  });

  factory ResumenIa.desdeJson(Map<String, dynamic> json) {
    final top = (json['topProductos'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(ProductoVendidoIa.desdeJson)
        .toList();
    final horas = (json['horasPico'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(HoraPicoIa.desdeJson)
        .toList();
    return ResumenIa(
      fechaInicio: json['fechaInicio']?.toString() ?? '',
      fechaFin: json['fechaFin']?.toString() ?? '',
      zonaHoraria: json['zonaHoraria']?.toString() ?? '',
      pedidosConsideradosVenta:
          (json['pedidosConsideradosVenta'] as num?)?.toInt() ?? 0,
      totalVentas: (json['totalVentas'] as num?)?.toDouble() ?? 0,
      ticketPromedio: (json['ticketPromedio'] as num?)?.toDouble() ?? 0,
      pedidosCancelados: (json['pedidosCancelados'] as num?)?.toInt() ?? 0,
      montoCancelado: (json['montoCancelado'] as num?)?.toDouble() ?? 0,
      pedidosPendientes: (json['pedidosPendientes'] as num?)?.toInt() ?? 0,
      topProductos: top,
      horasPico: horas,
      nota: json['nota']?.toString() ?? '',
    );
  }
}
