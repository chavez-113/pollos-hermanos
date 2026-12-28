import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import '../liga/recomendacion_liga.dart';
import 'plan_ataque.dart';

const _urlYoutube = 'https://www.youtube.com/results?search_query=';
const thMinimo = 6;

List<int> _conjuntoTH(Iterable<int> ths) => (ths.where((t) => t > 0).toSet().toList()..sort((a, b) => b - a));

/// Vista "Actual": cada guerra activa con su plan y enfrentamiento; sin guerra, la última y la ayuda para la próxima.
List<Widget> vistaGuerraActual(BuildContext context, DatosClan d) {
  final activas = [...d.activas]..sort((a, b) => (a.enPreparacion ? 1 : 0) - (b.enPreparacion ? 1 : 0));
  if (activas.isNotEmpty) {
    final ths = _conjuntoTH(activas.expand((w) => w.jugadores.map((j) => j.th)));
    return [
      for (final w in activas) ...[
        ...tarjetasGuerra(context, d, w),
        if (!w.terminada && rivalDe(d, w) != null) ...[
          TarjetaPlanAtaque(guerra: w, rival: rivalDe(d, w)!),
          TarjetaEnfrentamiento(guerra: w, rival: rivalDe(d, w)!),
        ],
      ],
      if (activas.any((w) => w.enPreparacion)) TarjetaIrABases(ths: ths),
      TarjetaEstrategias(ths: ths),
    ];
  }
  final ths = _conjuntoTH(d.miembros.map((m) => m.th));
  return [
    const Tarjeta(children: [Vacio('No hay ninguna guerra en curso.', icono: PhosphorIconsRegular.moonStars)]),
    if (d.ultimaNormal != null) AvisoGuerraAnterior(datos: d),
    TarjetaIrABases(ths: ths),
    TarjetaEstrategias(ths: ths),
    if (d.ultima != null) ...[
      Text('Última guerra', style: context.txt.labelLarge),
      ...tarjetasGuerra(context, d, d.ultima!),
    ],
  ];
}

/// tarjetaGuerra: marcador, quién falta y la alineación. En preparación, los cambios recomendados (liga)
/// o quién no atacó en la guerra anterior (normal).
List<Widget> tarjetasGuerra(BuildContext context, DatosClan d, Guerra w) {
  if (w.enPreparacion) {
    return [
      TarjetaMarcador(guerra: w),
      w.esLiga ? CambiosRecomendadosLiga(guerra: w) : AvisoGuerraAnterior(datos: d, guerra: w),
    ];
  }
  return [TarjetaMarcador(guerra: w), TarjetaFaltan(guerra: w), TarjetaAlineacion(guerra: w)];
}

String _tiempo(Guerra w) {
  final ahora = DateTime.now();
  if (w.enPreparacion && w.inicio != null) return 'La batalla empieza en ${duracion(w.inicio!.difference(ahora))}';
  if (w.enCurso && w.fin != null) return 'Termina en ${duracion(w.fin!.difference(ahora))}';
  return w.fin != null ? 'Terminó el ${fecha(w.fin!)}' : '';
}

class TarjetaMarcador extends StatelessWidget {
  const TarjetaMarcador({super.key, required this.guerra});
  final Guerra guerra;

  @override
  Widget build(BuildContext context) {
    final w = guerra, p = context.pal;
    final d = ClanScope.of(context).datos!;
    final total = w.ataquesTotales, usados = w.ataquesUsados;
    Widget lado(String nombre, String valor, CrossAxisAlignment al, IconData icono) => Expanded(
          child: Column(crossAxisAlignment: al, children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: p.oroSuave, borderRadius: BorderRadius.circular(12)),
              child: Icon(icono, color: p.sobreOroSuave),
            ),
            const SizedBox(height: 8),
            Text(nombre, style: context.txt.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(valor, style: Estilos.hero(p.texto)),
          ]),
        );
    return Tarjeta(children: [
      Row(children: [
        Etiqueta(w.esLiga ? 'Liga' : 'Guerra', icono: w.esLiga ? PhosphorIconsRegular.trophy : PhosphorIconsRegular.sword),
        const SizedBox(width: 6),
        Etiqueta.estado(w.estado),
        const Spacer(),
        Flexible(child: Text(_tiempo(w), style: context.txt.bodyMedium, textAlign: TextAlign.end)),
      ]),
      const SizedBox(height: 16),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        lado(d.clan.nombre, '${w.estrellas}', CrossAxisAlignment.start, PhosphorIconsRegular.shieldStar),
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Text('vs', style: context.txt.labelLarge!.copyWith(color: p.textoSuave)),
        ),
        // El JSON no trae el marcador del rival en guerras activas
        lado(w.rival, '—', CrossAxisAlignment.end, PhosphorIconsRegular.shield),
      ]),
      Text('estrellas', style: context.txt.labelSmall),
      if (w.enPreparacion)
        Nota('${w.jugadores.length} jugadores en la alineación.')
      else ...[
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Text('Ataques usados', style: context.txt.labelSmall)),
          Text('$usados / $total', style: Estilos.num(p.texto)),
        ]),
        const SizedBox(height: 6),
        BarraProgreso(total > 0 ? usados / total : 0),
      ],
    ]);
  }
}

/// La tarjeta ámbar "Faltan N por atacar" con copiar y WhatsApp.
class TarjetaFaltan extends StatelessWidget {
  const TarjetaFaltan({super.key, required this.guerra});
  final Guerra guerra;

  @override
  Widget build(BuildContext context) {
    final w = guerra, p = context.pal;
    final faltan = w.jugadores.where((j) => !j.completo).toList();
    if (faltan.isEmpty) {
      return Tarjeta(color: p.victoriaSuave, children: [
        Row(children: [
          Icon(PhosphorIconsRegular.checkCircle, color: p.victoria),
          const SizedBox(width: 10),
          Text('¡Todos usaron sus ataques!', style: context.txt.labelLarge!.copyWith(color: p.victoria)),
        ]),
      ]);
    }
    final titulo = w.enCurso ? 'Faltan ${faltan.length} por atacar' : 'No usaron todos sus ataques (${faltan.length})';
    final nombres = faltan.map((j) => j.nombre).toList();
    final lista = nombres.length > 1
        ? '${nombres.sublist(0, nombres.length - 1).join(', ')} y ${nombres.last}'
        : nombres.first;
    final texto = w.fin == null
        ? ''
        : '⚔️ Faltan por atacar: ${nombres.join(', ')}. ¡Quedan ${duracion(w.fin!.difference(DateTime.now()))}! 🐔';
    return Tarjeta(color: w.enCurso ? p.avisoSuave : p.derrotaSuave, children: [
      Row(children: [
        Icon(w.enCurso ? PhosphorIconsRegular.hourglassMedium : PhosphorIconsRegular.xCircle,
            color: w.enCurso ? p.aviso : p.derrota),
        const SizedBox(width: 10),
        Expanded(
          child: Text(titulo,
              style: context.txt.titleMedium!.copyWith(color: w.enCurso ? p.aviso : p.derrota)),
        ),
      ]),
      const SizedBox(height: 4),
      Padding(padding: const EdgeInsets.only(left: 34), child: Text(lista, style: context.txt.bodyLarge)),
      if (w.enCurso && texto.isNotEmpty) ...[const SizedBox(height: 16), BotonesCompartir(texto)],
    ]);
  }
}

enum _FiltroAlineacion { todos, faltan, completos }

/// Alineación con filtros Todos / Faltan / Completos.
class TarjetaAlineacion extends StatefulWidget {
  const TarjetaAlineacion({super.key, required this.guerra});
  final Guerra guerra;

  @override
  State<TarjetaAlineacion> createState() => _TarjetaAlineacionState();
}

class _TarjetaAlineacionState extends State<TarjetaAlineacion> {
  var _filtro = _FiltroAlineacion.todos;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final todos = [...widget.guerra.jugadores]..sort((a, b) => a.pos - b.pos);
    final faltan = todos.where((j) => !j.completo).length;
    final visibles = todos.where((j) => switch (_filtro) {
          _FiltroAlineacion.todos => true,
          _FiltroAlineacion.faltan => !j.completo,
          _FiltroAlineacion.completos => j.completo,
        });
    return Tarjeta(titulo: 'Alineación', children: [
      Filtros(
        opciones: {
          _FiltroAlineacion.todos: 'Todos',
          _FiltroAlineacion.faltan: 'Faltan ($faltan)',
          _FiltroAlineacion.completos: 'Completos',
        },
        valor: _filtro,
        onChanged: (f) => setState(() => _filtro = f),
      ),
      const SizedBox(height: 4),
      if (visibles.isEmpty) const Vacio('Nadie en este filtro.'),
      ListaFilas([
        for (final j in visibles)
          FilaJugador(
            tag: j.tag,
            nombre: j.nombre,
            th: j.th,
            pos: '${j.pos}',
            detalle: j.completo
                ? '${j.usados}/${j.disponibles} ataques'
                : j.usados > 0
                    ? '${j.usados}/${j.disponibles} · le queda ${j.disponibles - j.usados}'
                    : '0/${j.disponibles} · sin atacar',
            detalleColor: j.completo ? null : (widget.guerra.enCurso ? p.aviso : p.derrota),
            derecha: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Estrellas(j.estrellas),
              Text(j.destruccion != null ? pct(j.destruccion!) : '—', style: context.txt.labelSmall),
            ]),
          ),
      ]),
    ]);
  }
}

/// Plan de ataque sugerido según los TH de cada lado, con copiar y WhatsApp.
class TarjetaPlanAtaque extends StatelessWidget {
  const TarjetaPlanAtaque({super.key, required this.guerra, required this.rival});
  final Guerra guerra;
  final RivalGuerra rival;

  @override
  Widget build(BuildContext context) {
    final w = guerra, p = context.pal;
    final r = planDeAtaque(w.jugadores, rival.miembros);
    final normal = !w.esLiga;
    final sinObjetivo = r.plan.where((x) => x.$2 == null).toList();
    final consejoSinObjetivo = normal
        ? 'que ataque una base ya atacada para sumar destrucción, o espere a que se limpien las bajas'
        : 'mejor cambiarlo por alguien de TH más alto si se puede';
    final texto = [
      '🎯 Plan de ataque vs ${w.rival}',
      ...r.plan.where((x) => x.$2 != null).map((x) => '${x.$1.pos}. ${x.$1.nombre} → #${x.$2!.pos} (TH${x.$2!.th})'),
      if (sinObjetivo.isNotEmpty) ...[
        '',
        'Sin base de su TH o menor: ${sinObjetivo.map((x) => x.$1.nombre).join(', ')} ($consejoSinObjetivo).',
      ],
      if (normal && r.sinAsignar.isNotEmpty) ...[
        '',
        '2° ataques: ${r.sinAsignar.map((b) => '#${b.pos} (TH${b.th})').join(', ')} y limpiar lo que quede.',
      ],
      if (normal && r.sinAsignar.isEmpty) ...['', '2° ataque: libre, para limpiar las bases que queden.'],
    ].join('\n');

    String motivo(JugadorGuerra j, BaseRival o) =>
        o.pos == j.pos ? 'espejo' : o.th < j.th ? 'TH menor (${j.th - o.th})' : 'mismo TH';

    return Tarjeta(
      titulo: 'Plan de ataque sugerido',
      accion: Icon(PhosphorIconsRegular.crosshair, color: p.oro),
      children: [
        Nota('Sugerencia según los TH de cada lado: nadie ataca una base de TH más alto que el suyo.'
            '${normal ? ' Es para el primer ataque; el segundo queda para las bases sin asignar y para limpiar.' : ''}'
            ' Ajústenla si saben que alguna base es más difícil.'),
        ListaFilas([
          for (final (j, o) in r.plan)
            FilaJugador(
              tag: j.tag,
              nombre: j.nombre,
              pos: '${j.pos}',
              detalle: j.completo
                  ? 'Ya atacó'
                  : j.usados > 0
                      ? '${j.usados}/${j.disponibles} ataques'
                      : 'TH${j.th}',
              detalleColor: j.completo ? p.victoria : (j.usados > 0 ? p.aviso : null),
              derecha: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(PhosphorIconsRegular.arrowRight, size: 18, color: p.textoSuave),
                  const SizedBox(width: 12),
                  Flexible(
                    child: o != null
                        ? ValorDerecha('#${o.pos} · TH${o.th}', detalle: motivo(j, o))
                        : ValorDerecha('sin base de su TH',
                            detalle: normal ? 'apoyar / limpiar' : 'evaluar cambio', color: p.aviso),
                  ),
                ]),
              ),
            ),
        ]),
        if (r.sinAsignar.isNotEmpty)
          Nota('Bases sin asignar${normal ? ', para los 2° ataques de los más fuertes' : ''}: '
              '${r.sinAsignar.map((b) => '#${b.pos} · TH${b.th}').join(' · ')}'),
        const SizedBox(height: 12),
        BotonesCompartir(texto, etiqueta: 'Copiar plan'),
      ],
    );
  }
}

/// Compara nuestra alineación con la del rival: bases por TH y el espejo de cada posición.
class TarjetaEnfrentamiento extends StatelessWidget {
  const TarjetaEnfrentamiento({super.key, required this.guerra, required this.rival});
  final Guerra guerra;
  final RivalGuerra rival;

  @override
  Widget build(BuildContext context) {
    final w = guerra, r = rival, p = context.pal;
    Map<int, int> contar(Iterable<int> l) {
      final c = <int, int>{};
      for (final th in l) {
        c[th] = (c[th] ?? 0) + 1;
      }
      return c;
    }

    final nuestros = contar(w.jugadores.map((j) => j.th));
    final suyos = contar(r.miembros.map((m) => m.th));
    final ths = {...nuestros.keys, ...suyos.keys}.toList()..sort((a, b) => b - a);
    String promedio(Iterable<int> l) => l.isEmpty ? '—' : decimal(l.reduce((a, b) => a + b) / l.length);
    final espejo = {for (final m in r.miembros) m.pos: m};
    final cabecera = context.txt.labelSmall!.copyWith(letterSpacing: 0.8);

    Widget celda(int a, int b) => Text(
          a > 0 ? '$a' : '—',
          textAlign: TextAlign.end,
          style: Estilos.num(a > b ? p.victoria : a < b ? p.derrota : p.texto),
        );

    return Tarjeta(titulo: 'Enfrentamiento por TH', children: [
      Row(children: [
        if (r.insignia != null) ...[
          Image.network(r.insignia!, width: 24, height: 24, errorBuilder: (_, _, _) => const SizedBox()),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            '${r.rival}${r.nivel != null ? ' · nivel ${r.nivel}' : ''} · ${w.jugadores.length} contra ${r.miembros.length}',
            style: context.txt.bodyMedium,
          ),
        ),
      ]),
      const SizedBox(height: 12),
      FilaMetricas([
        Metrica(valor: 'TH${promedio(w.jugadores.map((j) => j.th))}', etiqueta: 'promedio nuestro'),
        Metrica(valor: 'TH${promedio(r.miembros.map((m) => m.th))}', etiqueta: 'promedio rival'),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: Text('TH', style: cabecera)),
        SizedBox(width: 90, child: Text('NOSOTROS', textAlign: TextAlign.end, style: cabecera)),
        SizedBox(width: 70, child: Text('RIVAL', textAlign: TextAlign.end, style: cabecera)),
      ]),
      const SizedBox(height: 4),
      ListaFilas([
        for (final th in ths)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Expanded(child: Align(alignment: Alignment.centerLeft, child: InsigniaTH(th))),
              SizedBox(width: 90, child: celda(nuestros[th] ?? 0, suyos[th] ?? 0)),
              SizedBox(width: 70, child: celda(suyos[th] ?? 0, nuestros[th] ?? 0)),
            ]),
          ),
      ]),
      const Nota('En cada TH, en verde el que tiene más bases y en rojo el que tiene menos.'),
      Desplegable(titulo: 'Posición por posición', children: [
        ListaFilas([
          for (final j in [...w.jugadores]..sort((a, b) => a.pos - b.pos))
            Builder(builder: (context) {
              final m = espejo[j.pos];
              final dif = m == null ? 0 : m.th - j.th;
              return FilaJugador(
                tag: j.tag,
                nombre: j.nombre,
                th: j.th,
                pos: '${j.pos}',
                detalle: 'espejo: ${m != null ? '${m.nombre} · TH${m.th}' : '—'}',
                derecha: m == null
                    ? null
                    : Text(
                        dif > 0 ? '+$dif TH' : dif < 0 ? '$dif TH' : 'mismo TH',
                        style: context.txt.labelMedium!
                            .copyWith(color: dif > 0 ? p.derrota : dif < 0 ? p.victoria : p.textoSuave),
                      ),
              );
            }),
        ]),
        const Nota('+ el rival en tu misma posición tiene un TH más alto · − tiene uno más bajo'),
      ]),
    ]);
  }
}

/// Ataques por TH: los videos más recientes de YouTube.
class TarjetaEstrategias extends StatelessWidget {
  const TarjetaEstrategias({super.key, required this.ths});
  final List<int> ths;

  @override
  Widget build(BuildContext context) {
    if (ths.isEmpty) return const SizedBox.shrink();
    final anio = DateTime.now().year;
    return Tarjeta(titulo: 'Ataques por TH', children: [
      const Nota('Abre en YouTube los ataques de guerra más recientes para cada TH. '
          'Así siempre están al día con los últimos cambios del juego.'),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final th in ths)
          ActionChip(
            avatar: const Icon(PhosphorIconsRegular.youtubeLogo, size: 16),
            label: Text('TH$th'),
            onPressed: () =>
                abrirUrl(_urlYoutube + Uri.encodeComponent('mejores ataques TH$th guerra clash of clans $anio')),
          ),
      ]),
    ]);
  }
}

/// Acceso directo a las bases de guerra de cada TH en juego.
class TarjetaIrABases extends StatelessWidget {
  const TarjetaIrABases({super.key, required this.ths});
  final List<int> ths;

  @override
  Widget build(BuildContext context) {
    final validos = ths.where((t) => t >= thMinimo).toList();
    if (validos.isEmpty) return const SizedBox.shrink();
    return Tarjeta(titulo: 'Bases para la guerra', children: [
      const Nota('Bases de guerra recomendadas para cada TH. Toca uno para verlas.'),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final th in validos)
          ActionChip(
            avatar: const Icon(PhosphorIconsRegular.mapTrifold, size: 16),
            label: Text('TH$th'),
            onPressed: () => context.push('/guerra/bases?th=$th'),
          ),
      ]),
    ]);
  }
}

/// Quiénes no usaron todos sus ataques en la última guerra normal (avisoGuerraAnterior).
/// Con una guerra en preparación revisa su alineación; sin guerra, sirve para la próxima búsqueda.
class AvisoGuerraAnterior extends StatelessWidget {
  const AvisoGuerraAnterior({super.key, required this.datos, this.guerra});
  final DatosClan datos;
  final Guerra? guerra;

  @override
  Widget build(BuildContext context) {
    final u = datos.ultimaNormal;
    if (u == null) return const SizedBox.shrink();
    final w = guerra, p = context.pal;
    final enAlineacion = w?.jugadores.map((j) => j.tag).toSet();
    final fallaron = u.jugadores
        .where((j) =>
            j.usados < j.disponibles && datos.miembro(j.tag) != null && (enAlineacion?.contains(j.tag) ?? true))
        .toList()
      ..sort((a, b) => a.usados != b.usados ? a.usados - b.usados : a.pos - b.pos);
    return Tarjeta(
      titulo: w != null ? 'No atacaron en la guerra anterior' : 'Antes de buscar la próxima guerra',
      children: [
        Nota('Según la última guerra, vs ${u.rival}${u.fin != null ? ' (${fecha(u.fin!)})' : ''}.'),
        if (fallaron.isEmpty)
          Vacio('${w != null ? 'Todos los de esta alineación' : 'Todos'} usaron sus ataques en esa guerra.',
              icono: PhosphorIconsRegular.checkCircle, color: p.victoria)
        else ...[
          Nota(w != null
              ? 'En guerras normales la alineación no se puede cambiar durante la preparación. '
                  'Tenlo en cuenta para la próxima búsqueda.'
              : 'Recomendación: no incluirlos en la próxima guerra.'),
          ListaFilas([
            for (final j in fallaron)
              FilaJugador(
                tag: j.tag,
                nombre: j.nombre,
                th: j.th,
                derecha: Text('${j.usados}/${j.disponibles}', style: Estilos.num(p.derrota)),
              ),
          ]),
        ],
      ],
    );
  }
}
