import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/estado/validador_entrega.dart';

void main() {
  final referencia = DateTime.utc(2026, 11, 27, 16, 0);

  test('hora mínima respeta 10 minutos de anticipación', () {
    final minima = ValidadorEntrega.horaMinima(ahora: referencia);
    expect(minima.hour, 10);
    expect(minima.minute, 10);
  });

  test('valida entrega anticipada y dentro del cierre', () {
    expect(
      ValidadorEntrega.validar(
        DateTime(2026, 11, 27, 10, 5),
        ahora: referencia,
      ),
      isNotNull,
    );
    expect(
      ValidadorEntrega.validar(
        DateTime(2026, 11, 27, 10, 10),
        ahora: referencia,
      ),
      isNull,
    );
    expect(
      ValidadorEntrega.validar(
        DateTime(2026, 11, 27, 20, 0),
        ahora: referencia,
      ),
      isNotNull,
    );
  });

  test('sugerencias empiezan en el siguiente múltiplo de diez', () {
    final sugerencias = ValidadorEntrega.sugerencias(
      ahora: referencia,
      cantidad: 3,
    );
    expect(sugerencias.first.hour, 10);
    expect(sugerencias.first.minute, 10);
    expect(sugerencias.length, 3);
  });
}
