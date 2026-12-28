// Textos y números como los muestra el dashboard: español, punto de miles y coma decimal.

const _meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre',
    'noviembre', 'diciembre'];

/// 412300 → "412.300".
String miles(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// 84.25 → "84,3" (decimales fijos, sin ceros de más si [decimales] es 0).
String decimal(num n, [int decimales = 1]) => n.toStringAsFixed(decimales).replaceAll('.', ',');

/// Porcentaje como lo guarda la API (84.2 → "84,2 %"; 100 → "100 %").
String pct(num n) => '${n == n.roundToDouble() ? n.round() : decimal(n)} %';

/// "2 d 5 h", "5 h 12 min" o "12 min".
String duracion(Duration d) {
  if (d.inMilliseconds <= 0) return 'unos instantes';
  final dias = d.inDays, h = d.inHours % 24, m = d.inMinutes % 60;
  if (dias > 0) return '$dias d $h h';
  return h > 0 ? '$h h $m min' : '$m min';
}

/// "recién", "hace 12 min", "hace 3 h 5 min".
String hace(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'recién';
  if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
  return 'hace ${duracion(d)}';
}

/// "24 dic".
String fecha(DateTime t) => '${t.day} ${_meses[t.month - 1].substring(0, 3)}';

/// "2026-12".
String claveMes(DateTime t) => '${t.year}-${t.month.toString().padLeft(2, '0')}';

/// "2026-12" → "diciembre de 2026".
String nombreMes(String clave) {
  final p = clave.split('-');
  final mes = int.tryParse(p.length > 1 ? p[1] : '') ?? 1;
  return '${_meses[(mes - 1).clamp(0, 11)]} de ${p[0]}';
}

/// "★★☆".
String estrellasTexto(int n) => '${'★' * n.clamp(0, 3)}${'☆' * (3 - n.clamp(0, 3))}';

String plural(int n, String singular, [String? pluralTxt]) => n == 1 ? singular : (pluralTxt ?? '${singular}s');
