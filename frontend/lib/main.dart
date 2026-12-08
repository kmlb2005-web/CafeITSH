import 'package:flutter/material.dart';

import 'core/almacenamiento/sesion.dart';
import 'estado/avisos.dart';
import 'estado/carrito.dart';
import 'repositorios/repositorio_administracion.dart';
import 'repositorios/repositorio_asistente_ia.dart';
import 'repositorios/repositorio_autenticacion.dart';
import 'repositorios/repositorio_caja.dart';
import 'repositorios/repositorio_cocina.dart';
import 'repositorios/repositorio_menu.dart';
import 'repositorios/repositorio_pedidos.dart';
import 'ui/pantallas/navegacion_principal.dart';
import 'ui/pantallas/pantalla_bienvenida.dart';
import 'ui/tema.dart';

void main() {
  runApp(const AplicacionCafeteria());
}

class AplicacionCafeteria extends StatefulWidget {
  const AplicacionCafeteria({super.key});

  @override
  State<AplicacionCafeteria> createState() => _AplicacionCafeteriaState();
}

class _AplicacionCafeteriaState extends State<AplicacionCafeteria> {
  final Carrito _carrito = Carrito();
  final Avisos _avisos = Avisos();
  final RepositorioAutenticacion _autenticacion = RepositorioAutenticacion();
  final RepositorioMenu _menu = RepositorioMenu();
  final RepositorioPedidos _pedidos = RepositorioPedidos();
  final RepositorioAdministracion _administracion = RepositorioAdministracion();
  final RepositorioAsistenteIa _asistenteIa = RepositorioAsistenteIa();
  final RepositorioCaja _caja = RepositorioCaja();
  final RepositorioCocina _cocina = RepositorioCocina();
  final GlobalKey<NavigatorState> _navegador = GlobalKey<NavigatorState>();
  bool _autenticado = Sesion.autenticado;

  @override
  void initState() {
    super.initState();
    Sesion.alExpirar = _alExpirarSesion;
  }

  void _alAutenticarse() {
    setState(() => _autenticado = true);
  }

  void _cerrarSesion() {
    Sesion.cerrar();
    _carrito.limpiar();
    _avisos.limpiar();
    setState(() => _autenticado = false);
  }

  /// La sesión expiró en el backend (401): limpia el estado local, cierra
  /// diálogos o pantallas apiladas y regresa a la bienvenida (spec 014, F7).
  void _alExpirarSesion() {
    if (!mounted) return;
    _carrito.limpiar();
    _avisos.limpiar();
    _navegador.currentState?.popUntil((Route<dynamic> ruta) => ruta.isFirst);
    setState(() => _autenticado = false);
  }

  @override
  void dispose() {
    if (Sesion.alExpirar == _alExpirarSesion) Sesion.alExpirar = null;
    _carrito.dispose();
    _avisos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Cafetería ITSH',
      navigatorKey: _navegador,
      theme: TemaCafeteria.tema(),
      home: _autenticado
          ? NavegacionPrincipal(
              carrito: _carrito,
              avisos: _avisos,
              repositorioAutenticacion: _autenticacion,
              repositorioMenu: _menu,
              repositorioPedidos: _pedidos,
              repositorioAdministracion: _administracion,
              repositorioAsistenteIa: _asistenteIa,
              repositorioCaja: _caja,
              repositorioCocina: _cocina,
              alCerrarSesion: _cerrarSesion,
            )
          : PantallaBienvenida(
              repositorio: _autenticacion,
              alAutenticar: _alAutenticarse,
            ),
    );
  }
}
