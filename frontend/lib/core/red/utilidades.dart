import 'dart:convert';

Map<String, dynamic> decodificarMapa(String cuerpo) {
  final datos = jsonDecode(cuerpo.isEmpty ? '{}' : cuerpo);
  if (datos is Map<String, dynamic>) return datos;
  return <String, dynamic>{};
}

List<dynamic> decodificarLista(String cuerpo) {
  final datos = jsonDecode(cuerpo.isEmpty ? '[]' : cuerpo);
  if (datos is List<dynamic>) return datos;
  return <dynamic>[];
}
