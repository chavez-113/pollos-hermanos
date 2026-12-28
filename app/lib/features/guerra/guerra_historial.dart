import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/logica.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';

/// Vista "Historial": guerras normales terminadas, con filtro por mes (htmlHistorialGuerras).
class HistorialGuerras extends StatefulWidget {
  const HistorialGuerras({super.key});

  @override
  State<HistorialGuerras> createState() => _HistorialGuerrasState();
}

class _HistorialGuerrasState extends State<HistorialGuerras> {
  String _mes = 'todos';

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!, p = context.pal;
    final todas = d.historialNormal;
    if (todas.isEmpty) {
      return const Tarjeta(children: [
        Vacio('Todavía no hay guerras normales terminadas. Van a aparecer aquí a medida que se jueguen.'),
      ]);
    }
    final meses = todas.where((w) => w.inicio != null).map((w) => claveMes(w.inicio!)).toSet().toList();
    if (_mes != 'todos' && !meses.contains(_mes)) _mes = 'todos';
    final lista = [
      for (var i = 0; i < todas.length; i++)
        if (_mes == 'todos' || (todas[i].inicio != null && claveMes(todas[i].inicio!) == _mes)) (i, todas[i]),
    ];
    int res(String k) => lista.where((x) => x.$2.marcador?.resultado == k).length;

    // Racha: resultados iguales seguidos desde la guerra más reciente
    final conResultado = todas.where((w) => (w.marcador?.resultado ?? '').isNotEmpty).toList();
    var racha = 0;
    while (racha < conResultado.length &&
        conResultado[racha].marcador!.resultado == conResultado.first.marcador!.resultado) {
      racha++;
    }
    final tipoRacha = racha > 0 ? conResultado.first.marcador!.resultado : null;

    final usados = lista.fold<int>(0, (s, x) => s + x.$2.ataquesUsados);
    final disponibles = lista.fold<int>(0, (s, x) => s + x.$2.ataquesTotales);
    final part = disponibles > 0 ? (usados / disponibles * 100).round() : null;
    final promedio = usados > 0 ? decimal(lista.fold<int>(0, (s, x) => s + x.$2.estrellas) / usados) : '—';
    final empates = res('empate');
    final iconoRacha = switch (tipoRacha) {
      'victoria' => PhosphorIconsRegular.trophy,
      'derrota' => PhosphorIconsRegular.skull,
      _ => PhosphorIconsRegular.handshake,
    };
    final colorRacha = switch (tipoRacha) {
      'victoria' => p.victoria,
      'derrota' => p.derrota,
      _ => p.info,
    };
    // Gráfico: participación de cada guerra, de la más antigua a la más reciente
    final grafico = lista.reversed.toList();

    Widget metrica(Widget valor, String etiqueta) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.superficie, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              valor,
              const SizedBox(height: 2),
              Text(etiqueta, style: context.txt.labelSmall),
            ]),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownMenu<String>(
        initialSelection: _mes,
        expandedInsets: EdgeInsets.zero,
        leadingIcon: const Icon(PhosphorIconsRegular.calendarBlank),
        onSelected: (v) => setState(() => _mes = v ?? 'todos'),
        dropdownMenuEntries: [
          DropdownMenuEntry(value: 'todos', label: 'Todas las registradas (${todas.length})'),
          for (final k in meses) DropdownMenuEntry(value: k, label: nombreMes(k)),
        ],
      ),
      const SizedBox(height: separacion),
      Row(children: [
        metrica(
          Text.rich(TextSpan(children: [
            TextSpan(text: '${res('victoria')}', style: TextStyle(color: p.victoria)),
            const TextSpan(text: '-'),
            TextSpan(text: '${res('derrota')}', style: TextStyle(color: p.derrota)),
            if (empates > 0) ...[const TextSpan(text: '-'), TextSpan(text: '$empates', style: TextStyle(color: p.info))],
          ]), style: Estilos.numL(p.texto)),
          'victorias-derrotas${empates > 0 ? '-empates' : ''}',
        ),
        const SizedBox(width: 8),
        metrica(
          Row(children: [
            if (tipoRacha != null) ...[Icon(iconoRacha, size: 18, color: colorRacha), const SizedBox(width: 4)],
            Text(tipoRacha != null ? '$racha' : '—', style: Estilos.numL(p.texto)),
          ]),
          'racha actual',
        ),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        metrica(
          Text(part != null ? '$part %' : '—',
              style: Estilos.numL(part != null ? colorNivel(context, colorParticipacion(part)) : p.texto)),
          'ataques usados',
        ),
        const SizedBox(width: 8),
        metrica(Text('$promedio ★', style: Estilos.numL(p.oro)), 'estrellas por ataque'),
      ]),
      if (grafico.length > 1) ...[
        const SizedBox(height: separacion),
        Tarjeta(titulo: 'Ataques usados por guerra', children: [
          GraficoBarras(
            valores: [
              for (final x in grafico)
                x.$2.ataquesTotales > 0 ? x.$2.ataquesUsados / x.$2.ataquesTotales * 100 : 0,
            ],
            etiquetas: [for (final x in grafico) x.$2.inicio != null ? fecha(x.$2.inicio!) : ''],
            maximo: 100,
            colores: [
              for (final x in grafico)
                colorNivel(
                    context,
                    colorParticipacion(
                        x.$2.ataquesTotales > 0 ? (x.$2.ataquesUsados / x.$2.ataquesTotales * 100).round() : 0)),
            ],
            formato: (v, i) => 'vs ${grafico[i].$2.rival}: ${v.round()} %',
          ),
        ]),
      ],
      const SizedBox(height: separacion),
      Tarjeta(titulo: 'Guerras', children: [
        const Nota('Toca una guerra para ver cada ataque y la defensa de cada uno.'),
        ListaFilas([for (final (i, w) in lista) _FilaGuerra(indice: i, guerra: w)]),
        const Nota('Algunas de las primeras guerras no tienen el marcador del rival.'),
      ]),
    ]);
  }
}

class _FilaGuerra extends StatelessWidget {
  const _FilaGuerra({required this.indice, required this.guerra});
  final int indice;
  final Guerra guerra;

  @override
  Widget build(BuildContext context) {
    final w = guerra, m = w.marcador, p = context.pal;
    final detalle = [
      if (w.inicio != null) fecha(w.inicio!),
      '${w.jugadores.length} contra ${w.jugadores.length}',
      '${w.ataquesUsados}/${w.ataquesTotales} ataques',
      if (m != null) '${pct(m.destruccion)} vs ${pct(m.destruccionRival)}',
    ].join(' · ');
    return InkWell(
      onTap: () => context.push('/guerra/detalle/$indice'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('vs ${w.rival}', style: context.txt.labelLarge),
              Text(detalle, style: context.txt.bodyMedium),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (m != null && m.resultado.isNotEmpty) ...[
              Etiqueta.resultado(m.resultado),
              const SizedBox(height: 4),
              Text('${m.estrellas} ★ ${m.estrellasRival}', style: Estilos.num(p.texto)),
            ] else ...[
              Text('${w.estrellas} ★', style: Estilos.num(p.texto)),
              Text('sin marcador', style: context.txt.labelSmall),
            ],
          ]),
          const SizedBox(width: 4),
          Icon(PhosphorIconsRegular.caretRight, size: 18, color: p.textoSuave),
        ]),
      ),
    );
  }
}

enum _VistaDetalle { ataques, defensa, perdidos }

/// Detalle de una guerra normal terminada: a quién atacó cada uno y cómo le fue defendiendo (detalleGuerra).
class DetalleGuerraPage extends StatefulWidget {
  const DetalleGuerraPage({super.key, required this.indice});
  final int indice;

  @override
  State<DetalleGuerraPage> createState() => _DetalleGuerraPageState();
}

class _DetalleGuerraPageState extends State<DetalleGuerraPage> {
  var _vista = _VistaDetalle.ataques;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!, p = context.pal;
    if (widget.indice < 0 || widget.indice >= d.historialNormal.length) {
      return const PantallaDetalle(titulo: 'Guerra', hijos: [
        Tarjeta(children: [Vacio('Esta guerra ya no está en el historial.')]),
      ]);
    }
    final w = d.historialNormal[widget.indice];
    final m = w.marcador;
    final ganadaNormal = !w.esLiga && m?.resultado == 'victoria';
    bool justificado(JugadorGuerra j) => ganadaNormal && j.usados > 0 && j.usados < j.disponibles;
    bool perdio(JugadorGuerra j) => j.usados < j.disponibles && !justificado(j);
    final sinAtacar = w.jugadores.where((j) => j.usados == 0).length;

    final jugadores = [...w.jugadores]..sort((a, b) => a.pos - b.pos);
    final List<JugadorGuerra> visibles = switch (_vista) {
      _VistaDetalle.ataques => jugadores,
      _VistaDetalle.defensa => [...jugadores]..sort((a, b) =>
          (b.estrellasRecibidas ?? -1) != (a.estrellasRecibidas ?? -1)
              ? (b.estrellasRecibidas ?? -1) - (a.estrellasRecibidas ?? -1)
              : a.pos - b.pos),
      _VistaDetalle.perdidos => jugadores.where(perdio).toList(),
    };

    return PantallaDetalle(
      titulo: 'vs ${w.rival}',
      hijos: [
        Text(
          [
            'Guerra normal',
            if (w.inicio != null) fecha(w.inicio!),
            '${w.jugadores.length} vs ${w.jugadores.length}',
          ].join(' · '),
          style: context.txt.bodyMedium,
        ),
        Tarjeta(children: [
          Row(children: [
            if (m != null && m.resultado.isNotEmpty) Etiqueta.resultado(m.resultado) else const Etiqueta('Sin marcador'),
            const SizedBox(width: 8),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(m != null ? '${m.estrellas} ★ ${m.estrellasRival}' : '${w.estrellas} ★',
                      style: Estilos.numL(p.texto).copyWith(fontSize: 26)),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          FilaMetricas([
            Metrica(valor: m != null ? pct(m.destruccion) : '—', etiqueta: 'destrucción'),
            Metrica(valor: '${w.ataquesUsados}/${w.ataquesTotales}', etiqueta: 'ataques'),
            Metrica(valor: '$sinAtacar', etiqueta: 'sin atacar', color: sinAtacar > 0 ? p.derrota : null),
          ]),
        ]),
        Segmentos(
          opciones: const {
            _VistaDetalle.ataques: 'Ataques',
            _VistaDetalle.defensa: 'Defensa',
            _VistaDetalle.perdidos: 'Perdidos',
          },
          valor: _vista,
          onChanged: (v) => setState(() => _vista = v),
        ),
        if (visibles.isEmpty)
          Tarjeta(children: [
            Vacio('Todos usaron sus ataques.', icono: PhosphorIconsRegular.checkCircle, color: p.victoria),
          ]),
        for (final j in visibles) _TarjetaJugadorDetalle(jugador: j, justificado: justificado(j)),
        Nota('⬆ atacó a un TH más alto · ⬇ a uno más bajo'
            '${ganadaNormal ? '\nSe ganó la guerra: si alguien usó 1 de sus 2 ataques, el que le faltó no se le cuenta.' : ''}'),
      ],
    );
  }
}

class _TarjetaJugadorDetalle extends StatelessWidget {
  const _TarjetaJugadorDetalle({required this.jugador, required this.justificado});
  final JugadorGuerra jugador;
  final bool justificado;

  @override
  Widget build(BuildContext context) {
    final j = jugador, p = context.pal;
    final faltan = j.disponibles - j.usados;
    Widget linea(IconData icono, String texto, [Color? color]) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            Icon(icono, size: 16, color: color ?? p.textoSuave),
            const SizedBox(width: 8),
            Expanded(child: Text(texto, style: context.txt.bodyLarge!.copyWith(color: color))),
          ]),
        );
    String flecha(int? th) => th == null ? '' : th > j.th ? ' ⬆' : th < j.th ? ' ⬇' : '';
    return Tarjeta(children: [
      InkWell(
        onTap: () => abrirPerfil(context, j.tag),
        child: Row(children: [
          AvatarPos('${j.pos}'),
          const SizedBox(width: 12),
          Flexible(child: Text(j.nombre, style: context.txt.labelLarge, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 6),
          InsigniaTH(j.th),
          const Spacer(),
          Text('${j.estrellas} ★', style: Estilos.num(perdidoColor(context))),
        ]),
      ),
      const SizedBox(height: 4),
      if (j.detalle.isEmpty) linea(PhosphorIconsRegular.xCircle, 'No atacó', p.derrota),
      for (final a in j.detalle)
        linea(PhosphorIconsRegular.sword,
            '#${a.posRival ?? '?'} TH${a.thRival ?? '?'}${flecha(a.thRival)} ${estrellasTexto(a.estrellas)} ${pct(a.destruccion)}'),
      if (j.detalle.isNotEmpty && faltan > 0)
        justificado
            ? linea(PhosphorIconsRegular.minus, '$faltan sin usar (se ganó: no cuenta)')
            : linea(PhosphorIconsRegular.minus, '$faltan sin usar', p.derrota),
      if (j.vecesAtacado != null)
        linea(
          PhosphorIconsRegular.shield,
          j.vecesAtacado == 0
              ? 'No lo atacaron'
              : 'Le sacaron ${j.estrellasRecibidas} ★ (${pct(j.destruccionRecibida ?? 0)}) en ${j.vecesAtacado} '
                  '${plural(j.vecesAtacado!, 'ataque')}',
        ),
    ]);
  }

  Color perdidoColor(BuildContext context) =>
      jugador.usados < jugador.disponibles && !justificado ? context.pal.derrota : context.pal.oro;
}
