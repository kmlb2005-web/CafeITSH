import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/formato.dart';
import '../../modelos/mensaje_chat_ia.dart';
import '../../modelos/resumen_ia.dart';
import '../../repositorios/repositorio_asistente_ia.dart';
import '../tema.dart';
import 'panel_estado.dart';
import 'tarjeta_cafeteria.dart';

class AsistenteIaAdmin extends StatefulWidget {
  final RepositorioAsistenteIa repositorio;
  final bool compacto;

  const AsistenteIaAdmin({
    super.key,
    required this.repositorio,
    this.compacto = false,
  });

  @override
  State<AsistenteIaAdmin> createState() => _AsistenteIaAdminState();
}

class _AsistenteIaAdminState extends State<AsistenteIaAdmin> {
  final TextEditingController _controlador = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<MensajeChatIa> _mensajes = <MensajeChatIa>[];
  ResumenIa? _resumen;
  bool _cargandoResumen = true;
  bool _enviando = false;
  String? _errorResumen;
  String? _errorChat;

  @override
  void initState() {
    super.initState();
    _cargarResumen();
  }

  @override
  void dispose() {
    _controlador.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _cargarResumen() async {
    setState(() {
      _cargandoResumen = true;
      _errorResumen = null;
    });
    try {
      final resumen = await widget.repositorio.obtenerResumen();
      if (!mounted) return;
      setState(() {
        _resumen = resumen;
        _cargandoResumen = false;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _errorResumen = mensajeDeError(
          fallo,
          'No se pudo cargar el resumen del asistente.',
        );
        _cargandoResumen = false;
      });
    }
  }

  Future<void> _enviar() async {
    final texto = _controlador.text.trim();
    if (texto.isEmpty || _enviando) return;
    // El historial se captura antes de mutar `_mensajes`: así el mensaje
    // actual no viaja duplicado (el backend lo agrega por su cuenta) y solo
    // se envían los últimos 10 para respetar `@Size(max = 10)`.
    final historial = List<MensajeChatIa>.of(_mensajes);
    setState(() {
      _enviando = true;
      _errorChat = null;
      _mensajes.add(MensajeChatIa(rol: 'usuario', contenido: texto));
      _controlador.clear();
    });
    try {
      final respuesta = await widget.repositorio.enviarMensaje(
        texto,
        historial.length > 10
            ? historial.sublist(historial.length - 10, historial.length)
            : historial,
      );
      if (!mounted) return;
      setState(() {
        _mensajes.add(
          MensajeChatIa(rol: 'asistente', contenido: respuesta.respuesta),
        );
        _resumen = respuesta.resumenContexto ?? _resumen;
        _enviando = false;
      });
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    } catch (fallo) {
      if (!mounted) return;
      // Se descarta el mensaje que no se entregó y se conserva el texto
      // escrito para poder reintentar el envío.
      setState(() {
        if (_mensajes.isNotEmpty &&
            _mensajes.last.rol == 'usuario' &&
            _mensajes.last.contenido == texto) {
          _mensajes.removeLast();
        }
        if (_controlador.text.trim().isEmpty) {
          _controlador.text = texto;
        }
        _errorChat = mensajeDeError(fallo, 'No se pudo enviar el mensaje.');
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final resumen = _resumen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TarjetaCafeteria(
          titulo: 'Asistente IA de negocio',
          subtitulo: 'Responde con datos agregados de la base de datos. No ejecuta acciones automáticas.',
          icono: Icons.auto_awesome,
          child: PanelEstado(
            cargando: _cargandoResumen,
            error: _errorResumen,
            mensajeVacio: '',
            alReintentar: _cargarResumen,
            child: resumen == null
                ? const SizedBox.shrink()
                : Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      _dato(
                        'Ventas realizadas',
                        resumen.pedidosConsideradosVenta.toString(),
                      ),
                      _dato(
                        'Total ventas',
                        Formato.dinero(resumen.totalVentas),
                      ),
                      _dato(
                        'Ticket promedio',
                        Formato.dinero(resumen.ticketPromedio),
                      ),
                      _dato(
                        'Cancelados',
                        '${resumen.pedidosCancelados} (${Formato.dinero(resumen.montoCancelado)})',
                      ),
                      _dato('Pendientes', resumen.pedidosPendientes.toString()),
                      if (resumen.topProductos.isNotEmpty)
                        _dato(
                          'Top 3 productos',
                          resumen.topProductos
                              .take(3)
                              .map(
                                (ProductoVendidoIa producto) =>
                                    '${producto.nombre} (${producto.cantidadVendida})',
                              )
                              .join('\n'),
                        ),
                      if (resumen.horasPico.isNotEmpty)
                        _dato(
                          'Horas pico',
                          resumen.horasPico
                              .take(3)
                              .map(
                                (HoraPicoIa hora) =>
                                    '${hora.hora.toString().padLeft(2, '0')}:00 '
                                    '(${hora.cantidadPedidos})',
                              )
                              .join(' · '),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        TarjetaCafeteria(
          titulo: 'Chat con el asistente',
          subtitulo:
              'Pregunta por ventas, top productos, cancelaciones u horas pico.',
          icono: Icons.chat_bubble_outline,
          child: Column(
            children: <Widget>[
              SizedBox(
                height: widget.compacto ? 220 : 320,
                child: _mensajes.isEmpty
                    ? Center(
                        child: Text(
                          'Aún no has preguntado nada al asistente.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: TemaCafeteria.textoSuave,
                            fontSize: TemaCafeteria.textoEtiqueta,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        itemCount: _mensajes.length,
                        itemBuilder: (BuildContext context, int index) {
                          final m = _mensajes[index];
                          final esUsuario = m.rol == 'usuario';
                          return Align(
                            alignment: esUsuario
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(10),
                              constraints: const BoxConstraints(maxWidth: 520),
                              decoration: BoxDecoration(
                                color: esUsuario
                                    ? TemaCafeteria.naranja.withValues(
                                        alpha: 0.12,
                                      )
                                    : TemaCafeteria.fondo,
                                borderRadius: BorderRadius.circular(
                                  TemaCafeteria.radioPequeno,
                                ),
                                border: Border.all(color: TemaCafeteria.borde),
                              ),
                              child: Text(
                                m.contenido,
                                style: const TextStyle(
                                  fontSize: TemaCafeteria.textoAyuda,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_errorChat != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _errorChat!,
                          style: const TextStyle(
                            color: TemaCafeteria.error,
                            fontSize: TemaCafeteria.textoEtiqueta,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _enviando ? null : _enviar,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controlador,
                      minLines: 1,
                      maxLines: 3,
                      maxLength: 1200,
                      decoration: const InputDecoration(
                        hintText: 'Escribe tu pregunta...',
                        counterText: '',
                      ),
                      onSubmitted: (_) => _enviar(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _enviando ? null : _enviar,
                    child: _enviando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Enviar'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (resumen != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            resumen.nota,
            style: const TextStyle(
              color: TemaCafeteria.textoSuave,
              fontSize: TemaCafeteria.textoEtiqueta,
            ),
          ),
        ],
      ],
    );
  }

  Widget _dato(String etiqueta, String valor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: TemaCafeteria.fondo,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioPequeno),
        border: Border.all(color: TemaCafeteria.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            etiqueta,
            style: const TextStyle(
              color: TemaCafeteria.textoSuave,
              fontSize: TemaCafeteria.textoMicro,
            ),
          ),
          Text(
            valor,
            style: const TextStyle(
              color: TemaCafeteria.azulMarino,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
