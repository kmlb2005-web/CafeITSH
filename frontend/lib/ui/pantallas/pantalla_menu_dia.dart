import 'package:flutter/material.dart';

import '../../core/red/excepciones.dart';
import '../../modelos/formato.dart';
import '../../modelos/menu_del_dia.dart';
import '../../modelos/producto.dart';
import '../../repositorios/repositorio_menu.dart';
import '../tema.dart';
import '../widgets/encabezado_pantalla.dart';
import '../widgets/iconos_cafeteria.dart';
import '../widgets/panel_estado.dart';

class PantallaMenuDia extends StatefulWidget {
  final RepositorioMenu repositorio;

  const PantallaMenuDia({super.key, required this.repositorio});

  @override
  State<PantallaMenuDia> createState() => _PantallaMenuDiaState();
}

class _PantallaMenuDiaState extends State<PantallaMenuDia> {
  final TextEditingController _fecha = TextEditingController();
  MenuDelDia? _menu;
  List<Producto> _catalogo = const <Producto>[];
  bool _cargando = true;

  /// Solo fallos de carga (GET); se pintan en `PanelEstado` con reintentar.
  /// Las validaciones y los errores de escritura van a `_mostrarAviso` para
  /// que no sustituyan el contenido ya cargado.
  String? _errorCarga;

  /// Muestra un aviso sin sustituir el contenido de la pantalla.
  void _mostrarAviso(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  void initState() {
    super.initState();
    _fecha.text = Formato.fechaOperativa();
    _cargar();
  }

  @override
  void dispose() {
    _fecha.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final fecha = _fecha.text.trim();
    if (!_fechaValida(fecha)) {
      _mostrarAviso('Escribe una fecha válida AAAA-MM-DD.');
      return;
    }
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final resultados = await Future.wait<dynamic>(<Future<dynamic>>[
        widget.repositorio.menuDelDia(fecha),
        widget.repositorio.listarProductosAdministracion(),
      ]);
      final publicado = resultados[0] as MenuDelDia?;
      final menu = publicado ?? (_menu?.fecha == fecha ? _menu : null);
      final productos = menu == null
          ? const <Producto>[]
          : await widget.repositorio.listarProductosMenu(menu.id);
      if (!mounted) return;
      setState(() {
        _catalogo = resultados[1] as List<Producto>;
        _menu = menu == null
            ? null
            : MenuDelDia(
                id: menu.id,
                fecha: menu.fecha,
                publicado: menu.publicado,
                productos: productos,
              );
        _cargando = false;
      });
    } catch (fallo) {
      if (!mounted) return;
      setState(() {
        _errorCarga = mensajeDeError(
          fallo,
          'No se pudo cargar el menú del día.',
        );
        _cargando = false;
      });
    }
  }

  bool _fechaValida(String fecha) =>
      RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(fecha);

  Future<void> _asignarMenu(MenuDelDia menu) async {
    final productos = await widget.repositorio.listarProductosMenu(menu.id);
    if (!mounted) return;
    setState(() {
      _menu = MenuDelDia(
        id: menu.id,
        fecha: menu.fecha,
        publicado: menu.publicado,
        productos: productos,
      );
      _errorCarga = null;
      _cargando = false;
    });
  }

  Future<void> _crear() async {
    final fecha = _fecha.text.trim();
    if (!_fechaValida(fecha)) {
      _mostrarAviso('Escribe una fecha válida AAAA-MM-DD.');
      return;
    }
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      await _asignarMenu(await widget.repositorio.crearMenu(fecha));
    } catch (fallo) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarAviso(mensajeDeError(fallo, 'No se pudo crear el menú.'));
    }
  }

  Future<void> _publicar() async {
    final menu = _menu;
    if (menu == null) return;
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      await _asignarMenu(await widget.repositorio.publicarMenu(menu.id));
    } catch (fallo) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarAviso(mensajeDeError(fallo, 'No se pudo publicar el menú.'));
    }
  }

  Future<void> _agregar() async {
    final menu = _menu;
    if (menu == null) return;
    final disponibles = _catalogo
        .where(
          (Producto producto) =>
              producto.activo &&
              !menu.productos.any(
                (Producto actual) => actual.id == producto.id,
              ),
        )
        .toList();
    if (disponibles.isEmpty) {
      _mostrarAviso(
        _catalogo.any((Producto producto) => producto.activo)
            ? 'Todos los productos ya están en el menú.'
            : 'No hay productos activos disponibles para agregar.',
      );
      return;
    }
    Producto? seleccionado = disponibles.first;
    String precioTexto = '';
    String? errorPrecio;
    bool especial = false;
    bool disponible = true;
    final resultado = await showDialog<bool>(
      context: context,
      builder: (BuildContext contexto) => StatefulBuilder(
        builder:
            (BuildContext contexto, void Function(void Function()) actualizar) {
              return AlertDialog(
                title: const Text('Agregar producto al menú'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      DropdownButtonFormField<Producto>(
                        initialValue: seleccionado,
                        decoration: const InputDecoration(
                          labelText: 'Producto',
                        ),
                        items: disponibles
                            .map(
                              (Producto producto) => DropdownMenuItem<Producto>(
                                value: producto,
                                child: Text(producto.nombre),
                              ),
                            )
                            .toList(),
                        onChanged: (Producto? valor) {
                          if (valor != null) {
                            actualizar(() => seleccionado = valor);
                          }
                        },
                      ),
                      TextField(
                        onChanged: (String valor) {
                          precioTexto = valor;
                          if (errorPrecio != null) {
                            actualizar(() => errorPrecio = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Precio',
                          errorText: errorPrecio,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      SwitchListTile(
                        value: especial,
                        title: const Text('Especial'),
                        onChanged: (bool valor) =>
                            actualizar(() => especial = valor),
                      ),
                      SwitchListTile(
                        value: disponible,
                        title: const Text('Disponible'),
                        onChanged: (bool valor) =>
                            actualizar(() => disponible = valor),
                      ),
                    ],
                  ),
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(contexto).pop(false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (!_precioValido(precioTexto)) {
                        actualizar(
                          () => errorPrecio = 'Escribe un precio válido con hasta dos decimales.',
                        );
                        return;
                      }
                      Navigator.of(contexto).pop(true);
                    },
                    child: const Text('Agregar'),
                  ),
                ],
              );
            },
      ),
    );
    if (resultado != true || seleccionado == null) return;
    final valor = double.tryParse(precioTexto.trim());
    if (valor == null || valor < 0 || !_precioValido(precioTexto)) {
      _mostrarAviso('Escribe un precio válido con hasta dos decimales.');
      return;
    }
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final productoId = seleccionado!.id;
      await widget.repositorio.agregarProductoMenu(menu.id, <String, dynamic>{
        'productoId': productoId,
        'precio': valor,
        'especial': especial,
        'disponible': disponible,
      });
      await _asignarMenu(menu);
    } catch (fallo) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarAviso(mensajeDeError(fallo, 'No se pudo agregar el producto.'));
    }
  }

  Future<void> _editar(Producto producto) async {
    final menu = _menu;
    if (menu == null) return;
    String precioTexto = producto.precio.toString();
    String? errorPrecio;
    bool especial = producto.especial;
    bool disponible = producto.disponible;
    final resultado = await showDialog<bool>(
      context: context,
      builder: (BuildContext contexto) => StatefulBuilder(
        builder:
            (BuildContext contexto, void Function(void Function()) actualizar) {
              return AlertDialog(
                title: Text('Editar ${producto.nombre}'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextFormField(
                        initialValue: precioTexto,
                        onChanged: (String valor) {
                          precioTexto = valor;
                          if (errorPrecio != null) {
                            actualizar(() => errorPrecio = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Precio',
                          errorText: errorPrecio,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      SwitchListTile(
                        value: especial,
                        title: const Text('Especial'),
                        onChanged: (bool valor) =>
                            actualizar(() => especial = valor),
                      ),
                      SwitchListTile(
                        value: disponible,
                        title: const Text('Disponible'),
                        onChanged: (bool valor) =>
                            actualizar(() => disponible = valor),
                      ),
                    ],
                  ),
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(contexto).pop(false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (!_precioValido(precioTexto)) {
                        actualizar(
                          () => errorPrecio = 'Escribe un precio válido con hasta dos decimales.',
                        );
                        return;
                      }
                      Navigator.of(contexto).pop(true);
                    },
                    child: const Text('Guardar'),
                  ),
                ],
              );
            },
      ),
    );
    if (resultado != true) return;
    final valor = double.tryParse(precioTexto.trim());
    if (valor == null || valor < 0 || !_precioValido(precioTexto)) {
      _mostrarAviso('Escribe un precio válido con hasta dos decimales.');
      return;
    }
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      await widget.repositorio.actualizarProductoMenu(
        menu.id,
        producto.id,
        <String, dynamic>{
          'precio': valor,
          'especial': especial,
          'disponible': disponible,
        },
      );
      await _asignarMenu(menu);
    } catch (fallo) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarAviso(
        mensajeDeError(fallo, 'No se pudo actualizar el producto.'),
      );
    }
  }

  /// Valida el precio con la misma regla que los formularios del módulo:
  /// número no negativo con hasta dos decimales.
  bool _precioValido(String texto) {
    final limpio = texto.trim();
    final valor = double.tryParse(limpio);
    return valor != null &&
        valor >= 0 &&
        RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(limpio);
  }

  @override
  Widget build(BuildContext context) {
    final menu = _menu;
    return Scaffold(
      backgroundColor: TemaCafeteria.fondo,
      body: Column(
        children: <Widget>[
          const EncabezadoPantalla(
            titulo: 'Menú del día',
            subtitulo: 'Publica y ajusta el menú de hoy',
            ilustracion: ModuloIlustracion.menuDia,
            redondearInferior: true,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  TextField(
                    controller: _fecha,
                    decoration: const InputDecoration(
                      labelText: 'Fecha',
                      hintText: 'AAAA-MM-DD',
                    ),
                    keyboardType: TextInputType.datetime,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _cargando ? null : _cargar,
                        icon: const Icon(IconosCafeteria.buscar),
                        label: const Text('Consultar'),
                      ),
                      OutlinedButton.icon(
                        onPressed: menu == null && !_cargando ? _crear : null,
                        icon: const Icon(IconosCafeteria.agregar),
                        label: const Text('Crear menú'),
                      ),
                      FilledButton.icon(
                        onPressed: menu != null && !menu.publicado && !_cargando
                            ? _publicar
                            : null,
                        icon: const Icon(IconosCafeteria.listo),
                        label: const Text('Publicar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PanelEstado(
                    cargando: _cargando,
                    error: _errorCarga,
                    mensajeVacio: menu == null
                        ? 'No hay menú para la fecha seleccionada.'
                        : '',
                    alReintentar: _errorCarga == null ? null : _cargar,
                    child: menu == null
                        ? const SizedBox.shrink()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    'Menú ${menu.fecha} · '
                                    '${menu.publicado ? 'Publicado' : 'Sin publicar'}',
                                    style: const TextStyle(
                                      color: TemaCafeteria.azulMarino,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: FilledButton.icon(
                                  onPressed: _cargando ? null : _agregar,
                                  icon: const Icon(IconosCafeteria.agregar),
                                  label: const Text('Agregar producto'),
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Cuadrícula responsiva, igual que en el resto del
                              // módulo de administración (1, 2 o 3 columnas).
                              LayoutBuilder(
                                builder: (BuildContext context, BoxConstraints limites) {
                                  final columnas = limites.maxWidth >= 1100
                                      ? 3
                                      : limites.maxWidth >= 700
                                      ? 2
                                      : 1;
                                  final anchoDisponible =
                                      limites.maxWidth - 12 * (columnas - 1);
                                  final anchoTarjeta =
                                      columnas == 1 || anchoDisponible <= 0
                                      ? limites.maxWidth
                                      : anchoDisponible / columnas;
                                  return Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: menu.productos
                                        .map(
                                          (Producto producto) => SizedBox(
                                            width: anchoTarjeta,
                                            child: Card(
                                              child: ListTile(
                                                leading: const Icon(
                                                  IconosCafeteria.producto,
                                                ),
                                                title: Text(
                                                  '${producto.nombre}${producto.especial ? ' · Especial' : ''}',
                                                ),
                                                subtitle: Text(
                                                  '${Formato.dinero(producto.precio)} · '
                                                  '${producto.disponible ? 'Disponible' : 'No disponible'}',
                                                ),
                                                trailing: IconButton(
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                  ),
                                                  tooltip: 'Editar producto del menú',
                                                  onPressed: _cargando
                                                      ? null
                                                      : () => _editar(producto),
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  );
                                },
                              ),
                            ],
                          ),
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
