import 'package:flutter/material.dart';

import '../../estado/carrito.dart';
import '../../modelos/formato.dart';
import '../../modelos/item_carrito.dart';
import '../tema.dart';
import '../widgets/control_cantidad.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/pasos_compra.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaCarrito extends StatelessWidget {
  final Carrito carrito;
  final VoidCallback alContinuar;

  const PantallaCarrito({
    super.key,
    required this.carrito,
    required this.alContinuar,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Carrito',
            subtitulo: 'Revisa tu pedido antes de pagar',
            ilustracion: ModuloIlustracion.carrito,
          ),
          Expanded(
            child: SafeArea(
              child: AnimatedBuilder(
                animation: carrito,
                builder: (BuildContext context, Widget? _) {
                  if (carrito.estaVacio) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: const BoxDecoration(
                                    color: TemaCafeteria.acento,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    IconosCafeteria.carrito,
                                    size: 36,
                                    color: TemaCafeteria.naranja,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  'Tu carrito está vacío. Agrega productos desde el inicio.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: TemaCafeteria.textoSuave,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints restricciones) {
                          final ancho = restricciones.maxWidth;
                          final pasos = const PasosCompra(activo: 1);
                          if (ancho >= 900) {
                            return SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        pasos,
                                        ...carrito.items.map(_tarjetaItem),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  SizedBox(width: 360, child: _resumen()),
                                ],
                              ),
                            );
                          }
                          return ListView(
                            padding: const EdgeInsets.all(16),
                            children: <Widget>[
                              pasos,
                              ...carrito.items.map(_tarjetaItem),
                              _resumen(),
                              const SizedBox(height: 100),
                            ],
                          );
                        },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: carrito,
        builder: (BuildContext context, Widget? _) {
          return Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            decoration: const BoxDecoration(
              color: TemaCafeteria.blanco,
              border: Border(top: BorderSide(color: TemaCafeteria.borde)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ElevatedButton.icon(
                    onPressed: carrito.estaVacio ? null : alContinuar,
                    icon: const Icon(IconosCafeteria.flecha),
                    label: const Text('Continuar al pago'),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Podrás elegir la hora de recogida en el siguiente paso.',
                    style: TextStyle(
                      fontSize: TemaCafeteria.textoEtiqueta,
                      color: TemaCafeteria.textoSuave,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tarjetaItem(ItemCarrito item) {
    return TarjetaCafeteria(
      icono: IconosCafeteria.producto,
      titulo: item.producto.nombre,
      subtitulo: '${Formato.dinero(item.producto.precio)} c/u',
      trailing: FittedBox(
        child: Text(
          Formato.dinero(item.subtotal),
          style: const TextStyle(
            color: TemaCafeteria.naranja,
            fontSize: TemaCafeteria.textoBoton,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ControlCantidad(
            cantidad: item.cantidad,
            alCambiar: (delta) =>
                carrito.cambiarCantidad(item.producto.id, delta),
          ),
          TextButton(
            onPressed: () => carrito.eliminar(item.producto.id),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  Widget _resumen() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(IconosCafeteria.carrito, color: TemaCafeteria.azulMarino),
                SizedBox(width: 10),
                Text(
                  'Resumen de compra',
                  style: TextStyle(
                    color: TemaCafeteria.azulMarino,
                    fontSize: TemaCafeteria.textoTitulo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _fila('Subtotal', Formato.dinero(carrito.subtotal)),
            const SizedBox(height: 10),
            const Divider(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TemaCafeteria.acento,
                borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
              ),
              child: _fila(
                'Total',
                Formato.dinero(carrito.subtotal),
                destacado: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fila(String etiqueta, String valor, {bool destacado = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          etiqueta,
          style: TextStyle(
            color: destacado
                ? TemaCafeteria.azulMarino
                : TemaCafeteria.textoSuave,
            fontWeight: destacado ? FontWeight.w800 : FontWeight.w500,
            fontSize: destacado ? 18 : 14,
          ),
        ),
        Text(
          valor,
          style: TextStyle(
            color: destacado ? TemaCafeteria.naranja : TemaCafeteria.azulMarino,
            fontWeight: destacado ? FontWeight.w800 : FontWeight.w600,
            fontSize: destacado ? 18 : 14,
          ),
        ),
      ],
    );
  }
}
