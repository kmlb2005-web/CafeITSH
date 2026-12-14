import 'package:flutter/material.dart';

import '../../core/almacenamiento/sesion.dart';
import '../../core/red/excepciones.dart';
import '../../estado/avisos.dart';
import '../../estado/carrito.dart';
import '../../modelos/pedido.dart';
import '../../modelos/producto.dart';
import '../../repositorios/repositorio_administracion.dart';
import '../../repositorios/repositorio_asistente_ia.dart';
import '../../repositorios/repositorio_autenticacion.dart';
import '../../repositorios/repositorio_caja.dart';
import '../../repositorios/repositorio_cocina.dart';
import '../../repositorios/repositorio_menu.dart';
import '../../repositorios/repositorio_pedidos.dart';
import '../modo_interfaz.dart';
import '../navegacion/destino_navegacion.dart';
import '../navegacion/experiencias_por_rol.dart';
import '../tema.dart';
import '../widgets/barra_inferior.dart';
import '../widgets/navegacion_lateral.dart';
import 'pantalla_administracion.dart';
import 'pantalla_administracion_inicio.dart';
import 'pantalla_avisos.dart';
import 'pantalla_caja.dart';
import 'pantalla_carrito.dart';
import 'pantalla_cocina.dart';
import 'pantalla_detalle_producto.dart';
import 'pantalla_entregas.dart';
import 'pantalla_estado_pedido.dart';
import 'pantalla_experiencia_rol.dart';
import 'pantalla_inicio.dart';
import 'pantalla_menu_dia.dart';
import 'pantalla_mis_pedidos.dart';
import 'pantalla_pago_recogida.dart';
import 'pantalla_pedido_listo.dart';
import 'pantalla_perfil.dart';

class NavegacionPrincipal extends StatefulWidget {
  final Carrito carrito;
  final Avisos avisos;
  final RepositorioAutenticacion repositorioAutenticacion;
  final RepositorioMenu repositorioMenu;
  final RepositorioPedidos repositorioPedidos;
  final RepositorioAdministracion repositorioAdministracion;
  final RepositorioAsistenteIa repositorioAsistenteIa;
  final RepositorioCaja repositorioCaja;
  final RepositorioCocina repositorioCocina;
  final VoidCallback alCerrarSesion;

  const NavegacionPrincipal({
    super.key,
    required this.carrito,
    required this.avisos,
    required this.repositorioAutenticacion,
    required this.repositorioMenu,
    required this.repositorioPedidos,
    required this.repositorioAdministracion,
    required this.repositorioAsistenteIa,
    required this.repositorioCaja,
    required this.repositorioCocina,
    required this.alCerrarSesion,
  });

  @override
  State<NavegacionPrincipal> createState() => _NavegacionPrincipalState();
}

class _NavegacionPrincipalState extends State<NavegacionPrincipal> {
  int _indice = 0;
  String _rol = ExperienciasPorRol.cliente;

  void _abrir(Widget pantalla, {bool reemplazar = false}) {
    final rol = ExperienciasPorRol.normalizar(Sesion.usuario?.rol);
    final Widget destino = ModoInterfaz.esCliente(rol)
        ? Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: pantalla,
            ),
          )
        : pantalla;
    final MaterialPageRoute<void> ruta = MaterialPageRoute<void>(
      builder: (BuildContext context) => destino,
    );
    if (reemplazar) {
      Navigator.of(context).pushReplacement(ruta);
    } else {
      Navigator.of(context).push(ruta);
    }
  }

  void _abrirEstado(Pedido pedido, {bool reemplazar = false}) {
    _abrir(
      PantallaEstadoPedido(
        pedidoInicial: pedido,
        repositorio: widget.repositorioPedidos,
        avisos: widget.avisos,
        alVerPedidoListo: _abrirListo,
      ),
      reemplazar: reemplazar,
    );
  }

  void _abrirListo(Pedido pedido) {
    _abrir(
      PantallaPedidoListo(
        pedido: pedido,
        alVerDetalle: () => _abrirEstado(pedido, reemplazar: true),
      ),
      reemplazar: true,
    );
  }

  void _irADestino(String id) {
    final rol = ExperienciasPorRol.normalizar(Sesion.usuario?.rol);
    final indice = ExperienciasPorRol.destinos(rol)
        .indexWhere((DestinoNavegacion destino) => destino.id == id);
    if (indice < 0) {
      // Aviso en lugar de ignorar en silencio un destino inexistente.
      debugPrint('Aviso de navegación: destino "$id" no existe para $rol.');
      return;
    }
    setState(() => _indice = indice);
  }

  /// Tras pagar, deja solo el shell debajo del estado del pedido: evita que
  /// "Volver" regrese al formulario de pago o al carrito ya vacío.
  void _abrirEstadoTrasPago(Pedido pedido) {
    Navigator.of(context).popUntil((Route<dynamic> ruta) => ruta.isFirst);
    _abrirEstado(pedido);
  }

  /// Abre el pedido al que se refiere un aviso; si ya no existe, muestra el
  /// error real y lleva a la pestaña de pedidos.
  Future<void> _abrirPedidoDelAviso(Aviso aviso) async {
    try {
      final pedido = await widget.repositorioPedidos.obtenerPedido(
        aviso.pedidoId,
      );
      if (!mounted) return;
      _abrirEstado(pedido);
    } catch (fallo) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            mensajeDeError(fallo, 'No se pudo abrir el pedido del aviso.'),
          ),
        ),
      );
      _irADestino('pedidos');
    }
  }

  void _verCarrito() {
    _abrir(
      PantallaCarrito(
        carrito: widget.carrito,
        alContinuar: () => _abrir(
          PantallaPagoRecogida(
            carrito: widget.carrito,
            repositorio: widget.repositorioPedidos,
            alPedidoCreado: _abrirEstadoTrasPago,
          ),
        ),
      ),
    );
  }

  void _repetirPedido(Pedido pedido) {
    widget.carrito.agregarItemsDePedido(pedido);
    setState(() => _indice = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Productos agregados al carrito')),
    );
  }

  List<DestinoNavegacion> _destinos(String rol) =>
      ExperienciasPorRol.destinos(rol);

  Widget _pantallaActual(String rol, DestinoNavegacion destino) {
    switch (destino.id) {
      case 'perfil':
        return PantallaPerfil(
          repositorio: widget.repositorioAutenticacion,
          alCerrarSesion: widget.alCerrarSesion,
        );
      case 'administracion':
        return PantallaAdministracion(
          repositorio: widget.repositorioAdministracion,
          repositorioAsistenteIa: widget.repositorioAsistenteIa,
          alCerrarSesion: widget.alCerrarSesion,
        );
      case 'menuDia':
        return PantallaMenuDia(repositorio: widget.repositorioMenu);
      case 'pedidos':
        if (rol == ExperienciasPorRol.administrador) {
          return PantallaMisPedidos(
            repositorio: widget.repositorioPedidos,
            titulo: 'Pedidos archivados',
            subtitulo: 'Consulta tus pedidos anteriores',
            pestanaInicial: 1,
            soloLectura: true,
            cargarPedidos: () =>
                widget.repositorioAdministracion.listarPedidosArchivados(true),
          );
        }
        return PantallaMisPedidos(
          repositorio: widget.repositorioPedidos,
          alSeguir: _abrirEstado,
          alRepetir: rol == ExperienciasPorRol.cliente ? _repetirPedido : null,
        );
      case 'avisos':
        return PantallaAvisos(
          avisos: widget.avisos,
          alVerPedido: _abrirPedidoDelAviso,
        );
      case 'caja':
        return PantallaCaja(
          repositorio: widget.repositorioCaja,
          repositorioPedidos: widget.repositorioPedidos,
          repositorioMenu: widget.repositorioMenu,
        );
      case 'entregas':
        return PantallaEntregas(
          repositorio: widget.repositorioPedidos,
          repositorioCaja: widget.repositorioCaja,
        );
      case 'tablero':
        return PantallaCocina(repositorio: widget.repositorioCocina);
      case 'inicio':
        if (rol == ExperienciasPorRol.administrador) {
          return PantallaAdministracionInicio(
            repositorio: widget.repositorioAdministracion,
            repositorioAsistenteIa: widget.repositorioAsistenteIa,
            alNavegar: _irADestino,
          );
        }
        if (rol != ExperienciasPorRol.cliente) {
          return PantallaExperienciaRol(
            rol: rol,
            destino: 'inicio',
            repositorioMenu: widget.repositorioMenu,
            repositorioPedidos: widget.repositorioPedidos,
            alCerrarSesion: widget.alCerrarSesion,
            alNavegar: _irADestino,
          );
        }
        return PantallaInicio(
          repositorio: widget.repositorioMenu,
          carrito: widget.carrito,
          alAbrirProducto: (Producto producto) => _abrir(
            PantallaDetalleProducto(
              producto: producto,
              carrito: widget.carrito,
            ),
          ),
          alVerCarrito: _verCarrito,
        );
      default:
        return PantallaInicio(
          repositorio: widget.repositorioMenu,
          carrito: widget.carrito,
          alAbrirProducto: (Producto producto) => _abrir(
            PantallaDetalleProducto(
              producto: producto,
              carrito: widget.carrito,
            ),
          ),
          alVerCarrito: _verCarrito,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rol = ExperienciasPorRol.normalizar(Sesion.usuario?.rol);
    if (_rol != rol) {
      _rol = rol;
      _indice = 0;
    }
    final destinos = _destinos(rol);
    if (_indice >= destinos.length) _indice = destinos.length - 1;
    final destino = destinos[_indice];
    final esEscritorio = ModoInterfaz.esEscritorio(rol);
    final vista = SafeArea(child: _pantallaActual(rol, destino));

    final Widget contenidoCentral = esEscritorio
        ? Row(
            children: <Widget>[
              NavegacionLateral(
                indice: _indice,
                destinos: destinos,
                alCambiar: (int indice) => setState(() => _indice = indice),
              ),
              const VerticalDivider(width: 1, thickness: 1),
              Expanded(child: vista),
            ],
          )
        : Column(
            children: <Widget>[
              Expanded(child: vista),
              SafeArea(
                top: false,
                child: BarraInferior(
                  indice: _indice,
                  destinos: destinos,
                  alCambiar: (int indice) => setState(() => _indice = indice),
                ),
              ),
            ],
          );

    final Widget cuerpo = !esEscritorio
        ? Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: contenidoCentral,
            ),
          )
        : contenidoCentral;

    return Scaffold(backgroundColor: TemaCafeteria.fondo, body: cuerpo);
  }
}
