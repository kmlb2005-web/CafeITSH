import 'package:flutter/material.dart';

import '../../estado/carrito.dart';
import '../../modelos/formato.dart';
import '../../modelos/item_carrito.dart';
import '../tema.dart';
import '../widgets/control_cantidad.dart';
import '../widgets/iconos_cafeteria.dart';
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
      appBar: AppBar(
        leading: TextButton.icon(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          label: const Text('Volver'),
          style: TextButton.styleFrom(
            foregroundColor: TemaCafeteria.blanco,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
        ),
        title: const Text('Carrito'),
      ),
      body: SafeArea(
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
                            style: TextStyle(color: TemaCafeteria.textoSuave),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints restricciones) {
                final ancho = restricciones.maxWidth;
                final pasos = _pasos(1);
                if (ancho >= 900) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    'Elegir hora de recogida',
                    style: TextStyle(
                      fontSize: 12,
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
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ControlCantidad(
          cantidad: item.cantidad,
          alCambiar: (delta) =>
              carrito.cambiarCantidad(item.producto.id, delta),
        ),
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
                    fontSize: 17,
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

  Widget _pasos(int activo) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _paso('Carrito', IconosCafeteria.carrito, activo >= 1),
            const _LineaPaso(),
            _paso('Pago', IconosCafeteria.pago, activo >= 2),
            const _LineaPaso(),
            _paso('Confirmación', IconosCafeteria.listo, activo >= 3),
          ],
        ),
      ),
    );
  }

  Widget _paso(String etiqueta, IconData icono, bool activo) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: activo ? TemaCafeteria.naranja : TemaCafeteria.acento,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icono,
            size: 18,
            color: activo ? TemaCafeteria.blanco : TemaCafeteria.textoSuave,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          etiqueta,
          style: TextStyle(
            color: activo ? TemaCafeteria.azulMarino : TemaCafeteria.textoSuave,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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

class _LineaPaso extends StatelessWidget {
  const _LineaPaso();

  @override
  Widget build(BuildContext context) {
    return Container(width: 28, height: 2, color: TemaCafeteria.borde);
  }
}
