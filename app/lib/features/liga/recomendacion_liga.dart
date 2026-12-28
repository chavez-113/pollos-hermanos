import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/logica.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';

/// Rondas de liga terminadas de una temporada en que el jugador estuvo en la alineación.
class RegistroLiga {
  RegistroLiga(DatosClan d, String tag, String temporada) {
    final rondasL =
        (d.historial[tag] ?? const <RegistroJugador>[]).where((x) => x.tipo == 'Liga' && x.temporada == temporada && x.terminada);
    rondas = rondasL.length;
    usados = rondasL.fold(0, (s, x) => s + (x.usados < x.disponibles ? x.usados : x.disponibles));
    estrellas = rondasL.fold(0, (s, x) => s + x.estrellas);
  }
  late final int rondas, usados, estrellas;
  int get perdidos => rondas - usados;
}

/// Un criterio de evaluación con su color, ícono y texto.
class Criterio {
  const Criterio(this.nivel, this.icono, this.texto);
  final Nivel nivel;
  final IconData icono;
  final String texto;
}

class CriterioTexto extends StatelessWidget {
  const CriterioTexto(this.c, {super.key});
  final Criterio c;

  @override
  Widget build(BuildContext context) {
    final color = colorNivel(context, c.nivel);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(c.icono, size: 14, color: color),
      const SizedBox(width: 4),
      Flexible(child: Text(c.texto, style: context.txt.bodyMedium!.copyWith(color: color))),
    ]);
  }
}

/// Actividad de un miembro como criterio: verde < 3 días · amarillo 3 a 6 (o sin datos) · rojo 7+.
Criterio criterioActividad(Miembro m, {bool minuscula = false}) {
  String t(String s) => minuscula ? s : '${s[0].toUpperCase()}${s.substring(1)}';
  if (actividadSinDatos(m)) return Criterio(Nivel.amarillo, PhosphorIconsRegular.circle, t('actividad sin datos'));
  if (m.dias! >= 7) return Criterio(Nivel.rojo, PhosphorIconsFill.circle, '${diasTxt(m)} días sin actividad');
  if (m.dias! >= 3) return Criterio(Nivel.amarillo, PhosphorIconsFill.circle, '${diasTxt(m)} días sin actividad');
  return Criterio(Nivel.verde, PhosphorIconsFill.circle, t('activo'));
}

/// Preferencia de guerra elegida en el juego (informativa, no cambia la recomendación).
Criterio criterioPreferencia(Miembro m) => m.preferencia == 'Dentro'
    ? const Criterio(Nivel.verde, PhosphorIconsRegular.sword, 'Pref. dentro')
    : m.preferencia == 'Fuera'
        ? const Criterio(Nivel.rojo, PhosphorIconsRegular.prohibit, 'Pref. fuera')
        : const Criterio(Nivel.gris, PhosphorIconsRegular.question, 'Pref. sin datos');

/// 2 verdes → dentro · algún rojo sin verdes → fuera · el resto → evaluar.
Nivel veredictoDe(List<Nivel> clases) {
  final verdes = clases.where((x) => x == Nivel.verde).length, rojos = clases.where((x) => x == Nivel.rojo).length;
  if (verdes == 2) return Nivel.verde;
  if (rojos > 0 && verdes == 0) return Nivel.rojo;
  return Nivel.amarillo;
}

const textoVeredicto = {Nivel.verde: 'dentro', Nivel.rojo: 'fuera', Nivel.amarillo: 'evaluar'};

class _Candidato {
  _Candidato(this.m, this.r);
  final Miembro m;
  final RegistroLiga r;
  String get tag => m.tag;
  int get th => m.th;
}

class _Riesgo {
  _Riesgo(this.j, this.r, this.motivos, this.grave);
  final JugadorGuerra j;
  final RegistroLiga r;
  final List<String> motivos;
  final bool grave;
  _Candidato? reemplazo, peor;
}

/// Liga en preparación: revisa a los de la alineación y propone reemplazos entre los inscritos fuera de la ronda.
///  - Sacar: atacó en menos de la mitad de sus rondas, lleva 7+ días inactivo o se fue del clan.
///  - Evaluar: falló alguna ronda pero atacó en la mitad o más, o lleva 3 a 6 días inactivo.
/// El reemplazo siempre tiene mejor registro que el que sale. "Meter" si es ideal (sin fallos, activo, TH parecido);
/// si no, "Alternativa" mostrando sus avisos.
class CambiosRecomendadosLiga extends StatelessWidget {
  const CambiosRecomendadosLiga({super.key, required this.guerra});
  final Guerra guerra;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final w = guerra;
    final enRonda = w.jugadores.map((j) => j.tag).toSet();
    String rondasTxt(int n) => 'ronda${n > 1 ? 's' : ''}';

    final riesgos = <_Riesgo>[];
    for (final j in w.jugadores) {
      final r = RegistroLiga(d, j.tag, w.temporada), m = d.miembro(j.tag), motivos = <String>[];
      var grave = false;
      if (m == null) {
        motivos.add('Ya no está en el clan');
        grave = true;
      }
      if (r.perdidos > 0) {
        if (r.usados / r.rondas < 0.5) {
          motivos.add('No atacó en ${r.perdidos} de ${r.rondas} ${rondasTxt(r.rondas)}');
          grave = true;
        } else {
          motivos.add('Atacó en ${r.usados} de ${r.rondas} ${rondasTxt(r.rondas)}');
        }
      }
      if (m != null && (m.dias ?? 0) >= 3) {
        motivos.add('${diasTxt(m)} días sin actividad');
        if (m.dias! >= 7) grave = true;
      }
      if (motivos.isNotEmpty) riesgos.add(_Riesgo(j, r, motivos, grave));
    }
    riesgos.sort((a, b) {
      final g = (b.grave ? 1 : 0) - (a.grave ? 1 : 0);
      if (g != 0) return g;
      final p = b.r.perdidos - a.r.perdidos;
      return p != 0 ? p : b.j.th - a.j.th;
    });

    // Posibles reemplazos: inscritos en la liga (o que jugaron alguna ronda) que no están en esta ronda
    final tieneRoster = d.rosterLiga != null && d.rosterLiga!.temporada == w.temporada;
    final posibles = <String>{if (tieneRoster) ...d.rosterLiga!.miembros.map((m) => m.tag)};
    d.historial.forEach((tag, lista) {
      if (lista.any((h) => h.tipo == 'Liga' && h.temporada == w.temporada)) posibles.add(tag);
    });
    // Banca: inscritos que siguen en el clan y no están en esta ronda
    final banca = [
      for (final tag in posibles)
        if (!enRonda.contains(tag) && d.miembro(tag) != null) _Candidato(d.miembro(tag)!, RegistroLiga(d, tag, w.temporada)),
    ];

    Criterio criterioAtaques(_Candidato c) {
      final r = c.r;
      if (r.rondas == 0) return const Criterio(Nivel.amarillo, PhosphorIconsRegular.circle, 'Sin rondas jugadas esta liga');
      if (r.perdidos == 0) return const Criterio(Nivel.verde, PhosphorIconsRegular.checkCircle, 'Atacó en todas sus rondas');
      final texto = 'No atacó en ${r.perdidos} de ${r.rondas} ${rondasTxt(r.rondas)}';
      return r.usados / r.rondas >= 0.5
          ? Criterio(Nivel.amarillo, PhosphorIconsRegular.warning, texto)
          : Criterio(Nivel.rojo, PhosphorIconsRegular.warningOctagon, texto);
    }

    Nivel veredicto(_Candidato c) => veredictoDe([criterioAtaques(c).nivel, criterioActividad(c.m).nivel]);
    bool perfecto(_Candidato c) => veredicto(c) == Nivel.verde;

    // Puntaje para comparar registros: % de ataques en la liga (0.75 si no ha jugado), menos castigo por inactividad
    double puntaje(RegistroLiga r, Miembro? m) {
      final dias = m?.dias ?? 0;
      return (r.rondas > 0 ? r.usados / r.rondas : 0.75) - (m == null ? 1 : dias >= 7 ? 0.5 : dias >= 3 ? 0.25 : 0);
    }

    bool cercano(_Candidato c, _Riesgo x) => (c.th - x.j.th).abs() <= 2;
    int Function(_Candidato, _Candidato) ordenPara(_Riesgo x) => (a, b) {
          final c = (cercano(b, x) ? 1 : 0) - (cercano(a, x) ? 1 : 0);
          if (c != 0) return c;
          final p = puntaje(b.r, b.m).compareTo(puntaje(a.r, a.m));
          if (p != 0) return p;
          final t = (a.th - x.j.th).abs() - (b.th - x.j.th).abs();
          if (t != 0) return t;
          final e = b.r.estrellas - a.r.estrellas;
          return e != 0 ? e : b.th - a.th;
        };

    // Para cada jugador a cambiar, el mejor de la banca con MEJOR registro que él
    final elegidos = <String>{};
    for (final x in riesgos) {
      final minimo = puntaje(x.r, d.miembro(x.j.tag));
      final lista = banca.where((c) => !elegidos.contains(c.tag) && puntaje(c.r, c.m) > minimo).toList()..sort(ordenPara(x));
      x.reemplazo = lista.firstOrNull;
      if (x.reemplazo != null) elegidos.add(x.reemplazo!.tag);
    }
    // Los que no tienen a nadie mejor reciben igual la mejor opción que quede libre, aunque tenga peor registro
    for (final x in riesgos) {
      if (x.reemplazo != null) continue;
      final lista = banca.where((c) => !elegidos.contains(c.tag)).toList()..sort(ordenPara(x));
      x.peor = lista.firstOrNull;
      if (x.peor != null) elegidos.add(x.peor!.tag);
    }

    Widget detalleCandidato(_Candidato c, {String? etiqueta, Nivel? nivelEtiqueta, String? detalleEtiqueta}) {
      final v = veredicto(c);
      final registro =
          c.r.rondas > 0 ? '${c.r.usados}/${c.r.rondas} ataques · ${c.r.estrellas}★ esta liga' : 'Sin rondas jugadas esta liga';
      return FilaJugador(
        tag: c.tag,
        nombre: c.m.nombre,
        th: c.th,
        detalle: registro,
        extra: [
          Wrap(spacing: 10, runSpacing: 2, children: [
            CriterioTexto(criterioAtaques(c)),
            CriterioTexto(criterioActividad(c.m)),
            CriterioTexto(criterioPreferencia(c.m)),
          ]),
          CriterioTexto(Criterio(v, PhosphorIconsFill.circle, 'Recomendación: ${textoVeredicto[v]}')),
        ],
        derecha: etiqueta == null
            ? Icon(PhosphorIconsRegular.caretRight, size: 18, color: context.pal.textoSuave)
            : _EtiquetaAccion(etiqueta, nivelEtiqueta!, detalle: detalleEtiqueta),
      );
    }

    Widget listaBanca() {
      final motivoParcial = d.rosterLiga == null
          ? 'Puede faltar alguien: por ahora solo aparecen los que ya jugaron alguna ronda.'
          : 'Puede faltar alguien: la lista de inscritos de esta liga todavía se está cargando.';
      if (banca.isEmpty) return Nota(tieneRoster ? 'No hay más inscritos en el clan fuera de esta ronda.' : motivoParcial);
      final orden = [...banca]..sort((a, b) {
          final p = puntaje(b.r, b.m).compareTo(puntaje(a.r, a.m));
          return p != 0 ? p : b.th - a.th;
        });
      return Desplegable(titulo: 'Inscritos fuera de esta ronda (${banca.length})', children: [
        ListaFilas([for (final c in orden) detalleCandidato(c)]),
        if (!tieneRoster) Nota(motivoParcial),
      ]);
    }

    final sinCambio = context.txt.bodyMedium!.copyWith(fontStyle: FontStyle.italic);
    return Tarjeta(titulo: 'Cambios recomendados', children: [
      const Nota('Se puede cambiar la alineación de esta ronda hasta que empiece la batalla. Toca un nombre para ver su perfil.'),
      Text.rich(
        TextSpan(style: context.txt.bodyMedium, children: [
          TextSpan(text: 'Sacar', style: TextStyle(color: context.pal.derrota, fontWeight: FontWeight.w600)),
          const TextSpan(text: ': atacó en menos de la mitad de sus rondas, lleva 7+ días inactivo o se fue.\n'),
          TextSpan(text: 'Evaluar', style: TextStyle(color: context.pal.aviso, fontWeight: FontWeight.w600)),
          const TextSpan(text: ': falló alguna ronda pero atacó en la mitad o más, o lleva 3 a 6 días inactivo.'),
        ]),
      ),
      const SizedBox(height: 8),
      if (riesgos.isEmpty)
        Vacio('La alineación se ve bien: todos atacaron en sus rondas anteriores y están activos.',
            icono: PhosphorIconsRegular.checkCircle, color: context.pal.victoria),
      for (final x in riesgos)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.pal.borde),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FilaJugador(
              tag: x.j.tag,
              nombre: x.j.nombre,
              th: x.j.th,
              detalle: x.motivos.join(' · '),
              detalleColor: x.grave ? context.pal.derrota : context.pal.aviso,
              derecha: _EtiquetaAccion(x.grave ? 'Sacar' : 'Evaluar', x.grave ? Nivel.rojo : Nivel.amarillo),
            ),
            const Divider(),
            if (x.reemplazo == null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Sin inscritos libres con mejor registro que este jugador.', style: sinCambio),
              ),
              if (x.peor != null) ...[
                Text('Opción con peor registro:', style: sinCambio),
                detalleCandidato(x.peor!, etiqueta: 'Último recurso', nivelEtiqueta: Nivel.rojo, detalleEtiqueta: 'peor registro'),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    banca.isNotEmpty
                        ? 'Tampoco con peor registro: los inscritos libres ya se propusieron en los cambios de arriba.'
                        : 'Tampoco con peor registro: no hay inscritos libres fuera de esta ronda.',
                    style: sinCambio,
                  ),
                ),
            ] else if (perfecto(x.reemplazo!) && cercano(x.reemplazo!, x))
              detalleCandidato(x.reemplazo!, etiqueta: 'Meter', nivelEtiqueta: Nivel.verde)
            else
              detalleCandidato(
                x.reemplazo!,
                etiqueta: 'Alternativa',
                nivelEtiqueta: Nivel.amarillo,
                detalleEtiqueta: [
                  if (!cercano(x.reemplazo!, x)) 'TH distinto',
                  if (!perfecto(x.reemplazo!)) 'revisar criterios',
                ].join(' · '),
              ),
          ]),
        ),
      const SizedBox(height: 8),
      listaBanca(),
    ]);
  }
}

/// "Sacar", "Meter", "Alternativa"... con su color y un detalle opcional debajo.
class _EtiquetaAccion extends StatelessWidget {
  const _EtiquetaAccion(this.texto, this.nivel, {this.detalle});
  final String texto;
  final Nivel nivel;
  final String? detalle;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: fondoNivel(context, nivel), borderRadius: BorderRadius.circular(999)),
          child: Text(texto, style: context.txt.labelSmall!.copyWith(color: colorNivel(context, nivel))),
        ),
        if (detalle != null && detalle!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(detalle!, style: context.txt.labelSmall),
        ],
      ]);
}
