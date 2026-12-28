import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/logica.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import 'comunes.dart';
import 'rangos.dart';

const _urlPerfilCoc = 'https://link.clashofclans.com/es?action=OpenPlayerProfile&tag=';

/// TH mínimo para entrar al clan (desde ahí hay bases de guerra).
const _thMinimo = 6;

/// Perfil de un jugador (contenidoPerfil de Dashboard.html).
class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key, required this.tag});
  final String tag;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final m = d.miembro(tag);
    final h = d.historial[tag] ?? const <RegistroJugador>[];
    final nombre = m?.nombre ?? (h.isNotEmpty ? h.first.nombre : tag);
    final terminadas = h.where((x) => x.terminada).toList();

    return PantallaDetalle(
      titulo: 'Perfil',
      acciones: [
        if (m != null)
          IconButton(
            tooltip: 'Comparar con otro jugador',
            icon: const Icon(PhosphorIconsRegular.scales),
            onPressed: () => context.push('/miembros/comparar?a=${Uri.encodeQueryComponent(tag)}'),
          ),
        IconButton(
          tooltip: 'Ver perfil en Clash of Clans',
          icon: const Icon(PhosphorIconsRegular.arrowSquareOut),
          onPressed: () => abrirUrl(_urlPerfilCoc + Uri.encodeComponent(tag.replaceAll('#', ''))),
        ),
      ],
      hijos: [
        _Cabecera(d: d, m: m, tag: tag, nombre: nombre),
        _TarjetaStats('Guerras', Estadisticas(terminadas.where((x) => x.tipo == 'Normal').toList())),
        _TarjetaStats('Liga', Estadisticas(terminadas.where((x) => x.tipo == 'Liga').toList())),
        if (m != null) ...[
          ?_tarjetaRango(context, d, m),
          _TarjetaSemanas(d: d, m: m),
        ],
        _TarjetaDefensa(m: m, historial: h),
        if (m != null) ?_TarjetaEjercito.crear(d, m),
        ?_tarjetaCapital(context, d, m, tag),
        if (m != null) _OtrosDatos(d: d, m: m),
        _Historial(h),
      ],
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.d, required this.m, required this.tag, required this.nombre});
  final DatosClan d;
  final Miembro? m;
  final String tag, nombre;

  @override
  Widget build(BuildContext context) {
    final m = this.m;
    final multi = textoMulticuenta(d, tag);
    final act = m == null ? null : nivelActividad(m);
    return Column(children: [
      Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.pal.oroSuave, shape: BoxShape.circle),
        child: Text(iniciales(nombre), style: Estilos.numL(context.pal.sobreOroSuave)),
      ),
      const SizedBox(height: 8),
      Text(nombre, style: context.txt.headlineMedium, textAlign: TextAlign.center),
      const SizedBox(height: 6),
      if (m != null)
        Wrap(alignment: WrapAlignment.center, spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          InsigniaTH(m.th),
          Text('${m.rol} · Nivel ${m.nivel} · $tag', style: context.txt.bodyMedium),
        ])
      else
        Text.rich(
          TextSpan(style: context.txt.bodyMedium, children: [
            TextSpan(text: '$tag · '),
            TextSpan(text: 'Ya no está en el clan', style: TextStyle(color: context.pal.derrota)),
          ]),
        ),
      if (multi.isNotEmpty) ...[
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(PhosphorIconsRegular.link, size: 14, color: context.pal.oro),
          const SizedBox(width: 4),
          Flexible(child: Text(multi, style: context.txt.labelMedium!.copyWith(color: context.pal.oro))),
        ]),
      ],
      if (m != null && m.ranked != null) ...[const SizedBox(height: 8), _Ranked(d: d, m: m)],
      if (m != null && act != null) ...[
        const SizedBox(height: 16),
        CajaEstado(nivel: act.nivel, icono: PhosphorIconsRegular.lightning, titulo: act.titulo, texto: act.detalle),
      ],
      if (m != null && m.preferencia.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(style: context.txt.bodyMedium, children: [
            const TextSpan(text: 'Preferencia de guerra: '),
            TextSpan(
              text: m.preferencia == 'Dentro' ? 'Dentro' : 'Fuera',
              style: TextStyle(
                  color: m.preferencia == 'Dentro' ? context.pal.victoria : context.pal.derrota,
                  fontWeight: FontWeight.w600),
            ),
          ]),
        ),
      ],
    ]);
  }
}

/// Liga de ranked y posición dentro del clan (en total y entre los de su mismo TH).
class _Ranked extends StatelessWidget {
  const _Ranked({required this.d, required this.m});
  final DatosClan d;
  final Miembro m;

  @override
  Widget build(BuildContext context) {
    final clan = d.miembros.where((x) => x.ranked != null).toList()..sort(ordenRanked);
    final mismoTH = clan.where((x) => x.th == m.th).toList();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: context.pal.infoSuave, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconoRanked(m.ranked, tamano: 20),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '${nombreLiga(m.ranked!.nombre)} · ${miles(m.trofeos)} trofeos · '
            '${mismoTH.indexOf(m) + 1}° de ${mismoTH.length} TH${m.th} · ${clan.indexOf(m) + 1}° del clan',
            style: context.txt.labelMedium!.copyWith(color: context.pal.info),
          ),
        ),
      ]),
    );
  }
}

class _TarjetaStats extends StatelessWidget {
  const _TarjetaStats(this.titulo, this.s);
  final String titulo;
  final Estadisticas s;

  @override
  Widget build(BuildContext context) {
    if (s.guerras == 0) {
      return Tarjeta(titulo: titulo, children: const [Vacio('Sin guerras terminadas registradas.')]);
    }
    return Tarjeta(titulo: titulo, children: [
      Text('${s.guerras} ${plural(s.guerras, 'guerra terminada', 'guerras terminadas')} · ${s.estrellas}★ en total',
          style: context.txt.bodyMedium),
      const SizedBox(height: 12),
      FilaMetricas([
        Metrica(
            valor: '${s.participacion} %',
            etiqueta: 'participación',
            color: colorNivel(context, colorParticipacion(s.participacion!))),
        Metrica(
            valor: '${s.perdidos}',
            etiqueta: 'ataques perdidos',
            color: s.perdidos > 0 ? context.pal.derrota : context.pal.victoria),
        Metrica(
            valor: s.promedio != null ? '${decimal(s.promedio!)}★' : '—', etiqueta: 'por ataque', color: context.pal.oro),
      ]),
    ]);
  }
}

// ─── Rango ───
Widget? _tarjetaRango(BuildContext context, DatosClan d, Miembro m) {
  if (m.rol == 'Líder' || esSecundaria(d, m.tag)) return null;
  final ctx = ContextoRangos(d);
  final x = ResumenMiembro(m, d);
  if (m.rol == 'Colíder') {
    final e = evaluarColider(d, x, ctx);
    return Tarjeta(titulo: 'Rango: Colíder', children: [
      CajaEstado(
        nivel: e.cumple ? Nivel.verde : Nivel.amarillo,
        icono: e.cumple ? PhosphorIconsRegular.checkCircle : PhosphorIconsRegular.warning,
        titulo: e.cumple ? 'Cumple los requisitos de colíder' : 'Cumple ${e.cuantos} de ${e.total} requisitos de colíder',
        texto: e.racha >= ReglasColider.semanasBajar
            ? '${e.racha} semanas seguidas sin cumplir'
            : 'Revisa el detalle abajo',
      ),
      const SizedBox(height: 12),
      ListaRequisitos(e.req),
    ]);
  }
  final e = evaluarVeterano(d, x, ctx);
  final (Nivel nivel, IconData icono, String titulo, String texto) estado = m.rol == 'Veterano'
      ? (e.motivos.isNotEmpty
          ? (
              Nivel.rojo,
              PhosphorIconsRegular.arrowDown,
              e.reincide ? 'Ya había bajado antes: corresponde expulsión' : 'Le corresponde bajar a miembro',
              e.motivos.join(' · ')
            )
          : e.cumple
              ? (Nivel.verde, PhosphorIconsRegular.checkCircle, 'Cumple los requisitos de veterano', 'Mantiene su rango')
              : (
                  Nivel.amarillo,
                  PhosphorIconsRegular.warning,
                  'Cumple ${e.cuantos} de ${e.total} requisitos de veterano',
                  'Si no mejora, puede bajar a miembro'
                ))
      : (e.cumple
          ? (Nivel.verde, PhosphorIconsRegular.arrowUp, '¡Cumple todo para subir a veterano!', 'Los líderes lo pueden ascender')
          : (
              Nivel.amarillo,
              PhosphorIconsRegular.hourglass,
              'Cumple ${e.cuantos} de ${e.total} requisitos para veterano',
              'Abajo, lo que le falta'
            ));
  return Tarjeta(titulo: 'Rango: ${m.rol}', children: [
    CajaEstado(nivel: estado.$1, icono: estado.$2, titulo: estado.$3, texto: estado.$4),
    const SizedBox(height: 12),
    ListaRequisitos(e.req),
  ]);
}

class _TarjetaSemanas extends StatelessWidget {
  const _TarjetaSemanas({required this.d, required this.m});
  final DatosClan d;
  final Miembro m;

  @override
  Widget build(BuildContext context) {
    final registro = inicioRegistro(d);
    final semanas = semanasRecientes(ReglasColider.semanasVer).map((s) => semanaJugador(d, m, s, registro)).toList();
    final racha = rachaSinCumplir(semanas);
    final p = context.pal;
    return Tarjeta(titulo: 'Semana a semana', children: [
      Nota('Cumple la semana en que usó al menos el $partVerde % de sus ataques de guerra y liga, y al menos '
          '${ReglasColider.capital} de ${ReglasColider.ataquesCapital} ataques de capital. '
          'Las semanas sin guerras ni capital no cuentan.'),
      ListaFilas([
        for (final h in semanas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    h.s.enCurso
                        ? 'Esta semana'
                        : '${fecha(h.s.ini)} al ${fecha(h.s.fin.subtract(const Duration(days: 1)))}',
                    style: context.txt.labelLarge,
                  ),
                  if (h.antes != null)
                    Text(h.antes!, style: context.txt.bodyMedium)
                  else
                    Text.rich(TextSpan(style: context.txt.bodyMedium, children: [
                      h.pct == null
                          ? const TextSpan(text: 'sin guerras')
                          : TextSpan(
                              text: '${h.usados}/${h.disp} ataques',
                              style: TextStyle(color: colorNivel(context, colorParticipacion(h.pct!)))),
                      const TextSpan(text: ' · '),
                      h.cap == null
                          ? const TextSpan(text: 'sin capital')
                          : TextSpan(
                              text: 'capital ${h.cap}/${ReglasColider.ataquesCapital}',
                              style: TextStyle(color: h.cap! >= ReglasColider.capital ? p.victoria : p.derrota)),
                    ])),
                ]),
              ),
              if (h.s.enCurso)
                Text('en curso', style: context.txt.labelSmall)
              else
                Icon(
                  h.ok == null
                      ? PhosphorIconsRegular.circleDashed
                      : h.ok!
                          ? PhosphorIconsRegular.checkCircle
                          : PhosphorIconsRegular.xCircle,
                  color: h.ok == null ? p.textoSuave : (h.ok! ? p.victoria : p.derrota),
                ),
            ]),
          ),
      ]),
      if (racha >= ReglasColider.semanasBajar) Nota('$racha semanas seguidas sin cumplir.', color: p.derrota),
    ]);
  }
}

// ─── Defensa ───
class _TarjetaDefensa extends StatelessWidget {
  const _TarjetaDefensa({required this.m, required this.historial});
  final Miembro? m;
  final List<RegistroJugador> historial;

  @override
  Widget build(BuildContext context) {
    final guerras = historial.where((x) => x.terminada && x.vecesAtacado != null).toList();
    if (guerras.isEmpty) {
      return Tarjeta(titulo: 'Defensa', children: const [Vacio('Aparece después de su próxima guerra.')]);
    }
    final atacada = guerras.where((x) => x.vecesAtacado! > 0).toList();
    final tres = atacada.where((x) => x.estrellasRecibidas == 3).length;
    final pctTres = (tres / guerras.length * 100).round();
    final promedio =
        atacada.isEmpty ? '0' : decimal(atacada.fold(0, (s, x) => s + (x.estrellasRecibidas ?? 0)) / atacada.length);
    final (Nivel nivel, String texto) e = guerras.length >= 2 && pctTres >= 60
        ? (Nivel.rojo, 'Su base cae seguido: conviene cambiarla')
        : pctTres >= 30
            ? (Nivel.amarillo, 'Su base cae a veces')
            : (Nivel.verde, 'Su base resiste bien');
    final p = context.pal;
    return Tarjeta(titulo: 'Defensa', children: [
      Text('${guerras.length} ${plural(guerras.length, 'guerra registrada', 'guerras registradas')}',
          style: context.txt.bodyMedium),
      const SizedBox(height: 12),
      CajaEstado(
        nivel: e.$1,
        icono: PhosphorIconsRegular.shieldCheck,
        titulo: e.$2,
        texto: 'Le hicieron 3 estrellas en $tres de ${guerras.length} guerras',
      ),
      const SizedBox(height: 12),
      FilaMetricas([
        Metrica(valor: '$promedio★', etiqueta: 'le sacan en promedio'),
        Metrica(
          valor: '$pctTres %',
          etiqueta: 'guerras con 3★ en contra',
          color: pctTres >= 60 ? p.derrota : pctTres >= 30 ? p.aviso : p.victoria,
        ),
        Metrica(valor: '${guerras.fold(0, (s, x) => s + x.vecesAtacado!)}', etiqueta: 'veces atacado'),
      ]),
      if (e.$1 != Nivel.verde && m != null && m!.th >= _thMinimo) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.go('/guerra/bases?th=${m!.th}'),
          icon: const Icon(PhosphorIconsRegular.houseLine, size: 18),
          label: Text('Ver bases de guerra para TH${m!.th}'),
        ),
      ],
      const SizedBox(height: 12),
      Text('Últimas defensas', style: context.txt.labelLarge),
      ListaFilas([
        for (final x in guerras.take(5))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('vs ${x.rival}', style: context.txt.labelLarge),
                  Text('${x.inicio != null ? fecha(x.inicio!) : ''} · ${x.tipo == 'Liga' ? 'Liga' : 'Guerra'}',
                      style: context.txt.bodyMedium),
                ]),
              ),
              Text(
                x.vecesAtacado! > 0 ? '${x.estrellasRecibidas}★ · ${pct(x.destruccionRecibida ?? 0)}' : 'no lo atacaron',
                style: Estilos.num(x.estrellasRecibidas == 3
                    ? p.derrota
                    : (x.estrellasRecibidas ?? 0) <= 1
                        ? p.victoria
                        : p.aviso),
              ),
            ]),
          ),
      ]),
    ]);
  }
}

// ─── Desarrollo del ejército ───
class _Categoria {
  _Categoria(this.nombre, this.pct, this.items, this.esHeroe);
  final String nombre;
  final int? pct;
  final List<ProgresoItem> items;
  final bool esHeroe;
}

class _TarjetaEjercito extends StatelessWidget {
  const _TarjetaEjercito(this.d, this.m, this.categorias, this.tieneDatos);
  final DatosClan d;
  final Miembro m;
  final List<_Categoria> categorias;
  final bool tieneDatos;

  static Widget? crear(DatosClan d, Miembro m) {
    final heroes = progresoHeroes(m);
    final ej = progresoEjercito(m);
    if (heroes.heroes.isEmpty && ej.categorias.isEmpty) return null;
    final categorias = [
      if (heroes.heroes.isNotEmpty && heroes.pct != null) _Categoria('Héroes', heroes.pct, heroes.heroes, true),
      if (ej.tieneDatos)
        for (final c in ej.categorias)
          _Categoria(c.nombre, c.pct, [...c.items]..sort((a, b) => a.nombre.compareTo(b.nombre)), false),
    ];
    return _TarjetaEjercito(d, m, categorias, ej.tieneDatos);
  }

  /// Promedio de los demás miembros con el mismo TH (solo los que ya tienen datos).
  int? _promedio(String api, bool esHeroe) {
    final con = d.miembros
        .where((x) => x.th == m.th && x.tag != m.tag && (esHeroe ? x.heroes : x.ejercito).isNotEmpty)
        .toList();
    if (con.isEmpty) return null;
    return (con.fold(0, (s, x) => s + ((esHeroe ? x.heroes : x.ejercito)[api] ?? 0)) / con.length).round();
  }

  @override
  Widget build(BuildContext context) {
    final total = desarrolloTotal(m);
    return Tarjeta(titulo: 'Desarrollo del ejército', children: [
      if (total != null) ...[
        CajaEstado(
          nivel: estadoHeroes(total).$1,
          icono: PhosphorIconsRegular.chartLineUp,
          titulo: '$total % de desarrollo para TH${m.th}',
          texto: 'Promedio de héroes, tropas, hechizos, mascotas y máquinas de asedio',
        ),
        const SizedBox(height: 8),
      ],
      for (final c in categorias)
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            iconColor: context.pal.oro,
            collapsedIconColor: context.pal.textoSuave,
            title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text.rich(TextSpan(style: context.txt.labelLarge, children: [
                    TextSpan(text: c.nombre),
                    TextSpan(
                      text: ' · ${c.items.where((x) => x.nivel >= x.max).length}/${c.items.length} al máximo',
                      style: context.txt.bodyMedium,
                    ),
                  ])),
                ),
                Text(c.pct != null ? '${c.pct} %' : '—', style: Estilos.num(context.pal.texto)),
              ]),
              if (c.pct != null) ...[
                const SizedBox(height: 6),
                BarraProgreso(c.pct! / 100, color: colorNivel(context, estadoHeroes(c.pct!).$1), alto: 6),
              ],
            ]),
            children: [for (final x in c.items) _item(context, x, c.esHeroe)],
          ),
        ),
      if (!tieneDatos) const Nota('Tropas, hechizos, mascotas y máquinas de asedio aparecen en un rato.'),
      const Nota('Toca una categoría para ver cada elemento. Máximos según el TH del jugador; '
          'lo que todavía no desbloquea cuenta como nivel 0.'),
    ]);
  }

  Widget _item(BuildContext context, ProgresoItem x, bool esHeroe) {
    final prom = _promedio(x.api, esHeroe);
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconoJuego(x.api),
          Expanded(child: Text(x.nombre, style: context.txt.bodyLarge)),
          Text('${x.nivel} / ${x.max}', style: Estilos.num(p.texto)),
        ]),
        const SizedBox(height: 4),
        BarraProgreso(x.pct / 100, color: colorNivel(context, estadoHeroes(x.pct).$1), alto: 6),
        const SizedBox(height: 2),
        Text.rich(TextSpan(style: context.txt.labelSmall, children: [
          x.nivel >= x.max
              ? TextSpan(text: 'al máximo', style: TextStyle(color: p.victoria))
              : TextSpan(text: '${x.pct} %'),
          if (prom != null)
            x.nivel > prom
                ? TextSpan(text: ' · sobre el promedio de TH${m.th} ($prom)', style: TextStyle(color: p.victoria))
                : x.nivel < prom
                    ? TextSpan(text: ' · bajo el promedio de TH${m.th} ($prom)', style: TextStyle(color: p.aviso))
                    : TextSpan(text: ' · igual al promedio ($prom)'),
        ])),
      ]),
    );
  }
}

// ─── Capital ───
Widget? _tarjetaCapital(BuildContext context, DatosClan d, Miembro? m, String tag) {
  if (d.capital.isEmpty) return null;
  ParticipanteCapital? de(FinDeSemana c) => c.participantes.where((x) => x.tag == tag).firstOrNull;
  final jugados = d.capital.map(de).whereType<ParticipanteCapital>().toList();
  final ultimo = de(d.capital.first);
  return Tarjeta(titulo: 'Capital', children: [
    Text('Atacó en ${jugados.length} de ${d.capital.length} fines de semana registrados', style: context.txt.bodyMedium),
    const SizedBox(height: 12),
    FilaMetricas([
      Metrica(
        valor: jugados.isEmpty ? '—' : miles(jugados.fold(0, (s, x) => s + x.oro) / jugados.length),
        etiqueta: 'oro promedio por fin de semana',
        color: context.pal.oro,
      ),
      Metrica(valor: ultimo != null ? '${ultimo.ataques}/${ultimo.limite}' : '0', etiqueta: 'ataques el último fin de semana'),
      Metrica(valor: m != null ? miles(m.aporteCapital) : '—', etiqueta: 'aportado en el clan', color: context.pal.oro),
    ]),
  ]);
}

class _OtrosDatos extends StatelessWidget {
  const _OtrosDatos({required this.d, required this.m});
  final DatosClan d;
  final Miembro m;

  @override
  Widget build(BuildContext context) {
    final registro = inicioRegistro(d);
    final desde = registro != null ? fecha(registro) : '—';
    return Tarjeta(titulo: 'Otros datos', children: [
      FilaMetricas([
        Metrica(valor: miles(m.donadas), etiqueta: 'donadas (temp.)', color: context.pal.victoria),
        Metrica(valor: miles(m.recibidas), etiqueta: 'recibidas (temp.)'),
      ]),
      const SizedBox(height: 12),
      FilaMetricas([
        Metrica(valor: '${d.estrellasClan[m.tag] ?? 0}★', etiqueta: 'estrellas de guerra en Pollos Hermanos', color: context.pal.oro),
        Metrica(valor: '${m.estrellasGuerra}★', etiqueta: 'estrellas de guerra (total de su cuenta)', color: context.pal.oro),
      ]),
      const SizedBox(height: 12),
      FilaMetricas([Metrica(valor: miles(m.juegos), etiqueta: 'pts. Juegos del Clan (total)')]),
      const SizedBox(height: 8),
      Nota('Las estrellas en Pollos Hermanos (guerras y liga) se cuentan desde el $desde.'),
      if (m.primeraVez != null)
        Nota(estabaDesdeInicio(d, m) ? 'En el clan desde antes del $desde.' : 'En el clan desde el ${fecha(m.primeraVez!)}.'),
    ]);
  }
}

// ─── Historial ───
class _Historial extends StatelessWidget {
  const _Historial(this.h);
  final List<RegistroJugador> h;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(titulo: 'Historial', children: [
      const Nota('Guerras más recientes primero.'),
      if (h.isEmpty)
        const Vacio('Todavía no tiene guerras registradas.')
      else
        ListaFilas([
          for (final x in h)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('vs ${x.rival}', style: context.txt.labelLarge),
                    Text(
                      '${x.inicio != null ? '${fecha(x.inicio!)} · ' : ''}${x.tipo == 'Liga' ? 'Liga' : 'Guerra'} · '
                      'TH${x.th} · posición ${x.pos}',
                      style: context.txt.bodyMedium,
                    ),
                  ]),
                ),
                _ResultadoGuerra(x),
              ]),
            ),
        ]),
    ]);
  }
}

/// Resultado de un jugador en una guerra (resultadoGuerra del dashboard).
class _ResultadoGuerra extends StatelessWidget {
  const _ResultadoGuerra(this.x);
  final RegistroJugador x;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (x.estado == EstadoGuerra.preparacion) return Etiqueta.estado(x.estado);
    final completo = x.usados >= x.disponibles;
    final texto = '${x.estrellas}★ · ${x.usados}/${x.disponiblesTotal}';
    if (!x.terminada) {
      return ValorDerecha(texto, detalle: completo ? null : 'en curso', color: completo ? p.oro : p.textoSuave);
    }
    if (x.justificados > 0) return ValorDerecha(texto, detalle: 'ganada: el que faltó no cuenta', color: p.oro);
    if (completo) return ValorDerecha(texto, color: p.oro);
    return x.usados > 0
        ? ValorDerecha(texto, detalle: 'perdió ${x.disponibles - x.usados}', color: p.derrota)
        : const Etiqueta('No atacó', tipo: TipoEtiqueta.perdido, icono: PhosphorIconsRegular.xCircle);
  }
}
