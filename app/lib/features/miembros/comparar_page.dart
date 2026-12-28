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

/// Un punto de comparación. mejor: 'alto' o 'bajo' (cuál gana), o null si es solo informativo.
class _Dato {
  _Dato(this.valor, this.texto, this.mejor);
  final num? valor;
  final String texto;
  final String? mejor;
}

List<(String, _Dato)> _datosComparacion(DatosClan d, Miembro m) {
  final x = ResumenMiembro(m, d);
  final h = (d.historial[m.tag] ?? const <RegistroJugador>[]).where((w) => w.terminada).toList();
  final s = Estadisticas(h);
  final def = h.where((w) => w.vecesAtacado != null).toList();
  final pctTres = def.isEmpty ? null : (def.where((w) => w.estrellasRecibidas == 3).length / def.length * 100).round();
  final jugados = d.capital
      .where((c) => c.estado == 'Terminado' && c.participantes.isNotEmpty)
      .map((c) => c.participantes.where((p) => p.tag == m.tag).firstOrNull)
      .whereType<ParticipanteCapital>()
      .toList();
  final oro = jugados.isEmpty ? null : (jugados.fold(0, (a, p) => a + p.oro) / jugados.length).round();
  final registro = inicioRegistro(d);
  final semanas = semanasRecientes(ReglasColider.semanasVer)
      .where((sm) => !sm.enCurso)
      .map((sm) => semanaJugador(d, m, sm, registro))
      .where((r) => r.ok != null)
      .toList();
  final cumplidas = semanas.where((r) => r.ok!).length;
  final pct = x.participacionPct;
  final des = desarrolloTotal(m);
  final estrellas = d.estrellasClan[m.tag] ?? 0;
  final sinAct = actividadSinDatos(m);
  return [
    ('Ayuntamiento', _Dato(null, 'TH${m.th}', null)),
    ('Rol', _Dato(null, m.rol, null)),
    // Se compara por nivel (activo / poco activo / inactivo), no por día exacto
    (
      'Actividad',
      _Dato(
        sinAct ? null : (m.dias! >= 7 ? 2 : m.dias! >= 3 ? 1 : 0),
        sinAct ? 'sin datos' : (m.dias! < 3 ? 'activo' : '${diasTxt(m)} días sin actividad'),
        'bajo',
      )
    ),
    ('Participación (guerras y liga)', _Dato(pct, pct == null ? '—' : '$pct %', 'alto')),
    ('Guerras jugadas', _Dato(s.guerras, '${s.guerras}', 'alto')),
    ('Ataques perdidos', _Dato(s.guerras > 0 ? s.perdidos : null, s.guerras > 0 ? '${s.perdidos}' : '—', 'bajo')),
    (
      'Estrellas por ataque',
      _Dato(s.promedio == null ? null : double.parse(s.promedio!.toStringAsFixed(1)),
          s.promedio == null ? '—' : '${decimal(s.promedio!)}★', 'alto')
    ),
    ('Estrellas en Pollos Hermanos', _Dato(estrellas, '$estrellas★', 'alto')),
    ('Defensa: guerras con 3★ en contra', _Dato(pctTres, pctTres == null ? '—' : '$pctTres %', 'bajo')),
    (
      'Semanas cumplidas (últimas ${ReglasColider.semanasVer})',
      _Dato(semanas.isEmpty ? null : cumplidas, semanas.isEmpty ? '—' : '$cumplidas de ${semanas.length}', 'alto')
    ),
    ('Capital: oro por fin de semana', _Dato(oro, oro == null ? '—' : miles(oro), 'alto')),
    ('Desarrollo para su TH', _Dato(des, des == null ? '—' : '$des %', 'alto')),
    ('Héroes para su TH', _Dato(x.heroes, x.heroes == null ? '—' : '${x.heroes} %', 'alto')),
    (
      'Ranked',
      _Dato(m.ranked == null ? null : m.ranked!.id * 100000 + m.trofeos,
          m.ranked == null ? '—' : nombreLiga(m.ranked!.nombre), 'alto')
    ),
    ('Donadas (temporada)', _Dato(m.donadas, miles(m.donadas), 'alto')),
    (
      'En el clan desde',
      _Dato(
        null,
        m.primeraVez == null
            ? '—'
            : estabaDesdeInicio(d, m)
                ? 'antes del ${registro != null ? fecha(registro) : '—'}'
                : fecha(m.primeraVez!),
        null,
      )
    ),
  ];
}

/// Dos jugadores lado a lado; en verde, el que va mejor en cada punto.
class CompararPage extends StatefulWidget {
  const CompararPage({super.key, required this.a, required this.b});
  final String? a, b;

  @override
  State<CompararPage> createState() => _CompararPageState();
}

class _CompararPageState extends State<CompararPage> {
  late String? a = widget.a, b = widget.b;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final lista = [...d.miembros]..sort((x, y) => x.nombre.toLowerCase().compareTo(y.nombre.toLowerCase()));
    final ma = a == null ? null : d.miembro(a!), mb = b == null ? null : d.miembro(b!);

    Widget selector(String? valor, ValueChanged<String?> cambiar) => DropdownButtonFormField<String>(
          initialValue: lista.any((m) => m.tag == valor) ? valor : null,
          isExpanded: true,
          hint: const Text('Elige un jugador…'),
          items: [
            for (final m in lista) DropdownMenuItem(value: m.tag, child: Text('${m.nombre} · TH${m.th}', overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => cambiar(v)),
        );

    return PantallaDetalle(titulo: 'Comparar', hijos: [
      const Nota('Elige dos jugadores para verlos lado a lado. En verde, el que va mejor en cada punto.'),
      Row(children: [
        Expanded(child: selector(a, (v) => a = v)),
        const SizedBox(width: 12),
        Expanded(child: selector(b, (v) => b = v)),
      ]),
      if (ma != null && mb != null && ma != mb)
        _Tabla(d: d, a: ma, b: mb)
      else
        Tarjeta(children: [
          Vacio(
            ma != null && ma == mb ? 'Elige dos jugadores distintos.' : 'Elige a los dos jugadores.',
            icono: PhosphorIconsRegular.scales,
          ),
        ]),
    ]);
  }
}

class _Tabla extends StatelessWidget {
  const _Tabla({required this.d, required this.a, required this.b});
  final DatosClan d;
  final Miembro a, b;

  @override
  Widget build(BuildContext context) {
    final da = _datosComparacion(d, a), db = _datosComparacion(d, b);
    var puntosA = 0, puntosB = 0;
    final filas = <Widget>[];
    for (var i = 0; i < da.length; i++) {
      final (titulo, x) = da[i];
      final y = db[i].$2;
      var ganaA = false, ganaB = false;
      if (x.mejor != null && x.valor != null && y.valor != null && x.valor != y.valor) {
        ganaA = x.mejor == 'alto' ? x.valor! > y.valor! : x.valor! < y.valor!;
        ganaB = !ganaA;
        ganaA ? puntosA++ : puntosB++;
      }
      filas.add(_fila(context, titulo, x.texto, y.texto, ganaA, ganaB));
    }
    filas.add(_fila(context, 'Puntos en que va mejor', '$puntosA', '$puntosB', puntosA > puntosB, puntosB > puntosA,
        negrita: true));

    return Tarjeta(children: [
      Row(children: [
        Expanded(child: _jugador(context, a)),
        Text('vs', style: context.txt.titleMedium!.copyWith(color: context.pal.textoSuave)),
        Expanded(child: _jugador(context, b)),
      ]),
      const SizedBox(height: 12),
      ListaFilas(filas),
    ]);
  }

  Widget _jugador(BuildContext context, Miembro m) => InkWell(
        onTap: () => abrirPerfil(context, m.tag),
        child: Column(children: [
          AvatarPos(iniciales(m.nombre)),
          const SizedBox(height: 4),
          Text(m.nombre, style: context.txt.labelLarge, textAlign: TextAlign.center),
        ]),
      );

  Widget _fila(BuildContext context, String titulo, String va, String vb, bool ganaA, bool ganaB,
      {bool negrita = false}) {
    TextStyle estilo(bool gana) => Estilos.num(gana ? context.pal.victoria : context.pal.texto)
        .copyWith(fontWeight: gana || negrita ? FontWeight.w600 : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Expanded(flex: 3, child: Text(va, style: estilo(ganaA))),
        Expanded(
          flex: 4,
          child: Text(titulo,
              textAlign: TextAlign.center,
              style: negrita ? context.txt.labelMedium : context.txt.bodyMedium),
        ),
        Expanded(flex: 3, child: Text(vb, textAlign: TextAlign.end, style: estilo(ganaB))),
      ]),
    );
  }
}
