import 'package:flutter/material.dart';

import '../../modelos/pedido.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaPedidoListo extends StatelessWidget {
  final Pedido pedido;
  final VoidCallback alVerDetalle;

  const PantallaPedidoListo({
    super.key,
    required this.pedido,
    required this.alVerDetalle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Pedido listo',
            subtitulo: 'Muestra tu folio al recoger',
            ilustracion: ModuloIlustracion.pedidoListo,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints restricciones) {
                final bool ancho = restricciones.maxWidth >= 700;
                final double maximo = ancho ? 760 : 560;
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(ancho ? 24 : 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maximo),
                      child: TarjetaCafeteria(
                        padding: EdgeInsets.all(ancho ? 28 : 22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: TemaCafeteria.exito.withValues(
                                  alpha: 0.12,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                IconosCafeteria.listo,
                                size: 56,
                                color: TemaCafeteria.exito,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              '¡Tu pedido está listo!',
                              style: TextStyle(
                                fontSize: TemaCafeteria.textoDestacado,
                                fontWeight: FontWeight.w800,
                                color: TemaCafeteria.azulMarino,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Pasa al mostrador y muestra tu número ${pedido.folio}.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: TemaCafeteria.textoSuave,
                                fontSize: TemaCafeteria.textoBoton,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 22,
                              ),
                              decoration: BoxDecoration(
                                color: TemaCafeteria.azulMarino,
                                borderRadius: BorderRadius.circular(
                                  TemaCafeteria.radioTarjeta,
                                ),
                              ),
                              child: Column(
                                children: <Widget>[
                                  Text(
                                    'NÚMERO DE PEDIDO',
                                    style: TextStyle(
                                      color: TemaCafeteria.blanco.withValues(
                                        alpha: 0.7,
                                      ),
                                      fontSize: TemaCafeteria.textoEtiqueta,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    pedido.folio.replaceFirst('#', ''),
                                    style: const TextStyle(
                                      color: TemaCafeteria.blanco,
                                      fontSize: TemaCafeteria.textoHero,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: TemaCafeteria.fondo,
                                borderRadius: BorderRadius.circular(
                                  TemaCafeteria.radioControl,
                                ),
                                border: Border.all(color: TemaCafeteria.borde),
                              ),
                              child: const Text(
                                'Muestra tu folio en caja para recoger el pedido.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: TemaCafeteria.azulMarino,
                                  fontSize: TemaCafeteria.textoAyuda,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: alVerDetalle,
                                icon: const Icon(IconosCafeteria.pedidos),
                                label: const Text('Ver detalle del pedido'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
