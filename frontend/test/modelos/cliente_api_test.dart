import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/core/red/cliente_api.dart';

void main() {
  test('agrega Content-Type cuando la petición lleva cuerpo', () {
    final cabeceras = cabecerasParaCuerpo(<String, String>{
      'Authorization': 'Bearer token',
    }, '{}');

    expect(cabeceras['Authorization'], 'Bearer token');
    expect(cabeceras['Content-Type'], 'application/json');
  });

  test('respeta un Content-Type existente sin importar mayúsculas', () {
    final cabeceras = cabecerasParaCuerpo(<String, String>{
      'content-type': 'application/json; charset=utf-8',
    }, '{}');

    expect(cabeceras['content-type'], 'application/json; charset=utf-8');
    expect(cabeceras.containsKey('Content-Type'), isFalse);
  });

  test('no agrega Content-Type cuando no hay cuerpo', () {
    final cabeceras = cabecerasParaCuerpo(<String, String>{}, null);
    expect(cabeceras, isEmpty);
  });
}
