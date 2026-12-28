// Reglas de rango (Veterano y Colíder) y semanas de un jugador, portadas de Dashboard.html.
// Las usan el perfil (tarjetaRango, semana a semana), Comparar y la zona de líderes.

import '../../core/format.dart';
import '../../core/logica.dart';
import '../../core/models.dart';

/// Veterano: 1 mes seguido en el clan, participación 80%+ y 5 ataques de capital.
/// Baja si pierde ataques en sus 2 últimas guerras o pasa más de 5 días sin actividad.
class ReglasVeterano {
  static const diasClan = 30, capital = 5, guerrasBajar = 2, diasInactivo = 5;
}

class ReglasColider {
  static const participacion = 100, capital = 5, ataquesCapital = 6, donaciones = 1000, diasClan = 30,
      diasPrueba = 30, maximo = 4, semanasBajar = 2, semanasVer = 4;
}

/// Gestión del clan: guerras mínimas registradas para salir en "Destacados".
const minGuerrasDestacado = 3;

/// Semana de lunes a domingo.
class Semana {
  Semana(this.ini, this.fin, this.enCurso);
  final DateTime ini, fin;
  final bool enCurso;
}

/// La semana en curso y las [cantidad] anteriores, de la más reciente a la más antigua.
List<Semana> semanasRecientes(int cantidad) {
  final hoy = DateTime.now();
  final lunes = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
  return List.generate(cantidad + 1, (i) {
    final ini = DateTime(lunes.year, lunes.month, lunes.day - 7 * i);
    return Semana(ini, DateTime(ini.year, ini.month, ini.day + 7), i == 0);
  });
}

/// Cómo le fue en una semana: % de ataques de guerra/liga y ataques de capital.
/// ok = true (cumplió), false (no cumplió) o null (nada que medir).
class SemanaJugador {
  SemanaJugador({required this.s, this.ok, this.antes, this.pct, this.usados = 0, this.disp = 0, this.cap});
  final Semana s;
  final bool? ok;
  final String? antes;
  final int? pct, cap;
  final int usados, disp;
}

SemanaJugador semanaJugador(DatosClan d, Miembro m, Semana s, DateTime? registro) {
  final entrada = m.entrada ?? m.primeraVez;
  if ((registro != null && !s.fin.isAfter(registro)) || (entrada != null && !s.fin.isAfter(entrada))) {
    final noEstaba = !estabaDesdeInicio(d, m) && entrada != null && !s.fin.isAfter(entrada);
    return SemanaJugador(s: s, antes: noEstaba ? 'Todavía no estaba en el clan' : 'Sin datos de esa semana');
  }
  final guerras = (d.historial[m.tag] ?? const <RegistroJugador>[])
      .where((x) => x.terminada && x.inicio != null && !x.inicio!.isBefore(s.ini) && x.inicio!.isBefore(s.fin));
  var disp = 0, usados = 0;
  for (final x in guerras) {
    disp += x.disponibles;
    usados += x.usados < x.disponibles ? x.usados : x.disponibles;
  }
  final pctSemana = disp > 0 ? (usados / disp * 100).round() : null;
  FinDeSemana? finde;
  for (final c in d.capital) {
    if (c.inicio != null && !c.inicio!.isBefore(s.ini) && c.inicio!.isBefore(s.fin) && c.participantes.isNotEmpty) {
      finde = c;
      break;
    }
  }
  final cap = finde == null ? null : ataquesCapital(finde, m.tag);
  final checks = [
    if (pctSemana != null) pctSemana >= partVerde,
    if (cap != null) cap >= ReglasColider.capital,
  ];
  return SemanaJugador(
    s: s,
    ok: checks.isEmpty ? null : checks.every((x) => x),
    pct: pctSemana,
    usados: usados,
    disp: disp,
    cap: cap,
  );
}

int ataquesCapital(FinDeSemana c, String tag) {
  for (final p in c.participantes) {
    if (p.tag == tag) return p.ataques;
  }
  return 0;
}

/// Semanas seguidas sin cumplir, desde la más reciente terminada.
int rachaSinCumplir(List<SemanaJugador> semanas) {
  var racha = 0;
  for (final h in semanas.where((h) => !h.s.enCurso && h.ok != null)) {
    if (h.ok!) break;
    racha++;
  }
  return racha;
}

/// Datos comunes para evaluar los rangos.
class ContextoRangos {
  ContextoRangos(DatosClan d)
      : registro = inicioRegistro(d),
        fin = d.capital.where((c) => c.estado == 'Terminado' && c.participantes.isNotEmpty).firstOrNull,
        enCurso = d.capital.where((c) => c.enCurso).firstOrNull,
        // Mientras nadie esté marcado en el grupo de WhatsApp, ese requisito no cuenta
        hayWhatsapp = d.miembros.any((x) => x.whatsapp),
        semanas = semanasRecientes(ReglasColider.semanasVer);
  final DateTime? registro;
  final FinDeSemana? fin, enCurso;
  final bool hayWhatsapp;
  final List<Semana> semanas;
}

/// Requisito: ok = cumple / no cumple / null (no se puede medir todavía).
class Requisito {
  Requisito(this.ok, this.texto);
  final bool? ok;
  final String texto;
}

class Continuidad {
  Continuidad(this.dias, this.antiguo, this.texto);
  final int? dias;
  final bool antiguo;
  final String texto;
}

/// Días seguidos en el clan desde su última entrada (si se fue y volvió, desde que volvió).
Continuidad diasContinuos(DatosClan d, Miembro m, ContextoRangos ctx) {
  DateTime? ultima;
  for (final x in d.movimientos) {
    if (x.tag == m.tag && x.tipo != 'Se fue' && x.fecha != null && (ultima == null || x.fecha!.isAfter(ultima))) {
      ultima = x.fecha;
    }
  }
  if (ultima == null && estabaDesdeInicio(d, m)) {
    return Continuidad(null, true, 'desde antes del ${ctx.registro != null ? fecha(ctx.registro!) : '—'}');
  }
  final desde = ultima ?? m.entrada ?? m.primeraVez;
  final dias = desde == null ? null : DateTime.now().difference(desde).inDays;
  return Continuidad(dias, false, dias == null ? 'sin datos' : '$dias días seguidos');
}

Requisito reqCapital(Miembro m, ContextoRangos ctx, int minimo) {
  if (ctx.fin == null) return Requisito(null, 'capital sin datos');
  final a = ataquesCapital(ctx.fin!, m.tag), b = ctx.enCurso == null ? 0 : ataquesCapital(ctx.enCurso!, m.tag);
  final cap = a > b ? a : b;
  return Requisito(cap >= minimo, 'capital $cap/${ReglasColider.ataquesCapital}');
}

/// Guerras y rondas de liga terminadas del último mes: ¿usó todos sus ataques?
Requisito reqAtaques(DatosClan d, Miembro m) {
  final g = (d.historial[m.tag] ?? const <RegistroJugador>[]).where((x) =>
      x.terminada && x.inicio != null && DateTime.now().difference(x.inicio!).inDays < 30);
  var disp = 0, usados = 0;
  for (final x in g) {
    disp += x.disponibles;
    usados += x.usados < x.disponibles ? x.usados : x.disponibles;
  }
  return Requisito(disp > 0 ? usados == disp : null, disp > 0 ? '$usados/$disp ataques' : 'sin guerras este mes');
}

class Evaluacion {
  Evaluacion(this.x, this.req)
      : cumple = req.where((r) => r.ok != null).every((r) => r.ok!),
        cuantos = req.where((r) => r.ok == true).length,
        total = req.where((r) => r.ok != null).length;
  final ResumenMiembro x;
  final List<Requisito> req;
  final bool cumple;
  final int cuantos, total;

  /// Solo Veterano: motivos para bajar a Miembro y si ya había bajado antes (expulsión).
  List<String> motivos = const [];
  bool reincide = false;

  /// Solo Colíder: días en prueba, semanas y racha sin cumplir.
  int? prueba;
  List<SemanaJugador> historia = const [];
  int racha = 0;

  /// verde si cumple, amarillo si le falta uno, rojo si le faltan más.
  Nivel get nivel => cumple ? Nivel.verde : cuantos == total - 1 ? Nivel.amarillo : Nivel.rojo;
}

/// Más requisitos cumplidos primero; a igualdad, por nombre.
int ordenRango(Evaluacion a, Evaluacion b) {
  final c = b.cuantos - a.cuantos;
  return c != 0 ? c : a.x.m.nombre.toLowerCase().compareTo(b.x.m.nombre.toLowerCase());
}

Evaluacion evaluarVeterano(DatosClan d, ResumenMiembro x, ContextoRangos ctx) {
  final m = x.m;
  final cont = diasContinuos(d, m, ctx);
  final p = x.participacionPct;
  final e = Evaluacion(x, [
    Requisito(cont.antiguo || (cont.dias != null && cont.dias! >= ReglasVeterano.diasClan), cont.texto),
    Requisito(p == null ? null : p >= partVerde, p == null ? 'participación sin datos' : 'participación $p %'),
    reqCapital(m, ctx, ReglasVeterano.capital),
  ]);
  final ultimas =
      (d.historial[m.tag] ?? const <RegistroJugador>[]).where((w) => w.terminada).take(ReglasVeterano.guerrasBajar).toList();
  e.motivos = [
    if (ultimas.length == ReglasVeterano.guerrasBajar && ultimas.every((w) => w.usados < w.disponibles))
      'perdió ataques en sus ${ReglasVeterano.guerrasBajar} últimas guerras',
    if (!actividadSinDatos(m) && m.dias! > ReglasVeterano.diasInactivo) '${diasTxt(m)} días sin actividad',
  ];
  e.reincide = (d.degradados[m.tag] ?? 0) > 0;
  return e;
}

/// Colíder: mide WhatsApp, 100% de ataques, donaciones, capital y antigüedad.
Evaluacion evaluarColider(DatosClan d, ResumenMiembro x, ContextoRangos ctx) {
  final m = x.m;
  final cont = diasContinuos(d, m, ctx);
  // Las donaciones se reinician cada temporada: vale la actual o la anterior
  final anterior = m.donadasAnterior ?? 0;
  final donadas = m.donadas > anterior ? m.donadas : anterior;
  final e = Evaluacion(x, [
    Requisito(ctx.hayWhatsapp ? m.whatsapp : null,
        ctx.hayWhatsapp ? (m.whatsapp ? 'en el grupo de WhatsApp' : 'no está en el grupo de WhatsApp') : 'WhatsApp por confirmar'),
    reqAtaques(d, m),
    Requisito(donadas >= ReglasColider.donaciones, '${miles(donadas)} donadas'),
    reqCapital(m, ctx, ReglasColider.capital),
    Requisito(cont.antiguo || (cont.dias != null && cont.dias! >= ReglasColider.diasClan), cont.texto),
  ]);
  e.prueba = m.pruebaDesde == null ? null : DateTime.now().difference(m.pruebaDesde!).inDays;
  e.historia = ctx.semanas.map((s) => semanaJugador(d, m, s, ctx.registro)).toList();
  e.racha = rachaSinCumplir(e.historia);
  return e;
}
