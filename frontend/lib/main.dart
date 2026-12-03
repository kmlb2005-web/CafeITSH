import 'package:flutter/material.dart';

import 'core/almacenamiento/sesion.dart';
import 'estado/avisos.dart';
import 'estado/carrito.dart';
import 'repositorios/repositorio_administracion.dart';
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
  final RepositorioCaja _caja = RepositorioCaja();
  final RepositorioCocina _cocina = RepositorioCocina();

  bool _autenticado = Sesion.autenticado;

  void _cerrarSesion() {
    Sesion.cerrar();
    setState(() => _autenticado = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cafetería ITSH',
      debugShowCheckedModeBanner: false,
      theme: TemaCafeteria.tema(),
      home: _autenticado
          ? NavegacionPrincipal(
              carrito: _carrito,
              avisos: _avisos,
              repositorioAutenticacion: _autenticacion,
              repositorioMenu: _menu,
              repositorioPedidos: _pedidos,
              repositorioAdministracion: _administracion,
              repositorioCaja: _caja,
              repositorioCocina: _cocina,
              alCerrarSesion: _cerrarSesion,
            )
          : PantallaBienvenida(
              repositorio: _autenticacion,
              alAutenticar: () => setState(() => _autenticado = true),
            ),
    );
  }
}
