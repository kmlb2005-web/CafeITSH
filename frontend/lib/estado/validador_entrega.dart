import '../modelos/formato.dart';

class ValidadorEntrega {
  static const int aperturaHora = 8;
  static const int cierreHora = 20;
  static const int anticipacionMinutos = 10;
  static const int margenCierreMinutos = 15;

  /// Hora local de México (UTC-6) de la referencia indicada. Se delega en
  /// [Formato.ahoraEnMexico] para que exista una sola implementación en el
  /// proyecto.
  static DateTime ahoraEnMexico({DateTime? referencia}) =>
      Formato.ahoraEnMexico(referencia: referencia);

  static DateTime horaMinima({DateTime? ahora}) {
    final fecha = ahoraEnMexico(referencia: ahora);
    final apertura = DateTime(fecha.year, fecha.month, fecha.day, aperturaHora);
    final minimo = fecha.add(const Duration(minutes: anticipacionMinutos));
    return minimo.isBefore(apertura) ? apertura : minimo;
  }

  static DateTime horaMaxima({DateTime? ahora}) {
    final fecha = ahoraEnMexico(referencia: ahora);
    return DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
      cierreHora,
    ).subtract(const Duration(minutes: margenCierreMinutos));
  }

  static String? validar(DateTime entrega, {DateTime? ahora}) {
    final fecha = ahoraEnMexico(referencia: ahora);
    // `horaMinima` y `horaMaxima` aplican la conversión de zona horaria por
    // su cuenta: se les pasa la referencia cruda para no convertirla dos veces
    // (con una doble conversión la ventana de entrega sale mal en husos
    // distintos de UTC-6).
    final minimo = horaMinima(ahora: ahora);
    final maximo = horaMaxima(ahora: ahora);
    if (DateTime(
          entrega.year,
          entrega.month,
          entrega.day,
        ).isAtSameMomentAs(DateTime(fecha.year, fecha.month, fecha.day)) ==
        false) {
      return 'Los pedidos solo son del mismo día.';
    }
    if (entrega.isBefore(minimo)) {
      return 'La entrega debe ser al menos $anticipacionMinutos minutos después.';
    }
    if (entrega.isAfter(maximo)) {
      return 'La última hora de entrega es ${_formato(maximo)}.';
    }
    return null;
  }

  static List<DateTime> sugerencias({DateTime? ahora, int cantidad = 6}) {
    final minimo = horaMinima(ahora: ahora);
    final maximo = horaMaxima(ahora: ahora);
    final restante = 10 - minimo.minute % 10;
    var candidata = minimo.add(
      Duration(minutes: restante == 10 ? 0 : restante),
    );
    final resultado = <DateTime>[];
    while (!candidata.isAfter(maximo) && resultado.length < cantidad) {
      resultado.add(candidata);
      candidata = candidata.add(const Duration(minutes: 10));
    }
    return resultado;
  }

  static String _formato(DateTime fecha) {
    final dosDigitos = (int valor) => valor.toString().padLeft(2, '0');
    return '${dosDigitos(fecha.hour)}:${dosDigitos(fecha.minute)}';
  }
}
