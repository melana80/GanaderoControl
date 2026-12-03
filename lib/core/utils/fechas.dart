class Fechas {
  Fechas._();

  static String calcularEdad(String fechaNacimiento) {
    final nacimiento = _parsear(fechaNacimiento);
    if (nacimiento == null) return '—';
    final ahora = DateTime.now();
    if (nacimiento.isAfter(ahora)) return '—';

    var anios = ahora.year - nacimiento.year;
    var meses = ahora.month - nacimiento.month;
    if (ahora.day < nacimiento.day) meses--;
    if (meses < 0) {
      anios--;
      meses += 12;
    }
    if (anios > 0 && meses > 0) return '$anios años $meses meses';
    if (anios > 0) return '$anios años';
    return '$meses meses';
  }

  static String partosPorAnio(int partos, String fechaNacimiento) {
    if (partos <= 0) return 'No aplica';
    final nacimiento = _parsear(fechaNacimiento);
    if (nacimiento == null) return '—';
    final anios = _edadEnMeses(nacimiento) / 12.0;
    if (anios <= 0.0) return '—';
    return (partos / anios).toStringAsFixed(2);
  }

  static int _edadEnMeses(DateTime nacimiento) {
    final ahora = DateTime.now();
    var meses =
        (ahora.year - nacimiento.year) * 12 + (ahora.month - nacimiento.month);
    if (ahora.day < nacimiento.day) meses--;
    return meses < 0 ? 0 : meses;
  }

  static DateTime? _parsear(String fecha) {
    if (fecha.trim().isEmpty) return null;
    return DateTime.tryParse(fecha.trim());
  }
}
