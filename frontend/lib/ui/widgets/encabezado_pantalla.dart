import 'package:flutter/material.dart';

import '../tema.dart';
import 'iconos_cafeteria.dart';

/// Módulos con ilustración propia para el encabezado de cada pantalla.
enum ModuloIlustracion {
  inicio,
  pedidos,
  menuDia,
  productos,
  usuarios,
  administracion,
  reportes,
  caja,
  cocina,
  entregas,
  avisos,
  perfil,
  carrito,
  pago,
  pedidoListo,
  bienvenida,
}

/// Encabezado estándar de la aplicación (spec 014, unificado 10/12/2026):
/// todos los módulos comparten la identidad azul del módulo de Caja (specs
/// 015/016/017) — fondo `azulCaja`, título blanco, subtítulo blanco al 72 %,
/// ilustración adaptada sobre fondo oscuro e iconos blancos (volver, acciones)
/// — con esquinas inferiores rectas para que las bandas de pestañas
/// (`PestanasAzules`) se fusionen sin costuras. Cuando se define una franja
/// inferior (como la de Caja) o se pide `redondearInferior` (spec 022, para
/// los apartados sin pestañas) el borde inferior es redondeado.
///
/// Es configurables el título, el subtítulo, la ilustración, las acciones
/// (por ejemplo cerrar sesión) y una franja inferior (pestañas). El botón de
/// volver aparece solo cuando la ruta puede retroceder, así que se comporta
/// igual en pantallas raíz y en pantallas empujadas.
class EncabezadoPantalla extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final ModuloIlustracion ilustracion;
  final bool mostrarVolver;
  final List<Widget> acciones;
  final Widget? inferior;
  final EdgeInsetsGeometry padding;

  /// Tono opcional para sobrescribir el estilo unificado (fondo azul de Caja).
  /// Cuando se define, el módulo adquiere una identidad propia y la
  /// ilustración se adapta para verse sobre fondo oscuro.
  final Color? colorFondo;
  final Color? colorTitulo;
  final Color? colorSubtitulo;
  final Color? colorIcono;

  /// Cierra el banner con las esquinas inferiores redondeadas aunque no haya
  /// franja de pestañas (spec 022): los apartados sin pestañas comparten el
  /// mismo aspecto que «Pedidos archivados».
  final bool redondearInferior;

  const EncabezadoPantalla({
    super.key,
    required this.titulo,
    this.subtitulo,
    required this.ilustracion,
    this.mostrarVolver = true,
    this.acciones = const <Widget>[],
    this.inferior,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 8),
    this.colorFondo,
    this.colorTitulo,
    this.colorSubtitulo,
    this.colorIcono,
    this.redondearInferior = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool puedeVolver = mostrarVolver && Navigator.of(context).canPop();
    // Estilo unificado: identidad azul de Caja por defecto, con posibilidad de
    // sobrescribir cada tono si un módulo lo necesita.
    final Color fondo = colorFondo ?? TemaCafeteria.azulCaja;
    final Color tonoTitulo = colorTitulo ?? TemaCafeteria.blanco;
    final Color tonoSubtitulo =
        colorSubtitulo ?? TemaCafeteria.blanco.withValues(alpha: 0.72);
    final Color tonoIcono = colorIcono ?? TemaCafeteria.blanco;
    return SafeArea(
      bottom: false,
      child: Container(
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: inferior == null && !redondearInferior
              ? null
              : const BorderRadius.vertical(
                  bottom: Radius.circular(TemaCafeteria.radioTarjeta),
                ),
        ),
        child: Padding(
          padding: padding,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints restricciones) {
              final double ancho = restricciones.maxWidth;
              final bool compacto = ancho < 600;
              final double lado = ancho < 420
                  ? 64
                  : compacto
                  ? 80
                  : 120;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (puedeVolver) ...<Widget>[
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          tooltip: 'Volver',
                          icon: const Icon(IconosCafeteria.volver),
                          style: IconButton.styleFrom(
                            foregroundColor: tonoIcono,
                          ),
                        ),
                        const SizedBox(width: 2),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              titulo,
                              style: TextStyle(
                                color: tonoTitulo,
                                fontSize: compacto
                                    ? TemaCafeteria.textoTituloGrande
                                    : TemaCafeteria.textoDestacado,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                            if (subtitulo != null) ...<Widget>[
                              const SizedBox(height: 4),
                              Text(
                                subtitulo!,
                                style: TextStyle(
                                  color: tonoSubtitulo,
                                  fontSize: compacto
                                      ? TemaCafeteria.textoAyuda
                                      : TemaCafeteria.textoBoton,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      for (final Widget accion in acciones)
                        IconButtonTheme(
                          data: IconButtonThemeData(
                            style: IconButton.styleFrom(
                              foregroundColor: tonoIcono,
                            ),
                          ),
                          child: IconTheme.merge(
                            data: IconThemeData(color: tonoIcono),
                            child: accion,
                          ),
                        ),
                      const SizedBox(width: 8),
                      IlustracionModulo(
                        modulo: ilustracion,
                        lado: lado,
                        sobreOscuro: true,
                      ),
                    ],
                  ),
                  if (inferior != null) ...<Widget>[
                    const SizedBox(height: 10),
                    inferior!,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Ilustración decorativa del módulo: mismo estilo gráfico para todas las
/// pantallas (halos azules suaves, caja azul marino con icono blanco, insignia
/// circular y una chispa naranja). El proyecto no usa assets de ilustración,
/// así que se compone con los iconos y colores del tema.
class IlustracionModulo extends StatelessWidget {
  final ModuloIlustracion modulo;
  final double lado;

  /// Adapta los halos y el bloque principal para verse sobre un fondo oscuro
  /// (por ejemplo, la banda azul de Caja de la spec 015).
  final bool sobreOscuro;

  const IlustracionModulo({
    super.key,
    required this.modulo,
    required this.lado,
    this.sobreOscuro = false,
  });

  static const Map<ModuloIlustracion, (IconData, IconData)>
  _iconos = <ModuloIlustracion, (IconData, IconData)>{
    ModuloIlustracion.inicio: (
      IconosCafeteria.producto,
      IconosCafeteria.carrito,
    ),
    ModuloIlustracion.pedidos: (
      IconosCafeteria.pedidos,
      IconosCafeteria.archivo,
    ),
    ModuloIlustracion.menuDia: (
      IconosCafeteria.calendario,
      IconosCafeteria.producto,
    ),
    ModuloIlustracion.productos: (
      IconosCafeteria.producto,
      IconosCafeteria.agregar,
    ),
    ModuloIlustracion.usuarios: (
      IconosCafeteria.usuarios,
      IconosCafeteria.perfil,
    ),
    ModuloIlustracion.administracion: (
      IconosCafeteria.administracion,
      IconosCafeteria.usuarios,
    ),
    ModuloIlustracion.reportes: (IconosCafeteria.pedidos, IconosCafeteria.pago),
    ModuloIlustracion.caja: (IconosCafeteria.caja, IconosCafeteria.pago),
    ModuloIlustracion.cocina: (IconosCafeteria.cocina, IconosCafeteria.reloj),
    ModuloIlustracion.entregas: (
      IconosCafeteria.listo,
      IconosCafeteria.pedidos,
    ),
    ModuloIlustracion.avisos: (IconosCafeteria.campana, IconosCafeteria.listo),
    ModuloIlustracion.perfil: (
      IconosCafeteria.perfil,
      IconosCafeteria.usuarios,
    ),
    ModuloIlustracion.carrito: (IconosCafeteria.carrito, IconosCafeteria.pago),
    ModuloIlustracion.pago: (IconosCafeteria.pago, IconosCafeteria.reloj),
    ModuloIlustracion.pedidoListo: (
      IconosCafeteria.listo,
      IconosCafeteria.campana,
    ),
    ModuloIlustracion.bienvenida: (
      IconosCafeteria.producto,
      IconosCafeteria.usuarios,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (IconData principal, IconData insignia) = _iconos[modulo]!;
    final Color halo = sobreOscuro
        ? TemaCafeteria.blanco
        : TemaCafeteria.azulMarino;
    final Color bloque = sobreOscuro
        ? TemaCafeteria.blanco
        : TemaCafeteria.azulMarino;
    final Color iconoBloque = sobreOscuro
        ? TemaCafeteria.azulCaja
        : TemaCafeteria.blanco;
    final Color bordeClaro = sobreOscuro
        ? TemaCafeteria.blanco.withValues(alpha: 0.45)
        : TemaCafeteria.azulMarino.withValues(alpha: 0.25);
    return SizedBox(
      width: lado,
      height: lado * 0.85,
      child: Stack(
        children: <Widget>[
          Positioned(
            top: 0,
            left: 0,
            child: Container(
              width: lado * 0.55,
              height: lado * 0.55,
              decoration: BoxDecoration(
                color: halo.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: lado * 0.45,
              height: lado * 0.45,
              decoration: BoxDecoration(
                color: halo.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: lado * 0.12,
            bottom: lado * 0.08,
            child: Container(
              width: lado * 0.55,
              height: lado * 0.42,
              decoration: BoxDecoration(
                color: bloque,
                borderRadius: BorderRadius.circular(lado * 0.08),
              ),
              child: Icon(principal, color: iconoBloque, size: lado * 0.22),
            ),
          ),
          Positioned(
            top: lado * 0.1,
            left: lado * 0.28,
            child: Transform.rotate(
              angle: -0.12,
              child: Container(
                width: lado * 0.3,
                height: lado * 0.26,
                decoration: BoxDecoration(
                  color: TemaCafeteria.blanco,
                  borderRadius: BorderRadius.circular(lado * 0.03),
                  border: Border.all(color: bordeClaro),
                ),
                child: Icon(
                  IconosCafeteria.pedidos,
                  size: lado * 0.14,
                  color: TemaCafeteria.azulMarino.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          Positioned(
            right: lado * 0.04,
            bottom: lado * 0.06,
            child: Container(
              width: lado * 0.26,
              height: lado * 0.26,
              decoration: BoxDecoration(
                color: TemaCafeteria.blanco,
                shape: BoxShape.circle,
                border: Border.all(color: bordeClaro),
              ),
              child: Icon(
                insignia,
                size: lado * 0.14,
                color: TemaCafeteria.azulMarino,
              ),
            ),
          ),
          Positioned(
            top: lado * 0.06,
            right: lado * 0.22,
            child: Container(
              width: lado * 0.12,
              height: 4,
              transform: Matrix4.rotationZ(-0.5),
              decoration: BoxDecoration(
                color: TemaCafeteria.naranja,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
