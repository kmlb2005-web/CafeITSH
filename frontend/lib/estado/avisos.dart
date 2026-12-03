import 'package:flutter/foundation.dart';

class Aviso {
  final String titulo;
  final String mensaje;
  final DateTime fecha;
  final int pedidoId;

  const Aviso({
    required this.titulo,
    required this.mensaje,
    required this.fecha,
    required this.pedidoId,
  });
}

class Avisos extends ChangeNotifier {
  final List<Aviso> _items = <Aviso>[];

  List<Aviso> get items => List.unmodifiable(_items);

  void registrarListo(int pedidoId, DateTime? fecha) {
    if (_items.any((Aviso aviso) => aviso.pedidoId == pedidoId)) return;
    _items.insert(
      0,
      Aviso(
        titulo: 'Pedido listo',
        mensaje: 'Tu pedido #$pedidoId está listo para recoger.',
        fecha: fecha ?? DateTime.now(),
        pedidoId: pedidoId,
      ),
    );
    notifyListeners();
  }

  void limpiar() {
    _items.clear();
    notifyListeners();
  }
}
