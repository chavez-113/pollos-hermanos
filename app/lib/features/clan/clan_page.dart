import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/logica.dart';
import '../../core/maximos.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';

/// Pestaña Clan: Resumen (ficha, novedades, MVP, mes vs mes, récords, rendimiento),
/// Altas y bajas, y Estadísticas (ranked, defensa, héroes).
class ClanPage extends StatefulWidget {
  const ClanPage({super.key});

  @override
  State<ClanPage> createState() => _ClanPageState();
}

class _ClanPageState extends State<ClanPage> {
  var _vista = 'resumen';
  String? _mesMvp, _mesMov;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    return PantallaTab(
      titulo: 'Clan',
      subtitulo: 'Lo que pasa en ${d.clan.nombre}',
      segmentos: Segmentos(
        opciones: const {'resumen': 'Resumen', 'movimientos': 'Altas y bajas', 'estadisticas': 'Estadísticas'},
        valor: _vista,
        onChanged: (v) => setState(() => _vista = v),
      ),
      hijos: switch (_vista) {
        'movimientos' => [_movimientos(context, d)],
        'estadisticas' => [_ranked(context, d), _defensa(context, d), _heroes(context, d)],
        _ => [
            _ficha(context, d),
            _novedades(context, d),
            _mvp(context, d),
            _mesVsMes(context, d),
            ?_records(context, d),
            _rendimiento(context, d),
          ],
      },
    );
  }

  // ─── Ficha ───
  Widget _ficha(BuildContext context, DatosClan d) {
    final c = d.clan;
    return Tarjeta(children: [
      Row(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: context.pal.oroSuave, borderRadius: BorderRadius.circular(16)),
          child: c.insignia != null
              ? Padding(padding: const EdgeInsets.all(6), child: Image.network(c.insignia!,
                  errorBuilder: (_, _, _) => Icon(PhosphorIconsDuotone.shieldStar, size: 32, color: context.pal.oro)))
              : Icon(PhosphorIconsDuotone.shieldStar, size: 32, color: context.pal.oro),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.nombre, style: context.txt.titleLarge),
            Text([d.clanTag, if (c.nivel != null) 'Nivel ${c.nivel}'].join(' · '), style: context.txt.bodyMedium),
            if (c.ligaGuerra != null && c.ligaGuerra!.isNotEmpty) ...[
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Etiqueta(c.ligaGuerra!, tipo: TipoEtiqueta.empate, icono: PhosphorIconsRegular.diamond),
              ),
            ],
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      FilaMetricas([
        Metrica(valor: '${c.miembros ?? d.miembros.length}/50', etiqueta: 'miembros'),
        if (c.victorias != null) Metrica(valor: miles(c.victorias!), etiqueta: 'guerras ganadas'),
        if (c.racha != null) Metrica(valor: '${c.racha}', etiqueta: 'racha', color: context.pal.oro),
      ]),
      if (d.actualizado != null) ...[
        const SizedBox(height: 8),
        Text('Actualizado ${hace(d.actualizado!)}', style: context.txt.labelSmall),
      ],
    ]);
  }

  // ─── Novedades del clan: lo de los últimos 3 días ───
  static const _diasNovedades = 3;

  Widget _novedades(BuildContext context, DatosClan d) {
    final lista = d.novedades
        .where((n) => n.fecha != null && DateTime.now().difference(n.fecha!).inHours < _diasNovedades * 24)
        .toList();
    return Tarjeta(
      titulo: 'Novedades',
      accion: Text('Últimos $_diasNovedades días', style: context.txt.labelMedium!.copyWith(color: context.pal.oro)),
      children: [
        const Nota('Subidas de TH, mejoras de héroes, entradas, salidas, cambios de rol y resultados de guerra.'),
        if (lista.isEmpty)
          const Vacio('Nada nuevo en los últimos $_diasNovedades días.')
        else
          ListaFilas([for (final n in lista) _filaNovedad(context, n)]),
      ],
    );
  }

  Widget _filaNovedad(BuildContext context, Novedad n) {
    final p = context.pal;
    final det = n.detalle;
    final quien = TextSpan(text: n.nombre, style: const TextStyle(fontWeight: FontWeight.w600));
    late final IconData icono;
    late final Color color;
    late final List<InlineSpan> texto;
    switch (n.tipo) {
      case 'th':
        (icono, color, texto) = (PhosphorIconsRegular.trendUp, p.victoria, [quien, TextSpan(text: ' subió a TH${det['th']}')]);
      case 'heroe':
        final heroe = '${det['heroe']}', nivel = (det['nivel'] as num?)?.toInt() ?? 0, th = (det['th'] as num?)?.toInt() ?? 0;
        final max = maximoEnTH(heroe, th), nombre = maximos[heroe]?.n ?? heroe;
        (icono, color, texto) = max > 0 && nivel >= max
            ? (PhosphorIconsRegular.crown, p.oro, [
                quien,
                TextSpan(text: ' llevó $nombre al nivel $nivel: '),
                TextSpan(text: '¡el máximo de TH$th!', style: TextStyle(color: p.victoria)),
              ])
            : (PhosphorIconsRegular.arrowFatUp, p.oro, [quien, TextSpan(text: ' subió $nombre a nivel $nivel')]);
      case 'entro':
        (icono, color, texto) = (PhosphorIconsRegular.signIn, p.info,
            [const TextSpan(text: 'Entró '), quien, if (det['th'] != null) TextSpan(text: ' (TH${det['th']})')]);
      case 'volvio':
        (icono, color, texto) = (PhosphorIconsRegular.arrowCounterClockwise, p.victoria, [const TextSpan(text: 'Volvió '), quien]);
      case 'salio':
        (icono, color, texto) = (PhosphorIconsRegular.signOut, p.derrota, [const TextSpan(text: 'Se fue '), quien]);
      case 'rol':
        (icono, color, texto) =
            (PhosphorIconsRegular.star, p.oro, [quien, TextSpan(text: ' pasó de ${det['antes']} a ${det['ahora']}')]);
      case 'guerra':
        final res = '${det['resultado']}';
        final (ic, col, txt) = switch (res) {
          'victoria' => (PhosphorIconsRegular.trophy, p.victoria, 'Victoria'),
          'derrota' => (PhosphorIconsRegular.skull, p.derrota, 'Derrota'),
          'empate' => (PhosphorIconsRegular.handshake, p.info, 'Empate'),
          _ => (PhosphorIconsRegular.sword, p.textoSuave, 'Terminó'),
        };
        final sinAtacar = (det['sinAtacar'] as num?)?.toInt() ?? 0;
        (icono, color, texto) = (ic, col, [
          TextSpan(text: txt, style: const TextStyle(fontWeight: FontWeight.w600)),
          TextSpan(text: ' en ${det['titulo']} vs ${det['rival']}: ${det['estrellas']}★ a ${det['estrellasRival']}★'),
          if (sinAtacar > 0) TextSpan(text: ' · $sinAtacar sin atacar', style: TextStyle(color: p.derrota)),
        ]);
      default:
        (icono, color, texto) = (PhosphorIconsRegular.dotOutline, p.textoSuave, [TextSpan(text: n.tipo)]);
    }
    return InkWell(
      onTap: n.tag.isEmpty ? null : () => abrirPerfil(context, n.tag),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icono, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(children: texto), style: context.txt.bodyLarge),
              if (n.fecha != null) Text(hace(n.fecha!), style: context.txt.labelSmall),
            ]),
          ),
        ]),
      ),
    );
  }

  // ─── MVP del mes: los que más destacaron en guerras, liga y capital ───
  Widget _mvp(BuildContext context, DatosClan d) {
    final ahora = DateTime.now();
    final actual = claveMes(ahora);
    final meses = {
      actual,
      ...d.resumenGuerras.where((w) => w.inicio != null).map((w) => claveMes(w.inicio!)),
      ...d.capital.where((c) => c.inicio != null).map((c) => claveMes(c.inicio!)),
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    final mes = meses.contains(_mesMvp) ? _mesMvp! : meses.first;
    bool delMesFecha(DateTime? t) => t != null && claveMes(t) == mes;

    final ranking = d.miembros.map((m) {
      final h = (d.historial[m.tag] ?? const <RegistroJugador>[])
          .where((x) => x.terminada && delMesFecha(x.inicio))
          .toList();
      final s = Estadisticas(h);
      final destruccion =
          h.fold(0.0, (t, x) => t + (x.destruccion ?? 0) * (x.usados < x.disponibles ? x.usados : x.disponibles));
      final capital = d.capital
          .where((c) => delMesFecha(c.inicio))
          .expand((c) => c.participantes.where((p) => p.tag == m.tag))
          .toList();
      return _Mvp(m, s, destruccion, capital.fold(0, (t, p) => t + p.oro), capital.fold(0, (t, p) => t + p.ataques));
    }).toList();

    String prom(Estadisticas s) => s.promedio == null ? '—' : decimal(s.promedio!);
    int cmp(num a, num b) => b.compareTo(a);
    final categorias = <(String, IconData, List<_Mvp>, String Function(_Mvp), String Function(_Mvp))>[
      (
        'MVP de guerra · más estrellas',
        PhosphorIconsRegular.trophy,
        ranking.where((x) => x.s.estrellas > 0).toList()
          ..sort((a, b) => cmp(a.s.estrellas, b.s.estrellas) != 0
              ? cmp(a.s.estrellas, b.s.estrellas)
              : cmp(a.destruccion, b.destruccion)),
        (x) => '${x.s.estrellas}★',
        (x) => '${x.s.usados}/${x.s.usados + x.s.perdidos} ataques · ${prom(x.s)}★ por ataque',
      ),
      (
        'Mejor promedio · mínimo 3 ataques',
        PhosphorIconsRegular.star,
        ranking.where((x) => x.s.usados >= 3).toList()
          ..sort((a, b) => cmp(a.s.promedio!, b.s.promedio!) != 0
              ? cmp(a.s.promedio!, b.s.promedio!)
              : cmp(a.s.usados, b.s.usados)),
        (x) => '${prom(x.s)}★',
        (x) => '${x.s.estrellas}★ en ${x.s.usados} ataques',
      ),
      (
        'Nunca falla · usó todos sus ataques',
        PhosphorIconsRegular.target,
        ranking.where((x) => x.s.usados > 0 && x.s.perdidos == 0).toList()
          ..sort((a, b) =>
              cmp(a.s.usados, b.s.usados) != 0 ? cmp(a.s.usados, b.s.usados) : cmp(a.s.estrellas, b.s.estrellas)),
        (x) => '${x.s.usados} ataques',
        (x) => '${x.s.guerras} ${plural(x.s.guerras, 'guerra')} · ${x.s.estrellas}★',
      ),
      (
        'Rey de la capital · más oro saqueado',
        PhosphorIconsRegular.castleTurret,
        ranking.where((x) => x.oro > 0).toList()..sort((a, b) => cmp(a.oro, b.oro)),
        (x) => miles(x.oro),
        (x) => '${x.ataquesCapital} ataques · ${miles((x.oro / (x.ataquesCapital < 1 ? 1 : x.ataquesCapital)).round())} por ataque',
      ),
      if (mes == actual)
        (
          'Mejor donador · esta temporada',
          PhosphorIconsRegular.gift,
          ranking.where((x) => x.m.donadas > 0).toList()..sort((a, b) => cmp(a.m.donadas, b.m.donadas)),
          (x) => miles(x.m.donadas),
          (x) => 'recibió ${miles(x.m.recibidas)}',
        ),
    ];

    // Números del clan en el mes
    final delMes = d.resumenGuerras.where((w) => delMesFecha(w.inicio)).toList();
    final disp = delMes.fold(0, (t, w) => t + w.disponibles);
    final usados = delMes.fold(0, (t, w) => t + w.usados);
    final part = disp > 0 ? (usados / disp * 100).round() : null;
    final oroMes = d.capital.where((c) => delMesFecha(c.inicio)).fold(0, (t, c) => t + (c.oro ?? 0));

    return Tarjeta(color: context.pal.oroSuave, children: [
      Row(children: [
        Icon(PhosphorIconsDuotone.medal, color: context.pal.sobreOroSuave),
        const SizedBox(width: 8),
        Expanded(child: Text('MVP del mes', style: context.txt.titleMedium!.copyWith(color: context.pal.sobreOroSuave))),
        DropdownButton<String>(
          value: mes,
          underline: const SizedBox.shrink(),
          style: context.txt.labelMedium!.copyWith(color: context.pal.sobreOroSuave),
          dropdownColor: context.pal.superficieAlta,
          items: [for (final k in meses) DropdownMenuItem(value: k, child: Text(nombreMes(k)))],
          onChanged: (v) => setState(() => _mesMvp = v),
        ),
      ]),
      const SizedBox(height: 8),
      FilaMetricas([
        Metrica(valor: '${delMes.length}', etiqueta: 'guerras'),
        Metrica(
          valor: part != null ? '$part %' : '—',
          etiqueta: 'participación',
          color: part != null ? colorNivel(context, colorParticipacion(part)) : null,
        ),
        Metrica(valor: '${delMes.fold(0, (t, w) => t + w.estrellas)}★', etiqueta: 'estrellas', color: context.pal.oro),
        Metrica(valor: oroMes >= 1000 ? '${(oroMes / 1000).round()}k' : '$oroMes', etiqueta: 'oro de capital'),
      ]),
      for (final (titulo, icono, lista, valor, det) in categorias) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          decoration: BoxDecoration(color: context.pal.superficie, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(icono, size: 16, color: context.pal.oro),
              const SizedBox(width: 6),
              Expanded(child: Text(titulo, style: context.txt.labelMedium)),
            ]),
            if (lista.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('Sin datos este mes.', style: context.txt.bodyMedium),
              )
            else ...[
              FilaJugador(
                tag: lista.first.m.tag,
                nombre: lista.first.m.nombre,
                pos: '1',
                detalle: det(lista.first),
                derecha: ValorDerecha(valor(lista.first), color: context.pal.oro),
              ),
              if (lista.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    [for (var i = 1; i < lista.length && i < 3; i++) '${i + 1}. ${lista[i].m.nombre} · ${valor(lista[i])}']
                        .join('   '),
                    style: context.txt.bodyMedium,
                  ),
                ),
            ],
          ]),
        ),
      ],
    ]);
  }

  // ─── Este mes vs el anterior ───
  Widget _mesVsMes(BuildContext context, DatosClan d) {
    final ahora = DateTime.now();
    final mesActual = claveMes(ahora), mesAnterior = claveMes(DateTime(ahora.year, ahora.month - 1, 15));
    final resultados = _conResultado(d);

    ({int guerras, int? participacion, double? promedio, int victorias, int derrotas, int oro}) datosMes(String k) {
      final g = d.resumenGuerras.where((w) => w.inicio != null && claveMes(w.inicio!) == k).toList();
      final usados = g.fold(0, (t, w) => t + w.usados), disp = g.fold(0, (t, w) => t + w.disponibles);
      final res = resultados.where((w) => w.inicio != null && claveMes(w.inicio!) == k).toList();
      return (
        guerras: g.length,
        participacion: disp > 0 ? (usados / disp * 100).round() : null,
        promedio: usados > 0 ? (g.fold(0, (t, w) => t + w.estrellas) / usados * 10).round() / 10 : null,
        victorias: res.where((w) => w.marcador!.resultado == 'victoria').length,
        derrotas: res.where((w) => w.marcador!.resultado == 'derrota').length,
        oro: d.capital
            .where((c) => c.inicio != null && claveMes(c.inicio!) == k)
            .fold(0, (t, c) => t + (c.oro ?? 0)),
      );
    }

    final a = datosMes(mesActual), b = datosMes(mesAnterior);
    String ver(num? v, String suf) => v == null ? '—' : '${v is double ? decimal(v) : v}$suf';
    final filas = <(String, num?, num?, String, bool, bool)>[
      ('Guerras jugadas', a.guerras, b.guerras, '', false, true),
      ('Participación', a.participacion, b.participacion, ' %', false, false),
      ('Estrellas por ataque', a.promedio, b.promedio, '★', false, false),
      ('Victorias', a.victorias, b.victorias, '', false, false),
      ('Derrotas', a.derrotas, b.derrotas, '', true, false),
      ('Oro de capital', a.oro, b.oro, '', false, false),
    ];
    String corto(String k) => nombreMes(k).split(' ').first;

    Widget delta(num? x, num? y, bool menosEsMejor) {
      if (x == null || y == null || x == y) return Text('=', style: context.txt.bodyMedium);
      final mejor = menosEsMejor ? x < y : x > y;
      return Icon(x > y ? PhosphorIconsRegular.trendUp : PhosphorIconsRegular.trendDown,
          size: 16, color: mejor ? context.pal.victoria : context.pal.derrota);
    }

    return Tarjeta(
      titulo: '${_capital(corto(mesActual))} contra ${corto(mesAnterior)}',
      children: [
        Row(children: [
          const Expanded(child: SizedBox()),
          SizedBox(width: 72, child: Text(corto(mesActual).substring(0, 3).toUpperCase(), textAlign: TextAlign.end, style: Estilos.over(context.pal.textoSuave))),
          SizedBox(width: 72, child: Text(corto(mesAnterior).substring(0, 3).toUpperCase(), textAlign: TextAlign.end, style: Estilos.over(context.pal.textoSuave))),
          const SizedBox(width: 28),
        ]),
        const SizedBox(height: 4),
        ListaFilas([
          for (final (nombre, x, y, suf, menos, neutro) in filas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Expanded(child: Text(nombre, style: context.txt.bodyLarge)),
                SizedBox(
                  width: 72,
                  child: Text(nombre.startsWith('Oro') ? miles(x ?? 0) : ver(x, suf),
                      textAlign: TextAlign.end, style: Estilos.num(context.pal.texto)),
                ),
                SizedBox(
                  width: 72,
                  child: Text(nombre.startsWith('Oro') ? miles(y ?? 0) : ver(y, suf),
                      textAlign: TextAlign.end, style: Estilos.num(context.pal.textoSuave)),
                ),
                SizedBox(width: 28, child: Align(alignment: Alignment.centerRight, child: neutro ? null : delta(x, y, menos))),
              ]),
            ),
        ]),
        const Nota('El mes actual todavía va en curso.'),
      ],
    );
  }

  // ─── Récords del clan (dentro de lo registrado) ───
  Widget? _records(BuildContext context, DatosClan d) {
    final guerras = d.resumenGuerras;
    final records = <(IconData, String, String, String, String?)>[];
    String tipo(ResumenGuerra w) => w.tipo == 'Liga' ? 'liga' : 'guerra';
    String cuando(DateTime? t) => t != null ? fecha(t) : '—';

    if (guerras.isNotEmpty) {
      final mas = guerras.reduce((a, b) => b.estrellas > a.estrellas ? b : a);
      records.add((PhosphorIconsRegular.star, 'Más estrellas en una guerra', '${mas.estrellas}★',
          'vs ${mas.rival} · ${cuando(mas.inicio)} · ${tipo(mas)}', null));
      double pctW(ResumenGuerra w) => w.disponibles > 0 ? w.usados / w.disponibles : 0;
      final orden = [...guerras]..sort((a, b) {
          final c = pctW(b).compareTo(pctW(a));
          return c != 0 ? c : (b.inicio ?? DateTime(0)).compareTo(a.inicio ?? DateTime(0));
        });
      final mejor = orden.first;
      records.add((PhosphorIconsRegular.target, 'Mejor participación', '${(pctW(mejor) * 100).round()} %',
          'vs ${mejor.rival} · ${cuando(mejor.inicio)} · ${tipo(mejor)}', null));
    }

    // Racha de victorias más larga (guerras normales y rondas de liga con marcador)
    final conResultado = _conResultado(d)..sort((a, b) => (a.inicio ?? DateTime(0)).compareTo(b.inicio ?? DateTime(0)));
    var racha = 0, mejorRacha = 0;
    Guerra? finRacha;
    for (final w in conResultado) {
      racha = w.marcador!.resultado == 'victoria' ? racha + 1 : 0;
      if (racha > mejorRacha) (mejorRacha, finRacha) = (racha, w);
    }
    if (mejorRacha > 0) {
      records.add((PhosphorIconsRegular.flame, 'Racha de victorias más larga', '$mejorRacha',
          'hasta vs ${finRacha!.rival} · ${cuando(finRacha.inicio)}', null));
    }

    // Mejor ataque: más estrellas, contra el TH más alto respecto al propio, luego más destrucción
    (JugadorGuerra, Guerra, Ataque)? mejorAtaque;
    for (final w in [...d.historialNormal, ...d.temporadasLiga.expand((t) => t.rondas)]) {
      for (final j in w.jugadores) {
        for (final a in j.detalle) {
          if (mejorAtaque == null) {
            mejorAtaque = (j, w, a);
            continue;
          }
          final (mj, _, ma) = mejorAtaque;
          final dif = (a.thRival ?? 0) - j.th, mdif = (ma.thRival ?? 0) - mj.th;
          final mejor = a.estrellas != ma.estrellas
              ? a.estrellas > ma.estrellas
              : dif != mdif
                  ? dif > mdif
                  : a.destruccion > ma.destruccion;
          if (mejor) mejorAtaque = (j, w, a);
        }
      }
    }
    if (mejorAtaque != null) {
      final (j, w, a) = mejorAtaque;
      records.add((PhosphorIconsRegular.lightning, 'Mejor ataque', estrellasTexto(a.estrellas),
          '${j.nombre} (TH${j.th}) a un TH${a.thRival ?? '?'} · ${pct(a.destruccion)} · vs ${w.rival}', j.tag));
    }

    // Capital: el mayor botín individual y el mejor fin de semana del clan
    (ParticipanteCapital, FinDeSemana)? botin;
    for (final c in d.capital) {
      for (final p in c.participantes) {
        if (botin == null || p.oro > botin.$1.oro) botin = (p, c);
      }
    }
    if (botin != null) {
      records.add((PhosphorIconsRegular.coins, 'Mayor botín de capital', miles(botin.$1.oro),
          '${botin.$1.nombre} · fin de semana del ${cuando(botin.$2.inicio)}', botin.$1.tag));
    }
    if (d.capital.isNotEmpty) {
      final f = d.capital.reduce((a, b) => (b.oro ?? 0) > (a.oro ?? 0) ? b : a);
      records.add((PhosphorIconsRegular.castleTurret, 'Mejor fin de semana de capital', miles(f.oro ?? 0),
          '${f.participantes.isNotEmpty ? '${f.participantes.length} participantes · ' : ''}fin de semana del ${cuando(f.inicio)}',
          null));
    }

    if (records.isEmpty) return null;
    return Tarjeta(titulo: 'Récords del clan', children: [
      const Nota('Lo mejor del clan desde que llevamos la cuenta.'),
      ListaFilas([
        for (final (icono, titulo, valor, detalle, tag) in records)
          InkWell(
            onTap: tag == null ? null : () => abrirPerfil(context, tag),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: context.pal.oroSuave, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icono, size: 20, color: context.pal.sobreOroSuave),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(titulo, style: context.txt.labelLarge),
                    Text(detalle, style: context.txt.bodyMedium),
                  ]),
                ),
                const SizedBox(width: 8),
                Text(valor, style: Estilos.num(context.pal.oro)),
              ]),
            ),
          ),
      ]),
    ]);
  }

  // ─── Rendimiento: participación y estrellas por ataque de las últimas guerras ───
  Widget _rendimiento(BuildContext context, DatosClan d) {
    final g = d.resumenGuerras;
    if (g.isEmpty) {
      return const Tarjeta(titulo: 'Rendimiento del clan', children: [Vacio('Todavía no hay datos.')]);
    }
    final cada = (g.length / 6).ceil(), ultimo = g.length - 1;
    final etiquetas = [
      for (var i = 0; i < g.length; i++)
        (i == ultimo || (i % cada == 0 && ultimo - i >= cada)) && g[i].inicio != null ? fecha(g[i].inicio!) : '',
    ];
    String tipo(ResumenGuerra w) => w.tipo == 'Liga' ? 'Liga' : 'Guerra';
    String cuando(ResumenGuerra w) => w.inicio != null ? fecha(w.inicio!) : '';
    final part = [for (final w in g) w.disponibles > 0 ? (w.usados / w.disponibles * 100).roundToDouble() : 0.0];
    final prom = [for (final w in g) w.usados > 0 ? (w.estrellas / w.usados * 10).round() / 10 : 0.0];
    return Tarjeta(titulo: 'Rendimiento del clan', children: [
      Nota('Últimas ${g.length} guerras terminadas (normales y rondas de liga), de la más antigua a la más reciente. '
          'Toca una barra para ver el detalle.'),
      const SizedBox(height: 8),
      Text('Participación', style: context.txt.labelLarge),
      const Nota('% de ataques usados en cada guerra.'),
      GraficoBarras(
        valores: part,
        etiquetas: etiquetas,
        maximo: 100,
        colores: [for (final p in part) colorNivel(context, colorParticipacion(p.round()))],
        formato: (v, i) => '${v.round()} % de ataques usados\n${g[i].usados}/${g[i].disponibles} ataques · '
            '${g[i].estrellas}★\nvs ${g[i].rival}\n${cuando(g[i])} · ${tipo(g[i])}',
      ),
      const SizedBox(height: 16),
      Text('Estrellas por ataque', style: context.txt.labelLarge),
      const Nota('Promedio de estrellas de los ataques usados en cada guerra.'),
      GraficoBarras(
        valores: prom,
        etiquetas: etiquetas,
        maximo: 3,
        formato: (v, i) =>
            '${decimal(v)}★ por ataque\n${g[i].estrellas}★ en ${g[i].usados} ataques\nvs ${g[i].rival}\n${cuando(g[i])} · ${tipo(g[i])}',
      ),
    ]);
  }

  // ─── Altas y bajas: quién entró y quién se fue, por mes ───
  Widget _movimientos(BuildContext context, DatosClan d) {
    final lista = d.movimientos.where((x) => x.fecha != null).toList();
    if (lista.isEmpty) {
      return const Tarjeta(titulo: 'Altas y bajas', children: [Vacio('Todavía no ha entrado ni salido nadie.')]);
    }
    final meses = lista.map((x) => claveMes(x.fecha!)).toSet().toList()..sort((a, b) => b.compareTo(a));
    final mes = meses.contains(_mesMov) ? _mesMov! : meses.first;
    final delMes = lista.where((x) => claveMes(x.fecha!) == mes).toList()..sort((a, b) => b.fecha!.compareTo(a.fecha!));
    final entraron = delMes.where((x) => x.tipo != 'Se fue').toList();
    final seFueron = delMes.where((x) => x.tipo == 'Se fue').toList();
    final balance = entraron.length - seFueron.length;
    final enClan = d.miembros.map((m) => m.tag).toSet();

    Widget filaMov(Movimiento x) {
      final sigue = enClan.contains(x.tag);
      final salida = x.tipo == 'Se fue';
      final partes = [
        fecha(x.fecha!),
        if (x.th != null) 'TH${x.th}',
        if (x.tipo == 'Volvió') 'volvió',
      ];
      final nota = !salida && !sigue
          ? ('ya no está', context.pal.derrota)
          : salida && sigue
              ? ('ya volvió', context.pal.victoria)
              : null;
      return FilaJugador(
        tag: sigue ? x.tag : '',
        nombre: x.nombre,
        detalle: partes.join(' · '),
        extra: [if (nota != null) Text(nota.$1, style: context.txt.labelSmall!.copyWith(color: nota.$2))],
        derecha: Icon(
          salida ? PhosphorIconsRegular.signOut : PhosphorIconsRegular.signIn,
          color: salida ? context.pal.derrota : context.pal.victoria,
        ),
      );
    }

    return Tarjeta(
      titulo: 'Altas y bajas',
      accion: DropdownButton<String>(
        value: mes,
        underline: const SizedBox.shrink(),
        style: context.txt.labelMedium!.copyWith(color: context.pal.oro),
        dropdownColor: context.pal.superficieAlta,
        items: [for (final k in meses) DropdownMenuItem(value: k, child: Text(nombreMes(k)))],
        onChanged: (v) => setState(() => _mesMov = v),
      ),
      children: [
        FilaMetricas([
          Metrica(valor: '${entraron.length}', etiqueta: 'entraron', color: context.pal.victoria),
          Metrica(valor: '${seFueron.length}', etiqueta: 'se fueron', color: context.pal.derrota),
          Metrica(
            valor: '${balance > 0 ? '+' : ''}$balance',
            etiqueta: 'balance',
            color: balance > 0 ? context.pal.victoria : balance < 0 ? context.pal.derrota : null,
          ),
        ]),
        Desplegable(titulo: 'Entraron (${entraron.length})', abierto: true, children: [
          entraron.isEmpty ? const Vacio('Nadie.') : ListaFilas([for (final x in entraron) filaMov(x)]),
        ]),
        Desplegable(titulo: 'Se fueron (${seFueron.length})', abierto: true, children: [
          seFueron.isEmpty ? const Vacio('Nadie.') : ListaFilas([for (final x in seFueron) filaMov(x)]),
        ]),
      ],
    );
  }

  // ─── Estadísticas ───

  /// Quién va más arriba en ranked: por liga y, dentro de la misma liga, por trofeos.
  Widget _ranked(BuildContext context, DatosClan d) {
    final clan = d.miembros.where((m) => m.ranked != null).toList()..sort(ordenRanked);
    return Tarjeta(
      titulo: 'Ranked del clan',
      accion: Text('${clan.length} ${plural(clan.length, 'jugador', 'jugadores')}', style: context.txt.labelSmall),
      children: [
        const Nota('Ordenado por liga y, dentro de la misma liga, por trofeos.'),
        if (clan.isEmpty)
          const Vacio('Todavía no hay datos de ranked.')
        else
          ListaFilas([
            for (var i = 0; i < clan.length; i++)
              FilaJugador(
                tag: clan[i].tag,
                nombre: clan[i].nombre,
                pos: '${i + 1}',
                th: clan[i].th,
                detalle: nombreLiga(clan[i].ranked!.nombre),
                extra: null,
                derecha: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (clan[i].ranked!.icono.startsWith('http'))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Image.network(clan[i].ranked!.icono, width: 22, height: 22,
                          errorBuilder: (_, _, _) => const SizedBox.shrink()),
                    ),
                  Text(miles(clan[i].trofeos), style: Estilos.num(context.pal.oro)),
                  const SizedBox(width: 2),
                  Icon(PhosphorIconsRegular.trophy, size: 14, color: context.pal.oro),
                ]),
              ),
          ]),
      ],
    );
  }

  /// Defensa del clan en guerras terminadas (normales y liga) registradas desde que existe el dato.
  Widget _defensa(BuildContext context, DatosClan d) {
    final defensas = <String, List<RegistroJugador>>{};
    for (final m in d.miembros) {
      final g = (d.historial[m.tag] ?? const <RegistroJugador>[])
          .where((x) => x.terminada && x.vecesAtacado != null)
          .toList();
      if (g.isNotEmpty) defensas[m.tag] = g;
    }
    final todas = defensas.values.expand((g) => g).toList();
    if (todas.isEmpty) {
      return const Tarjeta(titulo: 'Defensa en guerra', children: [Vacio('Aparece después de la próxima guerra.')]);
    }
    final atacadas = todas.where((x) => x.vecesAtacado! > 0).toList();
    final tres = atacadas.where((x) => x.estrellasRecibidas == 3).length;
    final promedio = atacadas.isEmpty ? 0.0 : atacadas.fold(0, (t, x) => t + (x.estrellasRecibidas ?? 0)) / atacadas.length;
    final destruccion =
        atacadas.isEmpty ? 0.0 : atacadas.fold(0.0, (t, x) => t + (x.destruccionRecibida ?? 0)) / atacadas.length;
    final pctTres = (tres / todas.length * 100).round();

    // Bases que caen seguido: 2+ guerras y 3★ en contra en el 60 % o más (mismo criterio que el perfil)
    final caen = <(Miembro, int, int)>[];
    for (final e in defensas.entries) {
      final m = d.miembro(e.key);
      final t = e.value.where((x) => x.estrellasRecibidas == 3 && (x.vecesAtacado ?? 0) > 0).length;
      final p = (t / e.value.length * 100).round();
      if (m != null && e.value.length >= 2 && p >= 60) caen.add((m, t, e.value.length));
    }
    caen.sort((a, b) => (b.$2 / b.$3).compareTo(a.$2 / a.$3));

    return Tarjeta(titulo: 'Defensa en guerra', children: [
      Nota('${todas.length} defensas registradas de ${defensas.length} jugadores.'),
      const SizedBox(height: 8),
      FilaMetricas([
        Metrica(valor: '${decimal(promedio)}★', etiqueta: 'le sacan en promedio'),
        Metrica(valor: pct(destruccion), etiqueta: 'destrucción media'),
        Metrica(
          valor: '$pctTres %',
          etiqueta: 'con 3★ en contra',
          color: pctTres >= 60 ? context.pal.derrota : pctTres >= 30 ? context.pal.aviso : context.pal.victoria,
        ),
      ]),
      if (caen.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Su base cae seguido: conviene cambiarla', style: context.txt.labelMedium!.copyWith(color: context.pal.derrota)),
        ListaFilas([
          for (final (m, t, n) in caen)
            FilaJugador(
              tag: m.tag,
              nombre: m.nombre,
              th: m.th,
              detalle: '3★ en contra en $t de $n guerras',
              derecha: ValorDerecha('${(t / n * 100).round()} %', color: context.pal.derrota),
            ),
        ]),
      ],
    ]);
  }

  /// Héroes del clan respecto al máximo de cada TH.
  Widget _heroes(BuildContext context, DatosClan d) {
    final resumenes = [for (final m in d.miembros) (m, progresoHeroes(m))].where((x) => x.$2.pct != null).toList();
    if (resumenes.isEmpty) {
      return const Tarjeta(titulo: 'Héroes al máximo de su TH', children: [Vacio('Todavía no hay datos de héroes.')]);
    }
    var niveles = 0, maximo = 0;
    for (final (_, p) in resumenes) {
      for (final h in p.heroes) {
        niveles += h.nivel < h.max ? h.nivel : h.max;
        maximo += h.max;
      }
    }
    final total = maximo > 0 ? (niveles / maximo * 100).round() : 0;
    final atrasados = resumenes.where((x) => x.$2.pct! < 70).toList()..sort((a, b) => a.$2.pct! - b.$2.pct!);
    final (nivel, _) = estadoHeroes(total);
    return Tarjeta(titulo: 'Héroes al máximo de su TH', children: [
      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text('$total %', style: Estilos.hero(colorNivel(context, nivel)).copyWith(fontSize: 32)),
        const SizedBox(width: 8),
        Expanded(child: Text('de los niveles de héroe del clan', style: context.txt.bodyMedium)),
      ]),
      const SizedBox(height: 8),
      BarraProgreso(total / 100, color: colorNivel(context, nivel)),
      const SizedBox(height: 8),
      Nota('Faltan ${miles(maximo - niveles)} niveles para que todos lleguen al máximo de su TH.'),
      if (atrasados.isNotEmpty)
        Desplegable(titulo: 'Héroes muy atrasados (${atrasados.length})', children: [
          ListaFilas([
            for (final (m, p) in atrasados)
              FilaJugador(
                tag: m.tag,
                nombre: m.nombre,
                th: m.th,
                derecha: ValorDerecha('${p.pct} %', color: context.pal.derrota),
              ),
          ]),
        ]),
    ]);
  }
}

/// Guerras normales y rondas de liga que tienen marcador con resultado.
List<Guerra> _conResultado(DatosClan d) => [...d.historialNormal, ...d.temporadasLiga.expand((t) => t.rondas)]
    .where((w) => w.marcador != null && w.marcador!.resultado.isNotEmpty)
    .toList();

String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Mvp {
  _Mvp(this.m, this.s, this.destruccion, this.oro, this.ataquesCapital);
  final Miembro m;
  final Estadisticas s;
  final double destruccion;
  final int oro, ataquesCapital;
}
