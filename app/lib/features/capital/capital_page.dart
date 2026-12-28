import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';

/// Pestaña Capital: el fin de semana actual (o el último) y el historial con el gráfico.
class CapitalPage extends StatefulWidget {
  const CapitalPage({super.key});

  @override
  State<CapitalPage> createState() => _CapitalPageState();
}

class _CapitalPageState extends State<CapitalPage> {
  var _vista = 'actual';

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final fines = d.capital;
    final segmentos = Segmentos(
      opciones: const {'actual': 'Actual', 'historial': 'Historial'},
      valor: _vista,
      onChanged: (v) => setState(() => _vista = v),
    );
    if (fines.isEmpty) {
      return PantallaTab(titulo: 'Capital', segmentos: segmentos, hijos: const [
        Tarjeta(children: [Vacio('Todavía no hay asaltos de capital para mostrar.')]),
      ]);
    }
    final f = fines.first;
    return PantallaTab(
      titulo: 'Capital',
      subtitulo: _vista == 'actual'
          ? 'Asaltos del fin de semana · ${_rango(f)}'
          : 'Los últimos ${fines.length} fines de semana',
      segmentos: segmentos,
      hijos: _vista == 'actual' ? _actual(context, d, f) : _historial(context, fines),
    );
  }

  // Actual: el fin de semana más reciente, quiénes no participaron y los aportes a la capital
  List<Widget> _actual(BuildContext context, DatosClan d, FinDeSemana f) {
    final participaron = f.participantes.map((p) => p.tag).toSet();
    final ausentes = d.miembros.where((m) => !participaron.contains(m.tag)).toList()
      ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    final aportan = d.miembros.where((m) => m.aporteCapital > 0).toList()
      ..sort((a, b) => b.aporteCapital - a.aporteCapital);
    return [
      ResumenFinDeSemana(f),
      if (f.enCurso) _faltan(context, f, ausentes.map((m) => m.nombre).toList()),
      RankingFinDeSemana(f, ausentes: ausentes),
      Tarjeta(titulo: 'Aportes a la capital', children: [
        Nota('Solo lo aportado estando en Pollos Hermanos, contado desde el '
            '${d.aportesDesde != null ? fecha(d.aportesDesde!) : 'que empezamos a contarlos'}. '
            'El juego muestra el total de toda la vida del jugador, incluidos sus clanes anteriores.'),
        if (aportan.isEmpty)
          const Vacio('Todavía nadie ha aportado.')
        else
          ListaFilas([
            for (var i = 0; i < aportan.length; i++)
              FilaJugador(
                tag: aportan[i].tag,
                nombre: aportan[i].nombre,
                pos: '${i + 1}',
                derecha: ValorDerecha(miles(aportan[i].aporteCapital), color: context.pal.oro),
              ),
          ]),
      ]),
    ];
  }

  /// Tarjeta ámbar con quién no ha atacado y el recordatorio para el chat.
  Widget _faltan(BuildContext context, FinDeSemana f, List<String> ausentes) {
    final incompletos = f.participantes.where((p) => p.ataques < p.limite).toList();
    final pendientes = incompletos.fold(0, (s, p) => s + p.limite - p.ataques);
    final nombres = [...ausentes, ...incompletos.map((p) => p.nombre)];
    if (nombres.isEmpty) return const SizedBox.shrink();
    final quedan = f.fin != null ? ' ¡Quedan ${duracion(f.fin!.difference(DateTime.now()))}!' : '';
    final texto = '🏰 Faltan ataques en la capital: ${nombres.join(', ')}.$quedan 🐔';
    return Tarjeta(color: context.pal.avisoSuave, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(PhosphorIconsRegular.hourglassMedium, color: context.pal.aviso),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${ausentes.length} no han atacado', style: context.txt.titleMedium!.copyWith(color: context.pal.aviso)),
            if (pendientes > 0)
              Text('A los que ya atacaron les quedan $pendientes ${plural(pendientes, 'ataque')} por usar',
                  style: context.txt.bodyMedium!.copyWith(color: context.pal.texto)),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      BotonesCompartir(texto, etiqueta: 'Copiar recordatorio'),
    ]);
  }

  // Historial: el gráfico de todos los fines de semana y el detalle de uno anterior a elección
  List<Widget> _historial(BuildContext context, List<FinDeSemana> fines) {
    final historia = fines.reversed.toList();
    final oros = historia.map((c) => (c.oro ?? 0).toDouble()).toList();
    final promedio = oros.isEmpty ? 0 : oros.reduce((a, b) => a + b) / oros.length;
    final cada = (historia.length / 6).ceil();
    final ultimo = historia.length - 1;
    final mejor = fines.reduce((a, b) => (b.oro ?? 0) > (a.oro ?? 0) ? b : a);
    ParticipanteCapital? botin;
    FinDeSemana? finBotin;
    for (final c in fines) {
      for (final p in c.participantes) {
        if (botin == null || p.oro > botin.oro) (botin, finBotin) = (p, c);
      }
    }
    final anteriores = fines.skip(1).toList();
    return [
      Tarjeta(
        titulo: 'Oro saqueado por fin de semana',
        accion: Text('prom. ${_corto(promedio)}', style: context.txt.labelSmall),
        children: [
          const Nota('Toca una barra para ver el detalle.'),
          const SizedBox(height: 8),
          GraficoBarras(
            valores: oros,
            etiquetas: [
              for (var i = 0; i < historia.length; i++)
                (i == ultimo || (i % cada == 0 && ultimo - i >= cada)) && historia[i].inicio != null
                    ? fecha(historia[i].inicio!)
                    : '',
            ],
            formato: (v, i) {
              final c = historia[i];
              final ataques = c.ataques ?? c.participantes.fold<int>(0, (s, p) => s + p.ataques);
              return '${miles(v)} de oro\n${c.participantes.length} participantes · $ataques ataques'
                  '${c.inicio != null ? '\nFin de semana del ${fecha(c.inicio!)}' : ''}';
            },
          ),
        ],
      ),
      Row(children: [
        Expanded(child: Tarjeta(children: [Metrica(valor: _corto(mejor.oro ?? 0), etiqueta: 'mejor fin de semana')])),
        const SizedBox(width: 12),
        Expanded(
          child: Tarjeta(children: [
            Metrica(valor: botin != null ? miles(botin.oro) : '—', etiqueta: 'mayor botín'),
            if (botin != null)
              Text('${botin.nombre}${finBotin?.inicio != null ? ' · ${fecha(finBotin!.inicio!)}' : ''}',
                  style: context.txt.labelSmall),
          ]),
        ),
      ]),
      Tarjeta(
        titulo: 'Fines de semana anteriores',
        children: [
          if (anteriores.isEmpty)
            const Vacio('Todavía no hay fines de semana anteriores registrados.')
          else
            ListaFilas([
              for (final c in anteriores)
                FilaLista(
                  titulo: 'Fin de semana del ${c.inicio != null ? fecha(c.inicio!) : '—'}',
                  detalle: '${c.ataques ?? c.participantes.fold<int>(0, (s, p) => s + p.ataques)} ataques'
                      '${c.medallas != null ? ' · ${miles(c.medallas!)} medallas' : ''}',
                  valor: miles(c.oro ?? c.participantes.fold<int>(0, (s, p) => s + p.oro)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => PantallaDetalle(
                      titulo: 'Fin de semana del ${c.inicio != null ? fecha(c.inicio!) : '—'}',
                      hijos: [ResumenFinDeSemana(c), RankingFinDeSemana(c)],
                    ),
                  )),
                ),
            ]),
        ],
      ),
    ];
  }
}

String _rango(FinDeSemana f) =>
    f.inicio != null && f.fin != null ? '${fecha(f.inicio!)} al ${fecha(f.fin!)}' : '';

/// 412300 → "412 mil", 1580000 → "1,58 M".
String _corto(num v) => v >= 1e6 ? '${decimal(v / 1e6, 2)} M' : v >= 1000 ? '${(v / 1000).round()} mil' : miles(v);

/// Resumen de un fin de semana de asaltos.
class ResumenFinDeSemana extends StatelessWidget {
  const ResumenFinDeSemana(this.f, {super.key});
  final FinDeSemana f;

  @override
  Widget build(BuildContext context) {
    final part = f.participantes;
    final oro = f.oro ?? part.fold<int>(0, (s, p) => s + p.oro);
    final ataques = f.ataques ?? part.fold<int>(0, (s, p) => s + p.ataques);
    final sinMedallas = f.enCurso && (f.medallas ?? 0) == 0;
    return Tarjeta(children: [
      Row(children: [
        f.enCurso ? Etiqueta.estado('En curso') : Etiqueta(f.estado.isEmpty ? 'Terminado' : f.estado),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            f.enCurso && f.fin != null ? 'Termina en ${duracion(f.fin!.difference(DateTime.now()))}' : _rango(f),
            textAlign: TextAlign.end,
            style: context.txt.bodyMedium,
          ),
        ),
      ]),
      const SizedBox(height: 16),
      Text('ORO SAQUEADO', style: Estilos.over(context.pal.textoSuave)),
      Row(children: [
        Icon(PhosphorIconsRegular.coins, size: 32, color: context.pal.oro),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(miles(oro), style: Estilos.hero(context.pal.texto)),
          ),
        ),
      ]),
      const SizedBox(height: 16),
      FilaMetricas([
        Metrica(valor: '$ataques', etiqueta: 'ataques'),
        Metrica(valor: '${part.length}', etiqueta: 'participantes'),
        if (f.distritos != null) Metrica(valor: '${f.distritos}', etiqueta: 'distritos'),
      ]),
      if (f.distritos != null) ...[
        const SizedBox(height: 12),
        FilaMetricas([
          Metrica(valor: '${f.raids ?? 0}', etiqueta: 'capitales completas'),
          Metrica(
            valor: sinMedallas ? '—' : miles(f.medallas ?? 0),
            etiqueta: 'medallas por jugador${sinMedallas ? ' (al terminar)' : ''}',
            color: context.pal.oro,
          ),
        ]),
      ],
    ]);
  }
}

/// Ranking de un fin de semana por oro saqueado; [ausentes] solo se muestra en el fin de semana actual.
class RankingFinDeSemana extends StatelessWidget {
  const RankingFinDeSemana(this.f, {super.key, this.ausentes = const []});
  final FinDeSemana f;
  final List<Miembro> ausentes;

  @override
  Widget build(BuildContext context) {
    final part = [...f.participantes]..sort((a, b) => b.oro - a.oro);
    return Tarjeta(titulo: 'Participantes', children: [
      const Nota('Por oro de capital saqueado.'),
      if (part.isEmpty)
        const Vacio('Nadie ha atacado todavía.')
      else
        ListaFilas([
          for (var i = 0; i < part.length; i++) _fila(context, part[i], i),
        ]),
      if (ausentes.isNotEmpty)
        Desplegable(
          titulo: 'No participaron (${ausentes.length} de los miembros actuales)',
          children: [
            ListaFilas([
              for (final m in ausentes)
                FilaJugador(tag: m.tag, nombre: m.nombre, th: m.th, detalle: m.rol, derecha: const ValorDerecha('—')),
            ]),
          ],
        ),
    ]);
  }

  Widget _fila(BuildContext context, ParticipanteCapital p, int i) {
    final incompleto = p.ataques < p.limite;
    final color = p.ataques == 0
        ? context.pal.derrota
        : incompleto
            ? context.pal.aviso
            : context.pal.victoria;
    return FilaJugador(
      tag: p.tag,
      nombre: p.nombre,
      pos: '${i + 1}',
      detalle: '${p.ataques}/${p.limite} ataques'
          '${p.ataques > 0 ? ' · ${miles((p.oro / p.ataques).round())} por ataque' : ''}',
      detalleColor: incompleto ? context.pal.aviso : null,
      extra: [
        const SizedBox(height: 6),
        BarraProgreso(p.limite > 0 ? p.ataques / p.limite : 0, color: color, alto: 6),
      ],
      derecha: ValorDerecha(miles(p.oro), color: context.pal.oro),
    );
  }
}
