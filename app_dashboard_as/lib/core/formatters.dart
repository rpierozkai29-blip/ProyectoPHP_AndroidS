/// Formateo de números en estilo peruano (S/ 1,234.50).
class Fmt {
  static double n(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  static String _miles(String entero) {
    final neg = entero.startsWith('-');
    final digits = neg ? entero.substring(1) : entero;
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return '${neg ? '-' : ''}$buf';
  }

  /// 1234.5 -> "S/ 1,234.50"
  static String soles(dynamic v, {int decimales = 2}) {
    final s = n(v).toStringAsFixed(decimales);
    final partes = s.split('.');
    final dec = partes.length > 1 ? '.${partes[1]}' : '';
    return 'S/ ${_miles(partes[0])}$dec';
  }

  /// 1234 -> "1,234"
  static String entero(dynamic v) => _miles(n(v).round().toString());

  /// 83.4 -> "83.4%"
  static String porcentaje(dynamic v) => '${n(v).toStringAsFixed(1)}%';

  /// Formato corto para ejes y KPIs: 1.3M, 45.2k, 980
  static String compacto(dynamic v, {String prefijo = ''}) {
    final x = n(v);
    final abs = x.abs();
    String r;
    if (abs >= 1e6) {
      r = '${(x / 1e6).toStringAsFixed(abs >= 1e7 ? 0 : 1)}M';
    } else if (abs >= 1e3) {
      r = '${(x / 1e3).toStringAsFixed(abs >= 1e4 ? 0 : 1)}k';
    } else {
      r = x == x.roundToDouble() ? x.toInt().toString() : x.toStringAsFixed(1);
    }
    return '$prefijo$r';
  }

  /// "2026-10-07" -> "07/10/2026"
  static String fecha(dynamic v) {
    final s = v?.toString() ?? '';
    if (s.length < 10) return s;
    final p = s.substring(0, 10).split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : s;
  }

  /// Quita espacios repetidos y capitaliza nombres en minúsculas/mayúsculas.
  static String nombre(dynamic v) {
    final s = (v?.toString() ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return 'Sin nombre';
    return s;
  }
}
