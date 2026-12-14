import 'package:flutter/foundation.dart';

import '../modelos/item_carrito.dart';
import '../modelos/pedido.dart';
import '../modelos/producto.dart';

class Carrito with ChangeNotifier {
  final List<ItemCarrito> _items = <ItemCarrito>[];

  List<ItemCarrito> get items => List.unmodifiable(_items);

  int get cantidad => _items.fold(0, (total, item) => total + item.cantidad);

  double get subtotal => _items.fold(0, (total, item) => total + item.subtotal);

  bool get estaVacio => _items.isEmpty;

  void agregar(Producto producto, [int cantidad = 1]) {
    if (_sumar(producto, cantidad)) notifyListeners();
  }

  /// Suma el producto al carrito sin notificar. Devuelve false cuando la
  /// suma no cambia nada (cantidad no positiva).
  bool _sumar(Producto producto, int cantidad) {
    if (cantidad <= 0) return false;
    final existente = _items.where((item) => item.producto.id == producto.id);
    if (existente.isNotEmpty) {
      existente.first.cantidad += cantidad;
    } else {
      _items.add(ItemCarrito(producto: producto, cantidad: cantidad));
    }
    return true;
  }

  void cambiarCantidad(int productoId, int delta) {
    final indice = _items.indexWhere((item) => item.producto.id == productoId);
    if (indice < 0) return;
    final nuevo = _items[indice].cantidad + delta;
    if (nuevo <= 0) {
      _items.removeAt(indice);
    } else {
      _items[indice].cantidad = nuevo;
    }
    notifyListeners();
  }

  void eliminar(int productoId) {
    _items.removeWhere((item) => item.producto.id == productoId);
    notifyListeners();
  }

  void agregarItemsDePedido(Pedido pedido) {
    for (final item in pedido.items) {
      _sumar(
        Producto(
          id: item.productoId,
          nombre: item.nombreProducto,
          descripcion: '',
          precio: item.precioUnitario,
          disponible: true,
          categoria: '',
        ),
        item.cantidad,
      );
    }
    // Una sola notificación al final: repetir un pedido no debe reconstruir
    // la interfaz una vez por cada ítem agregado.
    notifyListeners();
  }

  void limpiar() {
    _items.clear();
    notifyListeners();
  }

  List<Map<String, dynamic>> toSolicitud() {
    return _items
        .map(
          (item) => <String, dynamic>{
            'productoId': item.producto.id,
            'cantidad': item.cantidad,
          },
        )
        .toList();
  }
}
