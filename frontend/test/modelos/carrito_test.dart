import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/estado/carrito.dart';
import 'package:cafeitsh_app/modelos/producto.dart';

void main() {
  test('carrito suma cantidades y calcula el subtotal sin IVA', () {
    final carrito = Carrito();
    carrito.agregar(
      const Producto(
        id: 1,
        nombre: 'Latte',
        descripcion: '',
        precio: 45,
        disponible: true,
        categoria: 'Bebidas',
      ),
      2,
    );
    carrito.agregar(
      const Producto(
        id: 2,
        nombre: 'Pastel',
        descripcion: '',
        precio: 30,
        disponible: true,
        categoria: 'Postres',
      ),
    );

    expect(carrito.cantidad, 3);
    expect(carrito.subtotal, 120);
    expect(carrito.toSolicitud().length, 2);
  });

  test('cambiar cantidad a cero elimina el producto', () {
    final carrito = Carrito();
    carrito.agregar(
      const Producto(
        id: 1,
        nombre: 'Latte',
        descripcion: '',
        precio: 45,
        disponible: true,
        categoria: 'Bebidas',
      ),
    );
    carrito.cambiarCantidad(1, -1);

    expect(carrito.estaVacio, isTrue);
  });
}
