import 'package:flutter/foundation.dart';

/// Plataforma de destino de esta compilación (spec 018).
///
/// - [cliente]: app instalable del cliente (APK Android y PWA del cliente).
/// - [panel]: web interna para ADMIN, CAJA y COCINA.
enum ModoAplicacion { cliente, panel }

class ModoApp {
  const ModoApp._();

  /// Se define en la compilación con
  /// `--dart-define=MODO_APP=cliente|panel` (spec 018).
  static const String _modoDefinido = String.fromEnvironment('MODO_APP');

  /// Sin definición explícita: la app nativa es del cliente y la web es el
  /// panel interno, de modo que el uso de desarrollo actual no cambia.
  static ModoAplicacion get actual {
    if (_modoDefinido == 'cliente') return ModoAplicacion.cliente;
    if (_modoDefinido == 'panel') return ModoAplicacion.panel;
    return kIsWeb ? ModoAplicacion.panel : ModoAplicacion.cliente;
  }

  static bool get esCliente => actual == ModoAplicacion.cliente;

  static bool get esPanel => actual == ModoAplicacion.panel;
}
