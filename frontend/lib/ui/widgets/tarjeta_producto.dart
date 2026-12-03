import 'package:flutter/material.dart';

import '../../modelos/formato.dart';
import '../../modelos/producto.dart';
import '../tema.dart';
import 'iconos_cafeteria.dart';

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
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: TemaCafeteria.acento,
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
              child: const Icon(
                IconosCafeteria.producto,
                color: TemaCafeteria.naranja,
                size: 34,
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
                            fontSize: 16,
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
                        fontSize: 16,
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
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (producto.especial)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Chip(label: Text('Especial')),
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
                      fontSize: 15,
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
