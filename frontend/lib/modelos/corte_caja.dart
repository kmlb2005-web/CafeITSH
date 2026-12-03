class DesglosePago {
  final String metodoPago;
  final int cantidad;
  final double monto;

  const DesglosePago({
    required this.metodoPago,
    required this.cantidad,
    required this.monto,
  });

  factory DesglosePago.desdeJson(Map<String, dynamic> datos) {
    return DesglosePago(
      metodoPago: datos['metodoPago']?.toString() ?? '',
      cantidad: (datos['cantidad'] as num?)?.toInt() ?? 0,
      monto: double.tryParse(datos['monto']?.toString() ?? '0') ?? 0,
    );
  }

  String get metodoVisible {
    switch (metodoPago) {
      case 'EFECTIVO':
        return 'Efectivo';
      case 'SIMULADO':
        return 'Simulado';
      case 'TRANSFERENCIA':
        return 'Transferencia';
      default:
        return metodoPago;
    }
  }
}

class CanceladosCorte {
  final int cantidad;
  final double montoPagadoCancelado;

  const CanceladosCorte({
    required this.cantidad,
    required this.montoPagadoCancelado,
  });

  factory CanceladosCorte.desdeJson(Map<String, dynamic> datos) {
    return CanceladosCorte(
      cantidad: (datos['cantidad'] as num?)?.toInt() ?? 0,
      montoPagadoCancelado:
          double.tryParse(datos['montoPagadoCancelado']?.toString() ?? '0') ??
          0,
    );
  }
}

class CorteCaja {
  final String fecha;
  final String zonaHoraria;
  final double totalCobrado;
  final int cantidadPagos;
  final List<DesglosePago> desglosePorMetodo;
  final CanceladosCorte cancelados;

  const CorteCaja({
    required this.fecha,
    required this.zonaHoraria,
    required this.totalCobrado,
    required this.cantidadPagos,
    required this.desglosePorMetodo,
    required this.cancelados,
  });

  factory CorteCaja.desdeJson(Map<String, dynamic> datos) {
    final desglose = datos['desglosePorMetodo'];
    final cancelados = datos['cancelados'];
    final listaDesglose = <DesglosePago>[];
    if (desglose is List<dynamic>) {
      for (final dato in desglose) {
        if (dato is Map<String, dynamic>) {
          listaDesglose.add(DesglosePago.desdeJson(dato));
        }
      }
    }
    final datosCancelados = cancelados is Map<String, dynamic>
        ? cancelados
        : const <String, dynamic>{};
    return CorteCaja(
      fecha: datos['fecha']?.toString() ?? '',
      zonaHoraria: datos['zonaHoraria']?.toString() ?? 'America/Mexico_City',
      totalCobrado:
          double.tryParse(datos['totalCobrado']?.toString() ?? '0') ?? 0,
      cantidadPagos: (datos['cantidadPagos'] as num?)?.toInt() ?? 0,
      desglosePorMetodo: listaDesglose,
      cancelados: CanceladosCorte.desdeJson(datosCancelados),
    );
  }
}
