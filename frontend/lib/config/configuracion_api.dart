import 'package:flutter/foundation.dart';

class ConfiguracionApi {
  /// Se puede sobrescribir en la compilación con
  /// `--dart-define=API_BASE_URL=http://IP:8081` (spec 018).
  static const String _urlDefinida = String.fromEnvironment('API_BASE_URL');

  static String get urlBase => urlBasePara(
    esWeb: kIsWeb,
    plataforma: defaultTargetPlatform,
    urlDefinida: _urlDefinida,
  );

  /// Resuelve la URL base según la plataforma (spec 018): el define siempre
  /// gana; en web se usa `localhost`; el emulador Android necesita `10.0.2.2`
  /// porque `localhost` apunta al propio dispositivo.
  static String urlBasePara({
    required bool esWeb,
    required TargetPlatform plataforma,
    String urlDefinida = '',
  }) {
    if (urlDefinida.isNotEmpty) return urlDefinida;
    if (esWeb) return 'http://localhost:8081';
    if (plataforma == TargetPlatform.android) return 'http://10.0.2.2:8081';
    return 'http://localhost:8081';
  }

  /// Compone la URI de una ruta sobre la URL base. Se recorta cualquier
  /// barra final de la base para que un `--dart-define=API_BASE_URL=http://IP:8081/`
  /// no produzca `//api/...` (404).
  static Uri uri(String ruta) {
    final base = urlBase.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base$ruta');
  }
}
