import 'package:flutter/material.dart';

import '../../modelos/formato.dart';
import '../../modelos/producto.dart';
import '../tema.dart';
import 'iconos_cafeteria.dart';
import 'imagen_producto.dart';

class TarjetaProducto extends StatelessWidget {
  final Producto producto;
  final VoidCallback alAgregar;
  final VoidCallback? alAbrir;

  const TarjetaProducto({
    super.key,
    required this.producto,
    required this.alAgregar,
    this.alAbrir,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(14)),
              child: SizedBox(
                width: 64,
                height: 64,
                child: ImagenProducto(
                  productoId: producto.id,
                  imagen: producto.imagen,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (alAbrir != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: alAbrir,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          producto.nombre,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: TemaCafeteria.textoSubtitulo,
                            color: TemaCafeteria.azulMarino,
                          ),
                        ),
                      ),
                    )
                  else
                    Text(
                      producto.nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: TemaCafeteria.textoSubtitulo,
                        color: TemaCafeteria.azulMarino,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    producto.descripcion.isEmpty
                        ? producto.categoria
                        : producto.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TemaCafeteria.textoSuave,
                      fontSize: TemaCafeteria.textoAyuda,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (producto.especial)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Chip(
                        label: Text(
                          'Especial',
                          style: TextStyle(color: TemaCafeteria.naranja),
                        ),
                      ),
                    ),
                  if (!producto.sePuedeVender)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Chip(label: Text('No disponible')),
                    ),
                  Text(
                    Formato.dinero(producto.precio),
                    style: const TextStyle(
                      color: TemaCafeteria.azulMarino,
                      fontWeight: FontWeight.w800,
                      fontSize: TemaCafeteria.textoBoton,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: producto.sePuedeVender ? alAgregar : null,
              icon: const Icon(IconosCafeteria.agregar),
              tooltip: 'Agregar al carrito',
              style: IconButton.styleFrom(
                backgroundColor: TemaCafeteria.acento,
                foregroundColor: TemaCafeteria.naranja,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
