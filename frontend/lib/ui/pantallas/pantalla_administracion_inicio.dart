import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../repositorios/repositorio_administracion.dart';
import '../../repositorios/repositorio_asistente_ia.dart';
import '../tema.dart';
import '../widgets/asistente_ia_admin.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaAdministracionInicio extends StatefulWidget {
  final RepositorioAdministracion repositorio;
  final RepositorioAsistenteIa repositorioAsistenteIa;
  final ValueChanged<String>? alNavegar;

  const PantallaAdministracionInicio({
    super.key,
    required this.repositorio,
    required this.repositorioAsistenteIa,
    this.alNavegar,
  });

  @override
  State<PantallaAdministracionInicio> createState() =>
      _PantallaAdministracionInicioState();
}

class _PantallaAdministracionInicioState
    extends State<PantallaAdministracionInicio> {
  bool _cargando = true;
  String? _error;
  int _usuarios = 0;
  int _productos = 0;
  int _menuDelDia = 0;
  int _archivados = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final resumen = await widget.repositorio.obtenerResumen();
      if (!mounted) return;
      setState(() {
        _usuarios = resumen.usuarios;
        _productos = resumen.productos;
        _menuDelDia = resumen.menuDelDia;
        _archivados = resumen.pedidosArchivados;
        _cargando = false;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _error = mensajeDeError(
          fallo,
          'No se pudo cargar el resumen de administración.',
        );
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Panel de administración',
            subtitulo: 'Resumen general de la cafetería',
            ilustracion: ModuloIlustracion.reportes,
            redondearInferior: true,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  PanelEstado(
                    cargando: _cargando,
                    error: _error,
                    mensajeVacio: '',
                    alReintentar: _error == null ? null : _cargar,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: <Widget>[
                        SizedBox(
                          width: 260,
                          child: TarjetaCafeteria(
                            titulo: 'Usuarios',
                            subtitulo: '$_usuarios registrados',
                            icono: IconosCafeteria.usuarios,
                            alTocar: widget.alNavegar == null
                                ? null
                                : () => widget.alNavegar!('administracion'),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TarjetaCafeteria(
                            titulo: 'Productos',
                            subtitulo: '$_productos en catálogo',
                            icono: IconosCafeteria.producto,
                            alTocar: widget.alNavegar == null
                                ? null
                                : () => widget.alNavegar!('administracion'),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TarjetaCafeteria(
                            titulo: 'Menú del día',
                            subtitulo: '$_menuDelDia productos publicados',
                            icono: IconosCafeteria.calendario,
                            alTocar: widget.alNavegar == null
                                ? null
                                : () => widget.alNavegar!('menuDia'),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TarjetaCafeteria(
                            titulo: 'Pedidos archivados',
                            subtitulo: '$_archivados conservados',
                            icono: IconosCafeteria.pedidos,
                            alTocar: widget.alNavegar == null
                                ? null
                                : () => widget.alNavegar!('pedidos'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AsistenteIaAdmin(
                    repositorio: widget.repositorioAsistenteIa,
                    compacto: true,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Usa Administrar para catálogos y usuarios, Menú del día para publicar el menú y Pedidos para consultar el archivo.',
                    style: TextStyle(color: TemaCafeteria.textoSuave),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
