import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/estado/validador_entrega.dart';

/// Todas las fechas se construyen de forma explícita: la referencia viaja en
/// UTC (el validador la convierte a la hora local de México, UTC-6) y las
/// entregas se escriben como componentes locales, igual que las devuelve el
/// validador. Así el resultado no depende del huso de la máquina que ejecuta
/// las pruebas.
void main() {
  // 27/11/2026 a las 16:00 UTC equivale a las 10:00 de México.
  final referencia = DateTime.utc(2026, 11, 27, 16, 0);

  // Entregas del mismo 27/11/2026 en hora local de México.
  final entregaAntesDelMinimo = DateTime(2026, 11, 27, 10, 5);
  final entregaValida = DateTime(2026, 11, 27, 10, 10);
  final entregaDespuesDelCierre = DateTime(2026, 11, 27, 20, 0);

  test('hora mínima respeta 10 minutos de anticipación', () {
    final minima = ValidadorEntrega.horaMinima(ahora: referencia);
    expect(minima, DateTime(2026, 11, 27, 10, 10));
    expect(minima.hour, 10);
    expect(minima.minute, 10);
  });

  test('hora máxima resta el margen de cierre', () {
    expect(
      ValidadorEntrega.horaMaxima(ahora: referencia),
      DateTime(2026, 11, 27, 19, 45),
    );
  });

  test('valida entrega anticipada y dentro del cierre', () {
    expect(
      ValidadorEntrega.validar(entregaAntesDelMinimo, ahora: referencia),
      isNotNull,
    );
    expect(ValidadorEntrega.validar(entregaValida, ahora: referencia), isNull);
    expect(
      ValidadorEntrega.validar(entregaDespuesDelCierre, ahora: referencia),
      isNotNull,
    );
  });

  test('sugerencias empiezan en el siguiente múltiplo de diez', () {
    final sugerencias = ValidadorEntrega.sugerencias(
      ahora: referencia,
      cantidad: 3,
    );
    expect(sugerencias.first, DateTime(2026, 11, 27, 10, 10));
    expect(sugerencias.first.hour, 10);
    expect(sugerencias.first.minute, 10);
    expect(sugerencias.length, 3);
  });
}
