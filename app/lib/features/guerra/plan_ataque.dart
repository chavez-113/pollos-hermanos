import '../../core/models.dart';

/// Plan de ataque (planDeAtaque de Dashboard.html).
/// Nunca se asigna una base de TH más alto que el del atacante. Las bases rivales se recorren de la más fuerte a la
/// más débil y cada una va al jugador MÁS DÉBIL que todavía pueda atacarla (TH igual o mayor): así se asignan la
/// mayor cantidad de ataques posibles y los grandes no se gastan en bases bajas. Entre iguales, se respeta el orden
/// de posiciones, para que quede lo más parecido a un espejo.
({List<(JugadorGuerra, BaseRival?)> plan, List<BaseRival> sinAsignar}) planDeAtaque(
    List<JugadorGuerra> jugadores, List<BaseRival> rivales) {
  final libres = [...jugadores];
  final asignado = <String, BaseRival>{};
  final sinAsignar = <BaseRival>[];
  final orden = [...rivales]..sort((a, b) => b.th != a.th ? b.th - a.th : a.pos - b.pos);
  for (final base in orden) {
    final candidatos = libres.where((j) => j.th >= base.th).toList();
    if (candidatos.isEmpty) {
      sinAsignar.add(base);
      continue;
    }
    final minTH = candidatos.map((j) => j.th).reduce((a, b) => a < b ? a : b);
    final elegido = (candidatos.where((j) => j.th == minTH).toList()..sort((a, b) => a.pos - b.pos)).first;
    asignado[elegido.tag] = base;
    libres.remove(elegido);
  }
  final plan = ([...jugadores]..sort((a, b) => a.pos - b.pos)).map((j) => (j, asignado[j.tag])).toList();
  sinAsignar.sort((a, b) => a.pos - b.pos);
  return (plan: plan, sinAsignar: sinAsignar);
}

/// Alineación del rival de una guerra activa (null si todavía no se cargó).
RivalGuerra? rivalDe(DatosClan d, Guerra w) {
  for (final r in d.rivales) {
    if (r.rival == w.rival && r.inicio == w.inicio && r.miembros.isNotEmpty) return r;
  }
  return null;
}
