class ConfiguracionApi {
  static const String urlBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8081',
  );

  static Uri uri(String ruta) => Uri.parse('$urlBase$ruta');
}
