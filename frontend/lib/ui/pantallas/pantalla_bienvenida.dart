import 'package:flutter/material.dart';

import '../../config/modo_aplicacion.dart';
import '../../core/acceso/acceso_por_plataforma.dart';
import '../../core/almacenamiento/sesion.dart';
import '../../core/red/excepciones.dart';
import '../../repositorios/repositorio_autenticacion.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';

class PantallaBienvenida extends StatefulWidget {
  final RepositorioAutenticacion repositorio;
  final VoidCallback alAutenticar;

  /// Modo de la compilación; se inyecta en pruebas (spec 018).
  final ModoAplicacion? modo;

  const PantallaBienvenida({
    super.key,
    required this.repositorio,
    required this.alAutenticar,
    this.modo,
  });

  @override
  State<PantallaBienvenida> createState() => _PantallaBienvenidaState();
}

class _PantallaBienvenidaState extends State<PantallaBienvenida> {
  final GlobalKey<FormState> _claveFormulario = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();

  bool _registro = false;
  bool _procesando = false;
  bool _verContrasena = false;
  String? _error;
  String? _aviso;

  ModoAplicacion get _modo => widget.modo ?? ModoApp.actual;

  /// Correo mínimo válido: algo antes de la arroba, algo después y un punto
  /// que separe el dominio (sin espacios).
  static final RegExp _correoValido = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// El registro de cuentas solo aplica a la app del cliente (spec 018);
  /// las cuentas del personal las crea ADMIN.
  bool get _permiteRegistro => _modo == ModoAplicacion.cliente;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_claveFormulario.currentState!.validate()) return;
    setState(() {
      _procesando = true;
      _error = null;
      _aviso = null;
    });
    try {
      if (_registro) {
        await widget.repositorio.registrarse(
          _nombre.text.trim(),
          _correo.text.trim(),
          _contrasena.text,
        );
        if (!mounted) return;
        setState(() {
          _registro = false;
          _aviso = 'Cuenta creada. Ahora inicia sesión.';
        });
      } else {
        final usuario = await widget.repositorio.iniciarSesion(
          _correo.text.trim(),
          _contrasena.text,
        );
        if (!mounted) return;
        if (!AccesoPorPlataforma.puedeEntrar(usuario.rol, _modo)) {
          Sesion.cerrar();
          setState(() => _error = AccesoPorPlataforma.mensajeRechazo(_modo));
          return;
        }
        widget.alAutenticar();
      }
    } on ExcepcionApi catch (fallo) {
      if (!mounted) return;
      setState(() => _error = fallo.mensaje);
    } catch (fallo) {
      if (!mounted) return;
      setState(
        () => _error = mensajeDeError(
          fallo,
          'No se pudo conectar con el servidor.',
        ),
      );
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  void _cambiarModo(bool registro) {
    setState(() {
      _registro = registro;
      _error = null;
      _aviso = null;
    });
  }

  Widget _panelMarca(double ancho) {
    final compacto = ancho < 600;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 24 : 40,
        vertical: compacto ? 32 : 44,
      ),
      decoration: BoxDecoration(
        color: TemaCafeteria.blanco,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioTarjeta * 1.5),
        border: Border.all(color: TemaCafeteria.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Cafetería ITSH',
                      style: TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontSize: compacto
                            ? TemaCafeteria.textoDestacado
                            : TemaCafeteria.textoHero,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Bienvenido a la cafetería ITSH',
                      style: TextStyle(
                        color: TemaCafeteria.textoSuave,
                        fontSize: TemaCafeteria.textoBoton,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Tu pedido, más fácil y rápido.',
                      style: TextStyle(
                        color: TemaCafeteria.azulMarino,
                        fontSize: compacto ? 16 : 18,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IlustracionModulo(
                modulo: ModuloIlustracion.bienvenida,
                lado: compacto ? 72 : 108,
              ),
            ],
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _beneficio(IconosCafeteria.reloj, 'Pedidos anticipados'),
              _beneficio(IconosCafeteria.pedidos, 'Menos espera'),
              _beneficio(IconosCafeteria.avisos, 'Aviso de pedido listo'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _beneficio(IconData icono, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: TemaCafeteria.acento,
        borderRadius: BorderRadius.circular(TemaCafeteria.radioControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, color: TemaCafeteria.naranja, size: 20),
          const SizedBox(width: 8),
          Text(
            texto,
            style: const TextStyle(
              color: TemaCafeteria.azulMarino,
              fontSize: TemaCafeteria.textoAyuda,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modoBoton(String texto, bool seleccionado, bool registro) {
    return ChoiceChip(
      label: Text(texto),
      selected: seleccionado,
      // Mientras se procesa el envío no se cambia de modo.
      onSelected: _procesando ? null : (_) => _cambiarModo(registro),
    );
  }

  Widget _formulario(double ancho) {
    final compacto = ancho < 600;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: compacto ? 4 : 28,
            vertical: 24,
          ),
          child: Card(
            color: TemaCafeteria.blanco,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TemaCafeteria.radioTarjeta),
              side: const BorderSide(color: TemaCafeteria.borde),
            ),
            child: Padding(
              padding: EdgeInsets.all(compacto ? 20 : 28),
              child: Form(
                key: _claveFormulario,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      _registro ? 'Crea tu cuenta' : 'Bienvenido de nuevo',
                      style: TextStyle(
                        fontSize: compacto
                            ? TemaCafeteria.textoTituloGrande
                            : TemaCafeteria.textoDestacado,
                        fontWeight: FontWeight.w800,
                        color: TemaCafeteria.azulMarino,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _registro
                          ? 'Registro para alumnos y docentes.'
                          : 'Inicia sesión para pedir o atender la cafetería.',
                      style: const TextStyle(color: TemaCafeteria.textoSuave),
                    ),
                    const SizedBox(height: 20),
                    if (_permiteRegistro) ...<Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _modoBoton('Ingresar', !_registro, false),
                          _modoBoton('Crear cuenta', _registro, true),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (_aviso != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: TemaCafeteria.exito.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(
                            TemaCafeteria.radioControl,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              IconosCafeteria.listo,
                              color: TemaCafeteria.exito,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _aviso!,
                                style: const TextStyle(
                                  color: TemaCafeteria.exito,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_error != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: TemaCafeteria.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(
                            TemaCafeteria.radioControl,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              IconosCafeteria.error,
                              color: TemaCafeteria.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: TemaCafeteria.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_registro)
                      TextFormField(
                        controller: _nombre,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                          prefixIcon: Icon(IconosCafeteria.usuarios),
                        ),
                        validator: (valor) =>
                            valor == null || valor.trim().length < 2
                            ? 'Escribe tu nombre completo.'
                            : null,
                      ),
                    if (_registro) const SizedBox(height: 14),
                    TextFormField(
                      controller: _correo,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      validator: (valor) =>
                          valor == null || !_correoValido.hasMatch(valor.trim())
                          ? 'Escribe un correo válido.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _contrasena,
                      obscureText: !_verContrasena,
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _verContrasena = !_verContrasena),
                          icon: Icon(
                            _verContrasena
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: TemaCafeteria.textoSuave,
                          ),
                        ),
                      ),
                      validator: (valor) => valor == null || valor.length < 8
                          ? 'La contraseña debe tener al menos 8 caracteres.'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _procesando ? null : _enviar,
                      child: _procesando
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: TemaCafeteria.blanco,
                              ),
                            )
                          : Text(_registro ? 'Registrarse' : 'Entrar'),
                    ),
                    if (_permiteRegistro) ...<Widget>[
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _procesando
                            ? null
                            : () => _cambiarModo(!_registro),
                        child: Text(
                          _registro
                              ? '¿Ya tienes cuenta? Inicia sesión'
                              : '¿Eres alumno o docente? Crea tu cuenta',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('pantalla-bienvenida'),
      backgroundColor: TemaCafeteria.fondo,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints restricciones) {
            final ancho = restricciones.maxWidth;
            final compacto = ancho < 600;
            if (ancho >= 900) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(flex: 4, child: _panelMarca(ancho * 0.42)),
                      Expanded(flex: 5, child: _formulario(ancho)),
                    ],
                  ),
                ),
              );
            }
            return SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(compacto ? 12 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _panelMarca(ancho),
                    const SizedBox(height: 20),
                    _formulario(ancho),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
