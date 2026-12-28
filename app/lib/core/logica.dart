// Reglas compartidas por varias pantallas, portadas tal cual de Dashboard.html.

import 'format.dart';
import 'maximos.dart';
import 'models.dart';

/// Semáforo que usa toda la app: verde, amarillo (aviso), rojo, gris (sin datos).
enum Nivel { verde, amarillo, rojo, gris }

/// Participación (% de ataques usados): rojo < 40 · amarillo 40 a 79 · verde 80 o más.
const partVerde = 80, partAmarillo = 40;
Nivel colorParticipacion(int p) => p >= partVerde ? Nivel.verde : p >= partAmarillo ? Nivel.amarillo : Nivel.rojo;

const ordenRol = {'Líder': 0, 'Colíder': 1, 'Veterano': 2, 'Miembro': 3};
int rango(String rol) => ordenRol[rol] ?? 9;

// ─── Actividad ───
/// Si nunca se le detectó un cambio, los días cuentan desde que empezó el registro: son un mínimo ("7+").
String diasTxt(Miembro m) => '${m.dias}${m.ultimaActividad != null ? '' : '+'}';
bool actividadSinDatos(Miembro m) => m.dias == null || (m.ultimaActividad == null && m.dias! < 3);

class Actividad {
  const Actividad(this.nivel, this.titulo, this.detalle);
  final Nivel nivel;
  final String titulo, detalle;
}

/// Menos de 3 días activo · 3 a 6 poco activo · 7+ inactivo.
Actividad nivelActividad(Miembro m) {
  if (actividadSinDatos(m)) return const Actividad(Nivel.gris, 'Sin datos todavía', 'Todavía no se le ha visto actividad.');
  final cuando = m.ultimaActividad != null
      ? 'Último cambio detectado ${hace(m.ultimaActividad!)}'
      : 'Todavía no se le ha visto actividad.';
  if (m.dias! >= 7) return Actividad(Nivel.rojo, 'Inactivo · ${diasTxt(m)} días sin cambios', cuando);
  if (m.dias! >= 3) return Actividad(Nivel.amarillo, 'Poco activo · ${diasTxt(m)} días sin cambios', cuando);
  return Actividad(Nivel.verde, 'Activo', cuando);
}

// ─── Estadísticas de guerra ───
class Estadisticas {
  Estadisticas(List<RegistroJugador> lista)
      : guerras = lista.length,
        usados = lista.fold(0, (s, x) => s + (x.usados < x.disponibles ? x.usados : x.disponibles)),
        estrellas = lista.fold(0, (s, x) => s + x.estrellas),
        _disp = lista.fold(0, (s, x) => s + x.disponibles);
  final int guerras, usados, estrellas, _disp;
  int get perdidos => _disp - usados;
  int? get participacion => _disp > 0 ? (usados / _disp * 100).round() : null;
  double? get promedio => usados > 0 ? estrellas / usados : null;
}

/// Resumen de un miembro: guerras normales y de liga terminadas, actividad, héroes y participación.
class ResumenMiembro {
  ResumenMiembro(this.m, DatosClan d)
      : guerra = Estadisticas(_terminadas(d, m).where((x) => x.tipo == 'Normal').toList()),
        liga = Estadisticas(_terminadas(d, m).where((x) => x.tipo == 'Liga').toList()),
        act = nivelActividad(m),
        heroes = progresoHeroes(m).pct;

  static List<RegistroJugador> _terminadas(DatosClan d, Miembro m) =>
      (d.historial[m.tag] ?? const []).where((x) => x.terminada).toList();

  final Miembro m;
  final Estadisticas guerra, liga;
  final Actividad act;
  final int? heroes;
  int get perdidos => guerra.perdidos + liga.perdidos;
  double? get participacion {
    final disp = guerra.usados + guerra.perdidos + liga.usados + liga.perdidos;
    return disp > 0 ? (guerra.usados + liga.usados) / disp : null;
  }

  int? get participacionPct => participacion == null ? null : (participacion! * 100).round();
}

// ─── Héroes y ejército ───
const ordenHeroes = ['Barbarian King', 'Archer Queen', 'Minion Prince', 'Grand Warden', 'Royal Champion', 'Dragon Duke'];
const urlIconos = 'https://cdn.jsdelivr.net/gh/chiefpansancolt/clash-of-clans-data@main/images/home/';

int maximoEnTH(String api, int th) {
  final e = maximos[api];
  if (e == null || th < 1 || th > e.m.length) return 0;
  return e.m[th - 1];
}

class ProgresoItem {
  ProgresoItem(this.api, this.nombre, this.icono, this.nivel, this.max)
      : pct = max > 0 ? (nivel / max * 100).round().clamp(0, 100) : 0;
  final String api, nombre, icono;
  final int nivel, max, pct;
}

class ProgresoHeroes {
  ProgresoHeroes(this.heroes, this.pct);
  final List<ProgresoItem> heroes;

  /// % respecto al máximo de su TH (null si todavía no hay datos).
  final int? pct;
}

ProgresoHeroes progresoHeroes(Miembro m) {
  final apis = maximos.keys.where((k) => maximos[k]!.c == 'heroe').toList()
    ..sort((a, b) {
      int i(String x) => ordenHeroes.contains(x) ? ordenHeroes.indexOf(x) : 99;
      return i(a) - i(b);
    });
  final heroes = apis.where((h) => maximoEnTH(h, m.th) > 0).map((h) {
    return ProgresoItem(h, maximos[h]!.n, maximos[h]!.i, m.heroes[h] ?? 0, maximoEnTH(h, m.th));
  }).toList();
  final total = heroes.fold(0, (s, x) => s + x.max);
  final pct = m.heroes.isNotEmpty && total > 0
      ? (heroes.fold(0, (s, x) => s + (x.nivel < x.max ? x.nivel : x.max)) / total * 100).round()
      : null;
  return ProgresoHeroes(heroes, pct);
}

/// 90+ al día · 70+ algo atrasados · menos, muy atrasados.
(Nivel, String) estadoHeroes(int pct) => pct >= 90
    ? (Nivel.verde, 'Héroes al día')
    : pct >= 70
        ? (Nivel.amarillo, 'Héroes algo atrasados')
        : (Nivel.rojo, 'Héroes muy atrasados para su TH');

class CategoriaEjercito {
  CategoriaEjercito(this.c, this.nombre, this.items)
      : pct = items.isEmpty
            ? null
            : (items.fold(0, (s, x) => s + x.nivel) / items.fold(0, (s, x) => s + x.max) * 100).round();
  final String c, nombre;
  final List<ProgresoItem> items;
  final int? pct;
}

const categoriasEjercito = {'tropa': 'Tropas', 'hechizo': 'Hechizos', 'mascota': 'Mascotas', 'asedio': 'Máquinas de asedio'};

/// % de cada categoría respecto al máximo de su TH. Lo que todavía no desbloquea cuenta como nivel 0.
({bool tieneDatos, List<CategoriaEjercito> categorias}) progresoEjercito(Miembro m) {
  final cats = categoriasEjercito.entries.map((cat) {
    final items = maximos.entries.where((e) => e.value.c == cat.key && maximoEnTH(e.key, m.th) > 0).map((e) {
      final max = maximoEnTH(e.key, m.th);
      final nivel = (m.ejercito[e.key] ?? 0).clamp(0, max);
      return ProgresoItem(e.key, e.value.n, e.value.i, nivel, max);
    }).toList();
    return CategoriaEjercito(cat.key, cat.value, items);
  }).where((c) => c.items.isNotEmpty).toList();
  return (tieneDatos: m.ejercito.isNotEmpty, categorias: cats);
}

/// Promedio de héroes y de cada categoría del ejército disponible en su TH.
int? desarrolloTotal(Miembro m) {
  final ej = progresoEjercito(m);
  if (!ej.tieneDatos) return null;
  final partes = [progresoHeroes(m).pct, ...ej.categorias.map((c) => c.pct)].whereType<int>().toList();
  return partes.isEmpty ? null : (partes.reduce((a, b) => a + b) / partes.length).round();
}

// ─── Multicuentas ───
CuentaRef? principalDe(DatosClan d, String tag) {
  for (final x in d.multicuentas) {
    if (x.secundaria.tag == tag) return x.principal;
  }
  return null;
}

List<CuentaRef> secundariasDe(DatosClan d, String tag) =>
    d.multicuentas.where((x) => x.principal.tag == tag).map((x) => x.secundaria).toList();

bool esSecundaria(DatosClan d, String tag) => principalDe(d, tag) != null;

String textoMulticuenta(DatosClan d, String tag) {
  final p = principalDe(d, tag);
  if (p != null) return 'Cuenta secundaria de ${p.nombre}';
  final s = secundariasDe(d, tag);
  return s.isEmpty ? '' : 'También juega con ${s.map((x) => x.nombre).join(', ')}';
}

// ─── Ranked ───
const _palabrasLiga = {
  'Unranked': 'Sin clasificar', 'Skeleton': 'Esqueleto', 'Barbarian': 'Bárbaro', 'Archer': 'Arquera',
  'Wizard': 'Mago', 'Valkyrie': 'Valquiria', 'Witch': 'Bruja', 'Golem': 'Gólem', 'PEKKA': 'P.E.K.K.A',
  'Bronze': 'Bronce', 'Silver': 'Plata', 'Gold': 'Oro', 'Crystal': 'Cristal', 'Master': 'Maestro',
  'Champion': 'Campeón', 'Titan': 'Titán', 'Legend': 'Leyenda',
};

/// "Titan League 26" → "Liga Titán 26".
String nombreLiga(String nombre) {
  final m = RegExp(r'^(.+?) League\s*(.*)$').firstMatch(nombre);
  if (m == null) return _palabrasLiga[nombre] ?? nombre;
  final base = m[1]!.replaceAll('.', '');
  return 'Liga ${_palabrasLiga[base] ?? m[1]}${m[2]!.isNotEmpty ? ' ${m[2]}' : ''}';
}

/// El ID de la liga crece con el nivel; a igual liga, gana quien tiene más trofeos.
int ordenRanked(Miembro a, Miembro b) {
  final r = (b.ranked?.id ?? 0) - (a.ranked?.id ?? 0);
  return r != 0 ? r : b.trofeos - a.trofeos;
}

/// Inicio del registro: lo que pasó antes no se conoce.
DateTime? inicioRegistro(DatosClan d) {
  DateTime? min;
  for (final m in d.miembros) {
    final t = m.entrada ?? m.primeraVez;
    if (t != null && (min == null || t.isBefore(min))) min = t;
  }
  return min;
}

bool estabaDesdeInicio(DatosClan d, Miembro m) {
  final ini = inicioRegistro(d), t = m.entrada ?? m.primeraVez;
  return ini != null && t != null && t.difference(ini).inHours < 6;
}
