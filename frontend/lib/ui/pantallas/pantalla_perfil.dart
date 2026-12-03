import 'package:flutter/material.dart';

import '../../core/almacenamiento/sesion.dart';
import '../../core/red/excepciones.dart';
import '../../modelos/usuario.dart';
import '../../repositorios/repositorio_autenticacion.dart';
import '../tema.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/tarjeta_cafeteria.dart';

class PantallaPerfil extends StatefulWidget {
  final RepositorioAutenticacion repositorio;
  final VoidCallback alCerrarSesion;

  const PantallaPerfil({
    super.key,
    required this.repositorio,
    required this.alCerrarSesion,
  });

  @override
  State<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends State<PantallaPerfil> {
  Usuario? _usuario;
  String? _error;

  @override
  void initState() {
    super.initState();
    _usuario = Sesion.usuario;
    if (_usuario == null) _cargar();
  }

  Future<void> _cargar() async {
    try {
      final usuario = await widget.repositorio.obtenerPerfil();
      if (!mounted) return;
      setState(() {
        _usuario = usuario;
        _error = null;
      });
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(() => _error = fallo.mensaje);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo cargar el perfil.');
    }
  }

  String _iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+'));
    if (partes.isEmpty) return '?';
    final primera = partes.first.isNotEmpty ? partes.first[0] : '';
    final segunda = partes.length > 1 && partes[1].isNotEmpty
        ? partes[1][0]
        : '';
    return (primera + segunda).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final Usuario? usuario = _usuario;
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints restricciones) {
          final bool ancho = restricciones.maxWidth >= 700;
          return ListView(
            padding: EdgeInsets.all(ancho ? 24 : 16),
            children: <Widget>[
              if (usuario == null)
                TarjetaCafeteria(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        _error == null
                            ? IconosCafeteria.perfil
                            : IconosCafeteria.error,
                        size: 44,
                        color: _error == null
                            ? TemaCafeteria.naranja
                            : TemaCafeteria.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _error ?? 'Cargando perfil...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _error == null
                              ? TemaCafeteria.azulMarino
                              : TemaCafeteria.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
                TarjetaCafeteria(
                  padding: const EdgeInsets.all(22),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: TemaCafeteria.azulMarino,
                        child: Text(
                          _iniciales(usuario.nombre),
                          style: const TextStyle(
                            color: TemaCafeteria.blanco,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 220),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              usuario.nombre,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: TemaCafeteria.azulMarino,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: TemaCafeteria.acento,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                usuario.rolVisible,
                                style: const TextStyle(
                                  color: TemaCafeteria.naranja,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              usuario.correo,
                              style: const TextStyle(
                                color: TemaCafeteria.textoSuave,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(
                      IconosCafeteria.perfil,
                      color: TemaCafeteria.azulMarino,
                    ),
                    title: const Text('Rol activo'),
                    subtitle: Text(usuario.rolVisible),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Al cerrar sesión se elimina el token de esta sesión.',
                  style: TextStyle(
                    color: TemaCafeteria.textoSuave,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    Sesion.cerrar();
                    widget.alCerrarSesion();
                  },
                  icon: const Icon(IconosCafeteria.cerrarSesion),
                  label: const Text('Cerrar sesión'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
