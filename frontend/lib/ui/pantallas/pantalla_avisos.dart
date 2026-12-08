import 'package:flutter/material.dart';

import '../../estado/avisos.dart';
import '../../modelos/formato.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaAvisos extends StatelessWidget {
  final Avisos avisos;
  final ValueChanged<Aviso>? alVerPedido;

  const PantallaAvisos({super.key, required this.avisos, this.alVerPedido});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Avisos',
            subtitulo: 'Notificaciones de tus pedidos',
            ilustracion: ModuloIlustracion.avisos,
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: avisos,
              builder: (BuildContext context, Widget? _) {
                if (avisos.items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: TarjetaCafeteria(
                        icono: IconosCafeteria.campana,
                        titulo: 'Sin avisos registrados',
                        subtitulo: 'Aquí verás cuando tu pedido esté listo.',
                      ),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: avisos.items
                      .map(
                        (Aviso aviso) => Card(
                          child: ListTile(
                            leading: const Icon(IconosCafeteria.listo),
                            title: Text(aviso.titulo),
                            subtitle: Text(
                              '${aviso.mensaje} · ${Formato.fechaHora(aviso.fecha)}',
                            ),
                            trailing: TextButton(
                              onPressed: alVerPedido == null
                                  ? null
                                  : () => alVerPedido!(aviso),
                              child: const Text('Ver pedido'),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
