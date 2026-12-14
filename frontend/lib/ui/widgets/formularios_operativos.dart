import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/plataforma/seleccion_imagen.dart';
import '../../core/red/excepciones.dart';
import '../../modelos/categoria_admin.dart';
import '../../modelos/formato.dart';
import '../../modelos/imagen_elegida.dart';
import '../../modelos/pedido.dart';
import '../../modelos/producto_admin.dart';
import '../../modelos/usuario.dart';
import '../tema.dart';
import 'imagen_producto.dart';

Future<void> mostrarFormulario({
  required BuildContext context,
  required String titulo,
  required Widget Function(void Function() cerrar) contenido,

  /// Señal de una operación en curso: mientras esté activa, el botón
  /// "Cerrar" queda deshabilitado para no cerrar sobre la petición (hallazgo 6).
  ValueListenable<bool>? operacionEnCurso,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext contexto) {
      void cerrarDialogo() {
        // Nunca se cierra sobre un diálogo ya desmontado (hallazgo 6).
        if (!contexto.mounted) return;
        final navegador = Navigator.of(contexto);
        if (navegador.canPop()) navegador.pop();
      }

      final Widget formulario = contenido(cerrarDialogo);

      Widget dialogo(bool ocupado) {
        return AlertDialog(
          title: Text(titulo),
          content: SingleChildScrollView(child: formulario),
          actions: <Widget>[
            TextButton(
              onPressed: ocupado ? null : cerrarDialogo,
              child: const Text('Cerrar'),
            ),
          ],
        );
      }

      final ValueListenable<bool>? operacion = operacionEnCurso;
      if (operacion == null) return dialogo(false);
      return ValueListenableBuilder<bool>(
        valueListenable: operacion,
        builder: (BuildContext contextoDialogo, bool ocupado, Widget? hijo) =>
            dialogo(ocupado),
      );
    },
  );
}

class FormularioCategoria extends StatefulWidget {
  final CategoriaAdmin? categoria;
  final Future<void> Function(Map<String, dynamic> datos) alGuardar;

  const FormularioCategoria({
    super.key,
    this.categoria,
    required this.alGuardar,
  });

  @override
  State<FormularioCategoria> createState() => _FormularioCategoriaState();
}

class _FormularioCategoriaState extends State<FormularioCategoria> {
  late final TextEditingController _nombre;
  late bool _activa;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.categoria?.nombre ?? '');
    _activa = widget.categoria?.activa ?? true;
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        TextField(
          controller: _nombre,
          decoration: const InputDecoration(labelText: 'Nombre'),
          maxLength: 100,
        ),
        if (widget.categoria != null)
          SwitchListTile(
            value: _activa,
            onChanged: _guardando
                ? null
                : (bool valor) => setState(() => _activa = valor),
            title: const Text('Categoría activa'),
          ),
        if (_error != null) _mensaje(_error!),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _guardando ? null : _guardar,
            child: Text(
              widget.categoria == null
                  ? 'Crear categoría'
                  : 'Guardar categoría',
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    if (nombre.length < 2) {
      setState(() => _error = 'El nombre debe tener al menos 2 caracteres.');
      return;
    }
    setState(() {
      _error = null;
      _guardando = true;
    });
    try {
      await widget.alGuardar(<String, dynamic>{
        'nombre': nombre,
        if (widget.categoria != null) 'activa': _activa,
      });
    } on ExcepcionApi catch (fallo) {
      if (mounted) setState(() => _error = fallo.mensaje);
    } catch (fallo) {
      if (mounted) {
        setState(
          () => _error = mensajeDeError(
            fallo,
            'No se pudo guardar la categoría.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }
}

class FormularioProducto extends StatefulWidget {
  final List<CategoriaAdmin> categorias;
  final ProductoAdmin? producto;
  final Future<void> Function(Map<String, dynamic> datos, ImagenElegida? imagen)
  alGuardar;

  /// Selector de archivo inyectable para pruebas; por defecto el de la
  /// plataforma (spec 013).
  final Future<ImagenElegida?> Function()? alElegirImagen;

  const FormularioProducto({
    super.key,
    required this.categorias,
    this.producto,
    required this.alGuardar,
    this.alElegirImagen,
  });

  @override
  State<FormularioProducto> createState() => _FormularioProductoState();
}

class _FormularioProductoState extends State<FormularioProducto> {
  late final TextEditingController _nombre;
  late final TextEditingController _descripcion;
  late final TextEditingController _precio;
  late int? _categoriaId;
  late bool _disponible;
  late bool _activo;
  late bool _especial;
  String? _error;
  bool _guardando = false;

  /// Imagen elegida (aún sin subir): se sube después de guardar el
  /// producto, cuando ya existe su id (spec 013).
  ImagenElegida? _imagen;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.producto?.nombre ?? '');
    _descripcion = TextEditingController(
      text: widget.producto?.descripcion ?? '',
    );
    _precio = TextEditingController(
      text: widget.producto == null ? '' : widget.producto!.precio.toString(),
    );
    _categoriaId = widget.producto?.categoriaId;
    _disponible = widget.producto?.disponible ?? true;
    _activo = widget.producto?.activo ?? true;
    _especial = widget.producto?.especial ?? false;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    _precio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        TextField(
          controller: _nombre,
          decoration: const InputDecoration(labelText: 'Nombre'),
          maxLength: 100,
        ),
        TextField(
          controller: _descripcion,
          decoration: const InputDecoration(labelText: 'Descripción'),
          maxLength: 500,
          maxLines: 2,
        ),
        TextField(
          controller: _precio,
          decoration: const InputDecoration(labelText: 'Precio'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        DropdownButtonFormField<int>(
          initialValue: _categoriaId,
          decoration: const InputDecoration(labelText: 'Categoría'),
          items: widget.categorias
              .map(
                (CategoriaAdmin categoria) => DropdownMenuItem<int>(
                  value: categoria.id,
                  child: Text(categoria.nombre),
                ),
              )
              .toList(),
          onChanged: _guardando
              ? null
              : (int? valor) => setState(() => _categoriaId = valor),
        ),
        SwitchListTile(
          value: _disponible,
          onChanged: _guardando
              ? null
              : (bool valor) => setState(() => _disponible = valor),
          title: const Text('Disponible para venta'),
        ),
        SwitchListTile(
          value: _activo,
          onChanged: _guardando
              ? null
              : (bool valor) => setState(() => _activo = valor),
          title: const Text('Producto activo'),
        ),
        SwitchListTile(
          value: _especial,
          onChanged: _guardando
              ? null
              : (bool valor) => setState(() => _especial = valor),
          title: const Text('Producto especial'),
        ),
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(TemaCafeteria.radioPequeno),
              ),
              child: SizedBox(
                width: 72,
                height: 72,
                child: _imagen != null
                    ? Image.memory(
                        _imagen!.bytes,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (
                              BuildContext context,
                              Object error,
                              StackTrace? pista,
                            ) {
                              return const ColoredBox(
                                color: TemaCafeteria.acento,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: TemaCafeteria.textoSuave,
                                ),
                              );
                            },
                      )
                    : ImagenProducto(
                        productoId: widget.producto?.id ?? 0,
                        imagen: widget.producto?.imagen,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Imagen del producto',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: TemaCafeteria.azulMarino,
                      fontSize: TemaCafeteria.textoCuerpo,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _imagen != null
                        ? 'Vista previa: ${_imagen!.nombre}'
                        : (widget.producto?.imagen != null
                              ? 'Imagen actual. Al guardar se reemplaza.'
                              : 'Sin imagen. JPG, PNG, WebP o GIF hasta 2 MB.'),
                    style: const TextStyle(
                      color: TemaCafeteria.textoSuave,
                      fontSize: TemaCafeteria.textoEtiqueta,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: <Widget>[
                      OutlinedButton.icon(
                        key: const Key('elegir-imagen-producto'),
                        onPressed: _guardando ? null : _elegirImagen,
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: const Text('Elegir imagen'),
                      ),
                      if (_imagen != null)
                        TextButton(
                          onPressed: _guardando
                              ? null
                              : () => setState(() => _imagen = null),
                          child: const Text('Quitar'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_error != null) _mensaje(_error!),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _guardando ? null : _guardar,
            child: Text(
              widget.producto == null ? 'Crear producto' : 'Guardar producto',
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    final descripcion = _descripcion.text.trim();
    final textoPrecio = _precio.text.trim();
    final precio = double.tryParse(textoPrecio);
    if (nombre.length < 2) {
      setState(() => _error = 'El nombre debe tener al menos 2 caracteres.');
      return;
    }
    if (descripcion.length > 500) {
      setState(
        () => _error = 'La descripción no puede superar 500 caracteres.',
      );
      return;
    }
    if (precio == null || precio < 0 || !_dosDecimales(textoPrecio)) {
      setState(
        () => _error = 'Escribe un precio válido con hasta dos decimales.',
      );
      return;
    }
    if (_categoriaId == null) {
      setState(() => _error = 'Selecciona una categoría.');
      return;
    }
    setState(() {
      _error = null;
      _guardando = true;
    });
    try {
      await widget.alGuardar(<String, dynamic>{
        'nombre': nombre,
        'descripcion': descripcion,
        'precio': precio,
        'activo': _activo,
        'especial': _especial,
        'disponible': _disponible,
        'categoriaId': _categoriaId,
      }, _imagen);
    } on ExcepcionApi catch (fallo) {
      if (mounted) setState(() => _error = fallo.mensaje);
    } catch (fallo) {
      if (mounted) {
        setState(
          () =>
              _error = mensajeDeError(fallo, 'No se pudo guardar el producto.'),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// Selecciona el archivo desde el equipo, valida tipo y tamaño en el
  /// cliente (el backend vuelve a validar) y guarda la vista previa.
  Future<void> _elegirImagen() async {
    final ImagenElegida? seleccion;
    try {
      seleccion = await (widget.alElegirImagen ?? elegirImagen)();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo abrir el selector de archivos.');
      }
      return;
    }
    if (!mounted) return;
    if (seleccion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La selección de imágenes está disponible en la versión web.',
          ),
        ),
      );
      return;
    }

    const tiposPermitidos = <String>{
      'image/jpeg',
      'image/png',
      'image/webp',
      'image/gif',
    };
    if (!tiposPermitidos.contains(seleccion.tipoEfectivo)) {
      setState(
        () =>
            _error = 'Tipo de archivo no permitido. Usa JPG, PNG, WebP o GIF.',
      );
      return;
    }
    if (seleccion.bytes.length > 2 * 1024 * 1024) {
      setState(() => _error = 'La imagen no puede superar 2 MB.');
      return;
    }
    setState(() {
      _error = null;
      _imagen = seleccion;
    });
  }

  bool _dosDecimales(String valor) {
    final patron = RegExp(r'^\d+(\.\d{1,2})?$');
    return patron.hasMatch(valor);
  }
}

class FormularioUsuario extends StatefulWidget {
  final Usuario? usuario;
  final Future<void> Function(Map<String, dynamic> datos) alGuardar;

  const FormularioUsuario({super.key, this.usuario, required this.alGuardar});

  @override
  State<FormularioUsuario> createState() => _FormularioUsuarioState();
}

class _FormularioUsuarioState extends State<FormularioUsuario> {
  static const List<String> _roles = <String>['CAJA', 'COCINA'];

  late final TextEditingController _nombre;
  late final TextEditingController _correo;
  late final TextEditingController _contrasena;
  late String _rol;
  late bool _activo;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.usuario?.nombre ?? '');
    _correo = TextEditingController(text: widget.usuario?.correo ?? '');
    _contrasena = TextEditingController();
    final rol = widget.usuario?.rol;
    _rol = rol != null && _roles.contains(rol) ? rol : _roles.first;
    _activo = widget.usuario?.activo ?? true;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final edicion = widget.usuario != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        TextField(
          controller: _nombre,
          decoration: const InputDecoration(labelText: 'Nombre'),
          maxLength: 100,
        ),
        TextField(
          controller: _correo,
          decoration: const InputDecoration(labelText: 'Correo'),
          keyboardType: TextInputType.emailAddress,
        ),
        if (!edicion)
          TextField(
            controller: _contrasena,
            decoration: const InputDecoration(labelText: 'Contraseña'),
            obscureText: true,
          ),
        DropdownButtonFormField<String>(
          initialValue: _rol,
          decoration: const InputDecoration(labelText: 'Rol'),
          items: _roles
              .map(
                (String rol) =>
                    DropdownMenuItem<String>(value: rol, child: Text(rol)),
              )
              .toList(),
          onChanged: _guardando
              ? null
              : (String? valor) {
                  if (valor != null) setState(() => _rol = valor);
                },
        ),
        if (edicion)
          SwitchListTile(
            value: _activo,
            onChanged: _guardando
                ? null
                : (bool valor) => setState(() => _activo = valor),
            title: const Text('Usuario activo'),
          ),
        if (_error != null) _mensaje(_error!),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _guardando ? null : _guardar,
            child: Text(edicion ? 'Guardar usuario' : 'Crear usuario'),
          ),
        ),
      ],
    );
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    final correo = _correo.text.trim();
    final contrasena = _contrasena.text;
    if (nombre.length < 2) {
      setState(() => _error = 'El nombre debe tener al menos 2 caracteres.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(correo)) {
      setState(() => _error = 'Escribe un correo válido.');
      return;
    }
    if (widget.usuario == null && contrasena.length < 8) {
      setState(
        () => _error = 'La contraseña debe tener al menos 8 caracteres.',
      );
      return;
    }
    setState(() {
      _error = null;
      _guardando = true;
    });
    final datos = <String, dynamic>{
      'nombre': nombre,
      'correo': correo,
      'rol': _rol,
    };
    if (widget.usuario == null) {
      datos['contrasena'] = contrasena;
    } else {
      datos['activo'] = _activo;
    }
    try {
      await widget.alGuardar(datos);
    } on ExcepcionApi catch (fallo) {
      if (mounted) setState(() => _error = fallo.mensaje);
    } catch (fallo) {
      if (mounted) {
        setState(
          () =>
              _error = mensajeDeError(fallo, 'No se pudo guardar el usuario.'),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }
}

class FormularioPago extends StatefulWidget {
  final Pedido pedido;
  final Future<void> Function(Map<String, dynamic> datos) alPagar;
  final ValueChanged<String>? alFallar;

  const FormularioPago({
    super.key,
    required this.pedido,
    required this.alPagar,
    this.alFallar,
  });

  @override
  State<FormularioPago> createState() => _FormularioPagoState();
}

class _FormularioPagoState extends State<FormularioPago> {
  late String _metodoPago;
  late final TextEditingController _referencia;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _metodoPago = widget.pedido.metodoPagoPreferido == 'TRANSFERENCIA'
        ? 'TRANSFERENCIA'
        : 'EFECTIVO';
    _referencia = TextEditingController();
  }

  @override
  void dispose() {
    _referencia.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('Pedido ${widget.pedido.folio} · ${widget.pedido.nombreVisible}'),
        Text('Total a cobrar: ${Formato.dinero(widget.pedido.total)}'),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _metodoPago,
          decoration: const InputDecoration(labelText: 'Método de pago'),
          items: const <DropdownMenuItem<String>>[
            DropdownMenuItem<String>(
              value: 'EFECTIVO',
              child: Text('Efectivo'),
            ),
            DropdownMenuItem<String>(
              value: 'TRANSFERENCIA',
              child: Text('Transferencia'),
            ),
          ],
          onChanged: _guardando
              ? null
              : (String? valor) {
                  if (valor != null) setState(() => _metodoPago = valor);
                },
        ),
        TextField(
          controller: _referencia,
          decoration: const InputDecoration(labelText: 'Referencia (opcional)'),
          maxLength: 100,
        ),
        if (_error != null) _mensaje(_error!),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _guardando ? null : _pagar,
            child: const Text('Registrar pago'),
          ),
        ),
      ],
    );
  }

  Future<void> _pagar() async {
    final referencia = _referencia.text.trim();
    if (referencia.length > 100) {
      setState(() => _error = 'La referencia no puede superar 100 caracteres.');
      return;
    }
    setState(() {
      _error = null;
      _guardando = true;
    });
    try {
      await widget.alPagar(<String, dynamic>{
        'metodoPago': _metodoPago,
        'referencia': referencia,
      });
    } on ExcepcionApi catch (fallo) {
      // El diálogo permanece abierto con el error junto al formulario para
      // que el cobro pueda reintentarse (hallazgo 7).
      if (mounted) {
        setState(() => _error = fallo.mensaje);
        widget.alFallar?.call(fallo.mensaje);
      }
    } catch (fallo) {
      final mensaje = mensajeDeError(fallo, 'No se pudo registrar el pago.');
      if (mounted) {
        setState(() => _error = mensaje);
        widget.alFallar?.call(mensaje);
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }
}

class FormularioCancelacion extends StatefulWidget {
  final Pedido pedido;
  final Future<void> Function(Map<String, dynamic> datos) alCancelar;

  const FormularioCancelacion({
    super.key,
    required this.pedido,
    required this.alCancelar,
  });

  @override
  State<FormularioCancelacion> createState() => _FormularioCancelacionState();
}

class _FormularioCancelacionState extends State<FormularioCancelacion> {
  late final TextEditingController _motivo;
  late final TextEditingController _observacion;
  bool _requiereReembolso = false;
  bool _reembolsoRegistrado = false;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _motivo = TextEditingController();
    _observacion = TextEditingController();
  }

  @override
  void dispose() {
    _motivo.dispose();
    _observacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('Pedido ${widget.pedido.folio} · ${widget.pedido.nombreVisible}'),
        const SizedBox(height: 12),
        TextField(
          controller: _motivo,
          decoration: const InputDecoration(labelText: 'Motivo de cancelación'),
          maxLength: 255,
        ),
        TextField(
          controller: _observacion,
          decoration: const InputDecoration(
            labelText: 'Observación de reembolso (opcional)',
          ),
          maxLength: 255,
        ),
        SwitchListTile(
          value: _requiereReembolso,
          onChanged: _guardando
              ? null
              : (bool valor) => setState(() {
                  _requiereReembolso = valor;
                  // Sin reembolso no puede haber reembolso registrado
                  // manualmente (hallazgo 13).
                  if (!valor) _reembolsoRegistrado = false;
                }),
          title: const Text('Requiere reembolso'),
        ),
        SwitchListTile(
          value: _reembolsoRegistrado,
          // Queda apagado e inaccesible mientras no se requiera reembolso
          // (hallazgo 13).
          onChanged: (_guardando || !_requiereReembolso)
              ? null
              : (bool valor) => setState(() => _reembolsoRegistrado = valor),
          title: const Text('Reembolso registrado manualmente'),
        ),
        if (_error != null) _mensaje(_error!),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _guardando ? null : _cancelar,
            child: const Text('Confirmar cancelación'),
          ),
        ),
      ],
    );
  }

  Future<void> _cancelar() async {
    final motivo = _motivo.text.trim();
    final observacion = _observacion.text.trim();
    if (motivo.isEmpty || motivo.length > 255) {
      setState(() => _error = 'Escribe un motivo de hasta 255 caracteres.');
      return;
    }
    if (observacion.length > 255) {
      setState(
        () => _error = 'La observación no puede superar 255 caracteres.',
      );
      return;
    }
    setState(() {
      _error = null;
      _guardando = true;
    });
    try {
      await widget.alCancelar(<String, dynamic>{
        'motivoCancelacion': motivo,
        'requiereReembolso': _requiereReembolso,
        'reembolsoManualRegistrado': _reembolsoRegistrado,
        'observacionReembolso': observacion,
      });
    } on ExcepcionApi catch (fallo) {
      if (mounted) setState(() => _error = fallo.mensaje);
    } catch (fallo) {
      if (mounted) {
        setState(
          () =>
              _error = mensajeDeError(fallo, 'No se pudo cancelar el pedido.'),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }
}

class FormularioCancelacionCliente extends StatefulWidget {
  final Pedido pedido;
  final Future<void> Function(Map<String, dynamic> datos) alCancelar;

  const FormularioCancelacionCliente({
    super.key,
    required this.pedido,
    required this.alCancelar,
  });

  @override
  State<FormularioCancelacionCliente> createState() =>
      _FormularioCancelacionClienteState();
}

class _FormularioCancelacionClienteState
    extends State<FormularioCancelacionCliente> {
  late final TextEditingController _motivo;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _motivo = TextEditingController();
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('Pedido ${widget.pedido.folio}'),
        const SizedBox(height: 12),
        TextField(
          controller: _motivo,
          decoration: const InputDecoration(labelText: 'Motivo de cancelación'),
          maxLength: 255,
        ),
        if (_error != null) _mensaje(_error!),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _guardando ? null : _cancelar,
            child: const Text('Confirmar cancelación'),
          ),
        ),
      ],
    );
  }

  Future<void> _cancelar() async {
    final motivo = _motivo.text.trim();
    if (motivo.isEmpty || motivo.length > 255) {
      setState(() => _error = 'Escribe un motivo de hasta 255 caracteres.');
      return;
    }
    setState(() {
      _error = null;
      _guardando = true;
    });
    try {
      await widget.alCancelar(<String, dynamic>{'motivoCancelacion': motivo});
    } on ExcepcionApi catch (fallo) {
      if (mounted) setState(() => _error = fallo.mensaje);
    } catch (fallo) {
      if (mounted) {
        setState(
          () =>
              _error = mensajeDeError(fallo, 'No se pudo cancelar el pedido.'),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }
}

Widget _mensaje(String texto) {
  return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      texto,
      style: const TextStyle(
        color: TemaCafeteria.error,
        fontSize: TemaCafeteria.textoAyuda,
      ),
    ),
  );
}
