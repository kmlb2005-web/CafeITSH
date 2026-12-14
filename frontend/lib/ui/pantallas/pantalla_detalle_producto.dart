import 'package:flutter/material.dart';

import '../../estado/carrito.dart';
import '../../modelos/formato.dart';
import '../../modelos/producto.dart';
import '../tema.dart';
import '../widgets/control_cantidad.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/imagen_producto.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaDetalleProducto extends StatefulWidget {
  final Producto producto;
  final Carrito carrito;

  const PantallaDetalleProducto({
    super.key,
    required this.producto,
    required this.carrito,
  });

  @override
  State<PantallaDetalleProducto> createState() =>
      _PantallaDetalleProductoState();
}

class _PantallaDetalleProductoState extends State<PantallaDetalleProducto> {
  int _cantidad = 1;

  Widget _imagen(double ancho) {
    final tieneImagen =
        widget.producto.imagen != null && widget.producto.imagen!.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(TemaCafeteria.radioTarjeta * 1.2),
      child: Container(
        width: double.infinity,
        height: (ancho * 0.56).clamp(170.0, 260.0).toDouble(),
        decoration: tieneImagen
            ? const BoxDecoration(color: TemaCafeteria.acento)
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    TemaCafeteria.azulMarino,
                    TemaCafeteria.azulMarino.withValues(alpha: 0.82),
                  ],
                ),
              ),
        child: tieneImagen
            ? ImagenProducto(
                productoId: widget.producto.id,
                imagen: widget.producto.imagen,
              )
            : Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: TemaCafeteria.acento.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    IconosCafeteria.producto,
                    size: 52,
                    color: TemaCafeteria.naranja,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _informacion(Producto producto, double total, double ancho) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(
                producto.nombre,
                style: TextStyle(
                  fontSize: ancho < 400
                      ? TemaCafeteria.textoTituloGrande
                      : TemaCafeteria.textoDestacado,
                  fontWeight: FontWeight.w800,
                  color: TemaCafeteria.azulMarino,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              Formato.dinero(producto.precio),
              style: const TextStyle(
                fontSize: TemaCafeteria.textoEncabezado,
                fontWeight: FontWeight.w800,
                color: TemaCafeteria.naranja,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          producto.descripcion.isEmpty
              ? 'Producto del catálogo de la cafetería.'
              : producto.descripcion,
          style: const TextStyle(
            color: TemaCafeteria.textoSuave,
            fontSize: TemaCafeteria.textoBoton,
          ),
        ),
        const SizedBox(height: 20),
        TarjetaCafeteria(
          titulo: 'Cantidad',
          icono: IconosCafeteria.carrito,
          trailing: Text(
            Formato.dinero(total),
            style: const TextStyle(
              color: TemaCafeteria.naranja,
              fontWeight: FontWeight.w800,
              fontSize: TemaCafeteria.textoSubtitulo,
            ),
          ),
          child: FittedBox(
            // En pantallas angostas el control se reduce en lugar de
            // desbordar (spec 013).
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ControlCantidad(
              cantidad: _cantidad,
              // Rango del detalle: de 1 a 20 por pedido y producto.
              min: 1,
              max: 20,
              alCambiar: (cambio) =>
                  setState(() => _cantidad = (_cantidad + cambio).clamp(1, 20)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Precio por unidad. La disponibilidad y el tiempo de entrega '
              'se confirman al crear el pedido.',
              style: const TextStyle(color: TemaCafeteria.textoSuave),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final producto = widget.producto;
    final total = producto.precio * _cantidad;
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          EncabezadoPantalla(
            titulo: 'Detalle de producto',
            subtitulo: producto.nombre,
            ilustracion: ModuloIlustracion.productos,
          ),
          Expanded(
            child: SafeArea(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints restricciones) {
                  final ancho = restricciones.maxWidth;
                  if (ancho >= 900) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 4, child: _imagen(ancho * 0.42)),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 5,
                            child: _informacion(producto, total, ancho * 0.45),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      _imagen(ancho - 32),
                      const SizedBox(height: 18),
                      _informacion(producto, total, ancho - 32),
                      const SizedBox(height: 100),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: const BoxDecoration(
          color: TemaCafeteria.blanco,
          border: Border(top: BorderSide(color: TemaCafeteria.borde)),
        ),
        child: ElevatedButton(
          onPressed: producto.sePuedeVender
              ? () {
                  widget.carrito.agregar(producto, _cantidad);
                  Navigator.of(context).maybePop();
                }
              : null,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                producto.sePuedeVender
                    ? 'Agregar al carrito'
                    : 'Producto no disponible',
              ),
              const SizedBox(height: 2),
              Text(
                producto.sePuedeVender
                    ? 'Agregar · ${Formato.dinero(total)}'
                    : 'Selecciona otro producto del menú',
                style: TextStyle(
                  fontSize: TemaCafeteria.textoEtiqueta,
                  color: TemaCafeteria.blanco.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
