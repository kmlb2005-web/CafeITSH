class Formato {
  static String dinero(double valor) => '\$${valor.toStringAsFixed(2)}';

  static DateTime ahoraEnMexico({DateTime? referencia}) {
    final fecha = (referencia ?? DateTime.now()).toUtc().add(
      const Duration(hours: -6),
    );
    return DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
      fecha.hour,
      fecha.minute,
      fecha.second,
      fecha.millisecond,
    );
  }

  static String fechaOperativa({DateTime? referencia}) {
    final fecha = ahoraEnMexico(referencia: referencia);
    final dos = (int valor) => valor.toString().padLeft(2, '0');
    return '${fecha.year}-${dos(fecha.month)}-${dos(fecha.day)}';
  }

  static String fechaHora(DateTime? fecha) {
    if (fecha == null) return 'Sin definir';
    final dos = (int valor) => valor.toString().padLeft(2, '0');
    return '${dos(fecha.day)}/${dos(fecha.month)} ${dos(fecha.hour)}:${dos(fecha.minute)}';
  }

  static String horaConSegundos(DateTime? fecha) {
    if (fecha == null) return 'Sin definir';
    final dos = (int valor) => valor.toString().padLeft(2, '0');
    return '${dos(fecha.hour)}:${dos(fecha.minute)}:${dos(fecha.second)}';
  }
}
