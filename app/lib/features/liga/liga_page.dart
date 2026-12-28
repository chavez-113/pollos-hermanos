import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/logica.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import 'recomendacion_liga.dart';

enum _Vista { actual, historial, alineacion }

/// "2026-12-01" → "diciembre de 2026".
String nombreTemporada(String t) => RegExp(r'^\d{4}-\d{2}').hasMatch(t) ? nombreMes(t.substring(0, 7)) : t;

void abrirRonda(BuildContext context, String temporada, int i) =>
    context.push('/liga/ronda/${Uri.encodeComponent(temporada)}/$i');

/// Resultado de una ronda: ícono, color y texto.
(IconData, Nivel, String)? infoResultado(String resultado) => switch (resultado) {
      'victoria' => (PhosphorIconsRegular.trophy, Nivel.verde, 'Victoria'),
      'derrota' => (PhosphorIconsRegular.skull, Nivel.rojo, 'Derrota'),
      'empate' => (PhosphorIconsRegular.handshake, Nivel.amarillo, 'Empate'),
      _ => null,
    };

class LigaPage extends StatefulWidget {
  const LigaPage({super.key});
  @override
  State<LigaPage> createState() => _LigaPageState();
}

class _LigaPageState extends State<LigaPage> {
  var _vista = _Vista.actual;
  String? _temporadaHistorial;
  int? _tamano;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final L = d.liga;
    final subtitulo = switch (_vista) {
      _Vista.alineacion => 'Alineación sugerida para la próxima liga',
      _ => [
          if (L != null) 'Temporada ${nombreTemporada(L.temporada)}',
          if (d.clan.ligaGuerra != null) d.clan.ligaGuerra!,
        ].join(' · '),
    };
    return PantallaTab(
      titulo: 'Liga',
      subtitulo: subtitulo.isEmpty ? null : subtitulo,
      segmentos: Segmentos(
        opciones: const {_Vista.actual: 'Actual', _Vista.historial: 'Historial', _Vista.alineacion: 'Alineación'},
        valor: _vista,
        onChanged: (v) => setState(() => _vista = v),
      ),
      hijos: [
        if (_vista != _Vista.historial) _ProximaLiga(liga: L),
        ...switch (_vista) {
          _Vista.actual => _ligaActual(context, d),
          _Vista.historial => _historial(context, d),
          _Vista.alineacion => _alineacion(context, d),
        },
      ],
    );
  }

  // ─── Liga actual ───
  List<Widget> _ligaActual(BuildContext context, DatosClan d) {
    final L = d.liga;
    if (L == null) {
      return [const Tarjeta(children: [Vacio('Todavía no hay ligas registradas.', icono: PhosphorIconsRegular.trophy)])];
    }
    // Resultados y tabla del grupo (los calcula el servidor con todas las guerras del grupo)
    final E = d.ligaEstado != null && d.ligaEstado!.temporada == L.temporada ? d.ligaEstado : null;
    ResultadoRondaLiga? resultadoDe(int i) => E?.rondas.where((r) => r.ronda == i).firstOrNull;
    final perdidosTotal = L.tabla.fold(0, (s, t) => s + t.perdidos);
    final terminadas = E?.rondas.where((r) => r.resultado.isNotEmpty).toList() ?? const [];
    int cuenta(String r) => terminadas.where((x) => x.resultado == r).length;
    final posicion = E == null ? 0 : E.tabla.indexWhere((t) => t.tag == d.clanTag) + 1;
    final p = context.pal;

    // Ronda en curso: cuánto le queda (las guerras activas traen la hora de fin)
    final enCurso = d.activas.where((w) => w.esLiga && w.enCurso && w.temporada == L.temporada).firstOrNull;

    final resumen = Tarjeta(children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('VAMOS', style: Estilos.over(p.textoSuave)),
            if (posicion > 0)
              Text.rich(TextSpan(children: [
                TextSpan(text: '$posicion.°', style: Estilos.hero(p.oro)),
                TextSpan(text: '  de ${E!.tabla.length}', style: context.txt.titleMedium),
              ]))
            else
              Text('Temporada ${nombreTemporada(L.temporada)}', style: context.txt.titleLarge),
            if (E != null)
              Text(
                [
                  '${cuenta('victoria')} ${plural(cuenta('victoria'), 'victoria')}',
                  if (cuenta('empate') > 0) '${cuenta('empate')} ${plural(cuenta('empate'), 'empate')}',
                  '${cuenta('derrota')} ${plural(cuenta('derrota'), 'derrota')}',
                ].join(' · '),
                style: context.txt.bodyMedium,
              ),
          ]),
        ),
        Icon(PhosphorIconsDuotone.trophy, size: 56, color: p.oro),
      ]),
      const SizedBox(height: 16),
      // Cada ronda ocupa la misma parte del ancho: con 7 rondas y marcadores largos no se desborda
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < L.rondas.length; i++)
          Expanded(child: _CirculoRonda(ronda: L.rondas[i], res: resultadoDe(i), i: i, temporada: L.temporada)),
      ]),
      if (enCurso != null && enCurso.fin != null) ...[
        const SizedBox(height: 12),
        Row(children: [
          Icon(PhosphorIconsRegular.sword, size: 16, color: p.aviso),
          const SizedBox(width: 6),
          Expanded(
            child: CuentaRegresiva(
              destino: enCurso.fin!,
              texto: 'Ronda en curso vs ${enCurso.rival} · quedan',
              estilo: context.txt.labelMedium!.copyWith(color: p.aviso),
            ),
          ),
        ]),
      ],
      const SizedBox(height: 16),
      FilaMetricas([
        Metrica(valor: '${L.rondas.fold(0, (s, r) => s + r.estrellas)}★', etiqueta: 'estrellas', color: p.oro),
        Metrica(
          valor: '$perdidosTotal',
          etiqueta: 'ataques perdidos',
          color: perdidosTotal > 0 ? p.derrota : p.victoria,
        ),
      ]),
    ]);

    return [
      resumen,
      if (E != null)
        Tarjeta(titulo: 'Rondas', children: [
          const Nota('Toca una ronda para ver cada ataque.'),
          ListaFilas([
            for (var i = 0; i < L.rondas.length; i++)
              if (resultadoDe(i) != null) _FilaRonda(ronda: L.rondas[i], res: resultadoDe(i)!, i: i, temporada: L.temporada),
          ]),
        ]),
      if (E != null) ...[
        const TituloSeccion('Tabla del grupo'),
        Tarjeta(children: [
          const Nota('Como en el juego: estrellas + 10 por cada victoria; si empatan, gana el de más destrucción.'),
          for (var i = 0; i < E.tabla.length; i++) _FilaGrupo(t: E.tabla[i], pos: i + 1, nuestro: E.tabla[i].tag == d.clanTag),
        ]),
      ],
      RankingLiga(tabla: L.tabla),
    ];
  }

  // ─── Historial ───
  List<Widget> _historial(BuildContext context, DatosClan d) {
    final temporadas = d.temporadasLiga;
    if (temporadas.isEmpty) {
      return [const Tarjeta(children: [Vacio('Todavía no hay ligas registradas.', icono: PhosphorIconsRegular.trophy)])];
    }
    if (!temporadas.any((t) => t.temporada == _temporadaHistorial)) _temporadaHistorial = temporadas.first.temporada;
    final T = temporadas.firstWhere((t) => t.temporada == _temporadaHistorial);
    final actual = d.liga?.temporada;
    final p = context.pal;

    return [
      if (d.ligasHistorial.isNotEmpty)
        Tarjeta(titulo: 'Ligas', children: [
          const Nota('Cada temporada de liga registrada.'),
          ListaFilas([for (final t in d.ligasHistorial) _FilaTemporada(t: t, actual: t.temporada == actual)]),
        ]),
      Tarjeta(titulo: 'Ver una temporada', children: [
        DropdownButtonFormField<String>(
          initialValue: _temporadaHistorial,
          isExpanded: true,
          items: [
            for (final t in temporadas)
              DropdownMenuItem(
                value: t.temporada,
                child: Text('Temporada ${nombreTemporada(t.temporada)}${t.temporada == actual ? ' (actual)' : ''}'),
              ),
          ],
          onChanged: (v) => setState(() => _temporadaHistorial = v),
        ),
      ]),
      Tarjeta(titulo: 'Rondas', children: [
        const Nota('Toca una ronda para ver cada ataque y la defensa de cada uno.'),
        ListaFilas([
          for (var i = 0; i < T.rondas.length; i++)
            Builder(builder: (context) {
              final w = T.rondas[i], m = w.marcador, info = m == null ? null : infoResultado(m.resultado);
              final derecha = w.enPreparacion
                  ? Etiqueta.estado(w.estado)
                  : info != null
                      ? ValorDerecha('${m!.estrellas}★ a ${m.estrellasRival}★', detalle: info.$3, color: colorNivel(context, info.$2))
                      : ValorDerecha('${w.estrellas}★', detalle: w.enCurso ? 'En curso' : 'sin marcador', color: p.textoSuave);
              return FilaJugador(
                tag: '',
                pos: 'R${i + 1}',
                nombre: 'vs ${w.rival}',
                detalle: [
                  if (w.inicio != null) fecha(w.inicio!),
                  '${w.ataquesUsados}/${w.jugadores.length} ataques',
                  if (m != null) '${pct(m.destruccion)} vs ${pct(m.destruccionRival)}',
                ].join(' · '),
                derecha: derecha,
                onTap: () => abrirRonda(context, T.temporada, i),
              );
            }),
        ]),
      ]),
      RankingLiga(tabla: T.tabla),
    ];
  }

  // ─── Alineación sugerida para la próxima liga ───
  // Cada miembro se evalúa en ataques (participación en guerras y liga registradas) y actividad:
  // 2 verdes → dentro · algún rojo sin verdes → fuera · el resto → evaluar.
  // Entran primero los "dentro" de mayor TH; si faltan, los "evaluar" con mejor participación.
  List<Widget> _alineacion(BuildContext context, DatosClan d) {
    final ultima = d.liga?.rondas.firstOrNull;
    final tamano = _tamano ??= ultima != null && ultima.total > 15 ? 30 : 15;
    final todos = d.miembros.map((m) => _Evaluado(ResumenMiembro(m, d))).toList();
    int porFuerza(_Evaluado a, _Evaluado b) {
      final t = b.m.th - a.m.th;
      return t != 0 ? t : (b.p ?? 0) - (a.p ?? 0);
    }

    int porRegistro(_Evaluado a, _Evaluado b) {
      final r = (b.p ?? 50) - (a.p ?? 50);
      return r != 0 ? r : b.m.th - a.m.th;
    }

    final dentro = todos.where((e) => e.veredicto == Nivel.verde).toList()..sort(porFuerza);
    final evaluarL = todos.where((e) => e.veredicto == Nivel.amarillo).toList()..sort(porRegistro);
    final candidatos = [...dentro, ...evaluarL];
    final elegidos = candidatos.take(tamano).toList()..sort(porFuerza);
    final suplentes = candidatos.where((e) => !elegidos.contains(e)).toList();
    final fuera = todos.where((e) => e.veredicto == Nivel.rojo).toList()..sort(porRegistro);

    Widget fila(_Evaluado e, [int? i]) => FilaJugador(
          tag: e.m.tag,
          nombre: e.m.nombre,
          th: e.m.th,
          pos: i == null ? null : '${i + 1}',
          extra: [
            Wrap(spacing: 10, runSpacing: 2, children: [
              CriterioTexto(e.ataques),
              CriterioTexto(e.actividad),
              if (e.m.preferencia == 'Fuera') CriterioTexto(criterioPreferencia(e.m)),
            ]),
            if (esSecundaria(d, e.m.tag))
              Text(textoMulticuenta(d, e.m.tag), style: context.txt.bodyMedium!.copyWith(color: context.pal.oro)),
          ],
          derecha: Icon(PhosphorIconsFill.circle, size: 14, color: colorNivel(context, e.veredicto)),
        );

    final ths = <int, int>{};
    for (final e in elegidos) {
      ths[e.m.th] = (ths[e.m.th] ?? 0) + 1;
    }
    final thsOrden = ths.keys.toList()..sort((a, b) => b - a);
    final texto = [
      '🏆 Alineación sugerida para la liga (${elegidos.length})',
      for (var i = 0; i < elegidos.length; i++) '${i + 1}. ${elegidos[i].m.nombre} (TH${elegidos[i].m.th})',
    ].join('\n');
    final p = context.pal;

    return [
      Tarjeta(titulo: 'Alineación sugerida', children: [
        const Nota('Una propuesta para la próxima liga según cómo atacó cada uno en las guerras y ligas anteriores y su '
            'actividad. Verde: ataques y actividad al día · amarillo: a revisar · rojo: no recomendado. '
            'Entre los verdes, primero los de TH más alto.'),
        const SizedBox(height: 8),
        Segmentos(
          opciones: const {15: '15 jugadores', 30: '30 jugadores'},
          valor: tamano,
          onChanged: (v) => setState(() => _tamano = v),
        ),
        const SizedBox(height: 16),
        FilaMetricas([
          Metrica(valor: '${elegidos.where((e) => e.veredicto == Nivel.verde).length}', etiqueta: 'al día', color: p.victoria),
          Metrica(valor: '${elegidos.where((e) => e.veredicto == Nivel.amarillo).length}', etiqueta: 'a revisar', color: p.aviso),
          Metrica(
            valor: elegidos.isEmpty
                ? '—'
                : 'TH${decimal(elegidos.fold(0, (s, e) => s + e.m.th) / elegidos.length)}',
            etiqueta: 'promedio',
          ),
        ]),
        const SizedBox(height: 8),
        Nota('Por TH: ${thsOrden.map((th) => 'TH$th ×${ths[th]}').join(' · ')}'),
        if (elegidos.length < tamano)
          Nota('Solo hay ${elegidos.length} jugadores en verde o amarillo para $tamano cupos.', color: p.aviso),
        ListaFilas([for (var i = 0; i < elegidos.length; i++) fila(elegidos[i], i)]),
        const SizedBox(height: 12),
        BotonesCompartir(texto, etiqueta: 'Copiar alineación'),
      ]),
      Tarjeta(children: [
        Desplegable(titulo: 'Suplentes (${suplentes.length})', children: [
          const Nota('Quedaron fuera por cupo. Ordenados por cómo atacaron.'),
          if (suplentes.isEmpty) const Vacio('Nadie.') else ListaFilas([for (final e in suplentes) fila(e)]),
        ]),
        const Divider(),
        Desplegable(titulo: 'No recomendados (${fuera.length})', children: [
          const Nota('Pocos ataques usados o muchos días sin actividad.'),
          if (fuera.isEmpty) const Vacio('Nadie.') else ListaFilas([for (final e in fuera) fila(e)]),
        ]),
      ]),
    ];
  }
}

/// Un miembro evaluado para la alineación sugerida.
class _Evaluado {
  _Evaluado(ResumenMiembro x)
      : m = x.m,
        p = x.participacionPct,
        ataques = x.participacionPct == null
            ? const Criterio(Nivel.amarillo, PhosphorIconsRegular.circle, 'sin guerras aún')
            : Criterio(colorParticipacion(x.participacionPct!), PhosphorIconsRegular.sword,
                '${x.participacionPct}% de ataques usados'),
        actividad = criterioActividad(x.m, minuscula: true) {
    veredicto = veredictoDe([ataques.nivel, actividad.nivel]);
  }
  final Miembro m;
  final int? p;
  final Criterio ataques, actividad;
  late final Nivel veredicto;
}

// ─── Cuenta regresiva para la liga ───
// La liga empieza el 1 de cada mes con dos días de inscripción; luego vienen 7 rondas, una por día.
// Si la liga de este mes todavía se está jugando, se muestra eso en vez de la cuenta regresiva.
class _ProximaLiga extends StatelessWidget {
  const _ProximaLiga({required this.liga});
  final Liga? liga;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ahora = DateTime.now();
    final mesActual = claveMes(ahora);
    final deEsteMes = liga != null && liga!.temporada.startsWith(mesActual);
    final mesNombre = nombreMes(mesActual).split(' ').first;

    Widget aviso(IconData icono, Color color, Color fondo, String titulo, Widget detalle, {String? nota}) => Tarjeta(
          color: fondo,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icono, size: 24, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(titulo, style: context.txt.labelLarge!.copyWith(color: color)),
                  detalle,
                  if (nota != null) Nota(nota),
                ]),
              ),
            ]),
          ],
        );

    if (deEsteMes && liga!.rondas.any((r) => r.estado != EstadoGuerra.terminada)) {
      final jugadas = liga!.rondas.where((r) => r.estado == EstadoGuerra.terminada).length;
      return aviso(PhosphorIconsDuotone.trophy, p.victoria, p.victoriaSuave, '¡La liga de $mesNombre se está jugando!',
          Text('$jugadas de 7 rondas terminadas', style: context.txt.bodyMedium));
    }
    // Días 1 y 2 sin liga registrada todavía: la inscripción está abierta
    if (!deEsteMes && ahora.day <= 2) {
      return aviso(PhosphorIconsDuotone.pencilSimple, p.aviso, p.avisoSuave, '¡La inscripción para la liga está abierta!',
          CuentaRegresiva(destino: DateTime(ahora.year, ahora.month, 3), texto: 'Cierra en aprox.', estilo: context.txt.bodyMedium));
    }
    final proxima = DateTime(ahora.year, ahora.month + 1, 1);
    final mes = nombreMes(claveMes(proxima)).split(' ').first;
    return aviso(
      PhosphorIconsDuotone.calendarBlank,
      p.info,
      p.infoSuave,
      'Próxima liga: 1 de $mes',
      CuentaRegresiva(destino: proxima, texto: 'La inscripción abre en', estilo: context.txt.bodyMedium),
      nota: 'La hora exacta la define el juego y puede variar unas horas.',
    );
  }
}

/// Texto "`texto` 2 d 5 h" que se actualiza cada 30 segundos.
class CuentaRegresiva extends StatefulWidget {
  const CuentaRegresiva({super.key, required this.destino, required this.texto, this.estilo});
  final DateTime destino;
  final String texto;
  final TextStyle? estilo;
  @override
  State<CuentaRegresiva> createState() => _CuentaRegresivaState();
}

class _CuentaRegresivaState extends State<CuentaRegresiva> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Text('${widget.texto} ${duracion(widget.destino.difference(DateTime.now()))}', style: widget.estilo);
}

/// Círculo de una ronda en la tarjeta de resumen: V / D / E, en curso o preparación.
class _CirculoRonda extends StatelessWidget {
  const _CirculoRonda({required this.ronda, required this.res, required this.i, required this.temporada});
  final RondaLiga ronda;
  final ResultadoRondaLiga? res;
  final int i;
  final String temporada;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final resultado = res?.resultado ?? '';
    final (Color fondo, Color color, Widget dentro) = switch (ronda.estado) {
      EstadoGuerra.preparacion => (p.infoSuave, p.info, Icon(PhosphorIconsRegular.clock, size: 16, color: p.info)),
      EstadoGuerra.enCurso => (p.avisoSuave, p.aviso, Icon(PhosphorIconsRegular.sword, size: 16, color: p.aviso)),
      _ => switch (resultado) {
          'victoria' => (p.victoria, p.sobreOro, Text('V', style: context.txt.labelMedium!.copyWith(color: p.sobreOro))),
          'derrota' => (p.derrota, p.sobreOro, Text('D', style: context.txt.labelMedium!.copyWith(color: p.sobreOro))),
          'empate' => (p.info, p.sobreOro, Text('E', style: context.txt.labelMedium!.copyWith(color: p.sobreOro))),
          _ => (p.oroSuave, p.sobreOroSuave, Icon(PhosphorIconsRegular.check, size: 16, color: p.sobreOroSuave)),
        },
    };
    final marcador = ronda.estado == EstadoGuerra.preparacion
        ? '—'
        : res != null
            ? '${res!.estrellas}-${res!.estrellasRival}'
            : '${ronda.estrellas}★';
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => abrirRonda(context, temporada, i),
      child: Column(children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: fondo, shape: BoxShape.circle),
          child: dentro,
        ),
        const SizedBox(height: 4),
        Text('R${i + 1}', style: context.txt.labelSmall!.copyWith(color: color == p.sobreOro ? p.textoSuave : color)),
        Text(marcador, style: context.txt.labelSmall!.copyWith(fontSize: 10)),
      ]),
    );
  }
}

/// Una ronda de la liga actual con su resultado.
class _FilaRonda extends StatelessWidget {
  const _FilaRonda({required this.ronda, required this.res, required this.i, required this.temporada});
  final RondaLiga ronda;
  final ResultadoRondaLiga res;
  final int i;
  final String temporada;

  @override
  Widget build(BuildContext context) {
    final info = infoResultado(res.resultado);
    final prep = ronda.estado == EstadoGuerra.preparacion;
    return FilaJugador(
      tag: '',
      pos: 'R${i + 1}',
      nombre: 'vs ${res.rival}',
      detalle: prep
          ? '${res.tamano} contra ${res.tamano}'
          : '${res.ataques}/${res.tamano} ataques · ${pct(res.destruccion)} vs ${pct(res.destruccionRival)}',
      derecha: prep
          ? Etiqueta.estado(ronda.estado)
          : ValorDerecha(
              '${res.estrellas}★ a ${res.estrellasRival}★',
              detalle: info?.$3 ?? 'En curso',
              color: info == null ? context.pal.aviso : colorNivel(context, info.$2),
            ),
      onTap: () => abrirRonda(context, temporada, i),
    );
  }
}

/// Fila de la tabla del grupo; la del clan va resaltada.
class _FilaGrupo extends StatelessWidget {
  const _FilaGrupo({required this.t, required this.pos, required this.nuestro});
  final FilaGrupoLiga t;
  final int pos;
  final bool nuestro;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(color: nuestro ? p.oroSuave : null, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        SizedBox(width: 24, child: Text('$pos', style: Estilos.num(nuestro ? p.sobreOroSuave : p.textoSuave))),
        if (t.insignia != null && t.insignia!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Image.network(t.insignia!, width: 24, height: 24,
                errorBuilder: (_, _, _) => Icon(PhosphorIconsRegular.shield, size: 20, color: p.oro)),
          )
        else
          Padding(padding: const EdgeInsets.only(right: 8), child: Icon(PhosphorIconsRegular.shield, size: 20, color: p.oro)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.nombre, style: context.txt.labelLarge!.copyWith(color: nuestro ? p.sobreOroSuave : null)),
            Text.rich(
              TextSpan(style: context.txt.bodyMedium, children: [
                TextSpan(text: '${t.victorias}V', style: TextStyle(color: p.victoria)),
                const TextSpan(text: ' · '),
                TextSpan(text: '${t.derrotas}D', style: TextStyle(color: p.derrota)),
                if (t.empates > 0) TextSpan(text: ' · ${t.empates}E'),
                TextSpan(text: ' · ${pct(t.destruccion)}'),
              ]),
            ),
          ]),
        ),
        Text('${t.estrellas}★', style: Estilos.numL(nuestro ? p.sobreOroSuave : p.texto)),
      ]),
    );
  }
}

/// Resumen de una temporada en el historial de ligas.
class _FilaTemporada extends StatelessWidget {
  const _FilaTemporada({required this.t, required this.actual});
  final ResumenTemporadaLiga t;
  final bool actual;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final part = t.disponibles > 0 ? (t.usados / t.disponibles * 100).round() : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(nombreTemporada(t.temporada), style: context.txt.labelLarge),
              if (actual) const Etiqueta('actual', tipo: TipoEtiqueta.enCurso),
            ]),
            Text.rich(
              TextSpan(style: context.txt.bodyMedium, children: [
                if (t.liga.isNotEmpty) TextSpan(text: '${t.liga} · '),
                if (t.victorias != null) ...[
                  TextSpan(text: '${t.victorias}V', style: TextStyle(color: p.victoria)),
                  const TextSpan(text: ' · '),
                  TextSpan(text: '${t.derrotas}D', style: TextStyle(color: p.derrota)),
                  if ((t.empates ?? 0) > 0) TextSpan(text: ' · ${t.empates}E'),
                  const TextSpan(text: ' · '),
                ],
                TextSpan(text: '${t.rondas} rondas · ${t.estrellas}★'),
                if (part != null)
                  TextSpan(
                    text: ' · $part% ataques usados',
                    style: TextStyle(color: colorNivel(context, colorParticipacion(part))),
                  ),
              ]),
            ),
          ]),
        ),
        if (t.posicion != null)
          Text.rich(TextSpan(children: [
            TextSpan(text: '${t.posicion}°', style: Estilos.numL(p.oro)),
            TextSpan(text: '/${t.de}', style: context.txt.bodyMedium),
          ])),
      ]),
    );
  }
}

/// Ranking del clan en una temporada: ordenado por estrellas, sirve para repartir las medallas extra.
class RankingLiga extends StatelessWidget {
  const RankingLiga({super.key, required this.tabla});
  final List<FilaRankingLiga> tabla;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tarjeta(titulo: 'Ranking del clan', children: [
      const Nota('Ordenado por estrellas. Sirve para repartir las medallas extra. Toca un nombre para ver su perfil.'),
      ListaFilas([
        for (var i = 0; i < tabla.length; i++)
          Builder(builder: (context) {
            final t = tabla[i];
            return FilaJugador(
              tag: t.tag,
              nombre: t.nombre,
              th: t.th,
              pos: '${i + 1}',
              extra: [
                Text.rich(TextSpan(style: context.txt.bodyMedium, children: [
                  TextSpan(text: '${t.ataques}/${t.rondas} ataques'),
                  if (t.ataques > 0) TextSpan(text: ' · ${(t.destruccion / t.ataques).round()}% prom.'),
                  if (t.perdidos > 0)
                    TextSpan(
                      text: ' · ${t.perdidos} ${plural(t.perdidos, 'perdido')}',
                      style: TextStyle(color: p.derrota),
                    ),
                ])),
              ],
              derecha: ValorDerecha('${t.estrellas}★', color: p.oro),
            );
          }),
      ]),
    ]);
  }
}

// ─── Detalle de una ronda ───

/// Cada ataque de nuestra alineación en una ronda: quién atacó a quién, estrellas y destrucción.
class RondaLigaPage extends StatelessWidget {
  const RondaLigaPage({super.key, required this.temporada, required this.ronda});
  final String temporada;
  final int ronda;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final det = d.ligaDetalle[ronda];
    final titulo = 'Ronda ${ronda + 1}';

    // Detalle de la liga más reciente (ligaDetalle), si es de esta temporada
    if (det != null && det.temporada == temporada) {
      final res = d.ligaEstado?.temporada == temporada
          ? d.ligaEstado!.rondas.where((r) => r.ronda == ronda).firstOrNull
          : null;
      final rondaL = d.liga?.temporada == temporada && ronda < d.liga!.rondas.length ? d.liga!.rondas[ronda] : null;
      final estado = rondaL?.estado ?? res?.estado ?? EstadoGuerra.terminada;
      final activa = d.activas.where((w) => w.esLiga && w.temporada == temporada && w.rival == res?.rival).firstOrNull;
      return PantallaDetalle(
        titulo: res != null ? '$titulo · vs ${res.rival}' : titulo,
        hijos: [
          if (res != null)
            _MarcadorRonda(
              estado: estado,
              resultado: res.resultado,
              rival: res.rival,
              estrellas: res.estrellas,
              estrellasRival: res.estrellasRival,
              destruccion: res.destruccion,
              destruccionRival: res.destruccionRival,
              usados: res.ataques,
              total: res.tamano,
              fin: activa?.enCurso == true ? activa!.fin : null,
            ),
          Tarjeta(children: [
            ListaFilas([for (final a in det.ataques) _FilaAtaqueRonda(a: a, estado: estado)]),
            const Nota('Flecha arriba: atacó a un TH más alto · abajo: a uno más bajo'),
          ]),
        ],
      );
    }

    // Temporadas anteriores: la ronda registrada en temporadasLiga
    final w = d.temporadasLiga.where((t) => t.temporada == temporada).firstOrNull?.rondas.elementAtOrNull(ronda);
    if (w == null) {
      return PantallaDetalle(titulo: titulo, hijos: const [
        Tarjeta(children: [Nota('El detalle de esta ronda aparece en unos minutos.')]),
      ]);
    }
    final m = w.marcador;
    return PantallaDetalle(
      titulo: '$titulo · vs ${w.rival}',
      hijos: [
        _MarcadorRonda(
          estado: w.estado,
          resultado: m?.resultado ?? '',
          rival: w.rival,
          estrellas: m?.estrellas ?? w.estrellas,
          estrellasRival: m?.estrellasRival,
          destruccion: m?.destruccion,
          destruccionRival: m?.destruccionRival,
          usados: w.ataquesUsados,
          total: w.ataquesTotales,
          fin: w.enCurso ? w.fin : null,
        ),
        Tarjeta(children: [
          ListaFilas([for (final j in w.jugadores) _FilaJugadorRonda(j: j)]),
          const Nota('Flecha arriba: atacó a un TH más alto · abajo: a uno más bajo'),
        ]),
      ],
    );
  }
}

class _MarcadorRonda extends StatelessWidget {
  const _MarcadorRonda({
    required this.estado,
    required this.resultado,
    required this.rival,
    required this.estrellas,
    this.estrellasRival,
    this.destruccion,
    this.destruccionRival,
    required this.usados,
    required this.total,
    this.fin,
  });
  final String estado, resultado, rival;
  final int estrellas, usados, total;
  final int? estrellasRival;
  final double? destruccion, destruccionRival;
  final DateTime? fin;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget lado(String nombre, String valor, double? destr, CrossAxisAlignment a) => Column(crossAxisAlignment: a, children: [
          Text(nombre, style: context.txt.bodyMedium),
          Text(valor, style: Estilos.hero(p.texto).copyWith(fontSize: 32, height: 1.2)),
          if (destr != null) Text(pct(destr), style: context.txt.bodyMedium),
        ]);
    return Tarjeta(children: [
      Row(children: [
        resultado.isNotEmpty ? Etiqueta.resultado(resultado) : Etiqueta.estado(estado),
        const Spacer(),
        if (fin != null) CuentaRegresiva(destino: fin!, texto: 'Quedan', estilo: context.txt.labelMedium),
      ]),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: lado('Nosotros', '$estrellas★', destruccion, CrossAxisAlignment.start)),
        if (estrellasRival != null)
          Expanded(child: lado(rival, '$estrellasRival★', destruccionRival, CrossAxisAlignment.end)),
      ]),
      if (estado != EstadoGuerra.preparacion) ...[
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Text('Ataques $usados/$total', style: context.txt.bodyMedium)),
          if (usados < total)
            Text(
              estado == EstadoGuerra.terminada ? 'No atacaron ${total - usados}' : 'Faltan ${total - usados}',
              style: context.txt.labelMedium!.copyWith(color: estado == EstadoGuerra.terminada ? p.derrota : p.aviso),
            ),
        ]),
        const SizedBox(height: 6),
        BarraProgreso(total > 0 ? usados / total : 0),
      ],
    ]);
  }
}

/// Flecha según el TH atacado: arriba (más alto) en verde, abajo (más bajo) en amarillo.
Widget? _flechaTH(BuildContext context, int th, int? thRival) {
  if (thRival == null || thRival == th) return null;
  return thRival > th
      ? Icon(PhosphorIconsRegular.arrowUp, size: 14, color: context.pal.victoria)
      : Icon(PhosphorIconsRegular.arrowDown, size: 14, color: context.pal.aviso);
}

class _FilaAtaqueRonda extends StatelessWidget {
  const _FilaAtaqueRonda({required this.a, required this.estado});
  final AtaqueRonda a;
  final String estado;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (a.estrellas == null) {
      final (texto, icono) = switch (estado) {
        EstadoGuerra.preparacion => ('En la alineación', PhosphorIconsRegular.clock),
        EstadoGuerra.enCurso => ('Todavía no ataca', PhosphorIconsRegular.hourglass),
        _ => ('No atacó', PhosphorIconsRegular.x),
      };
      final color = estado == EstadoGuerra.terminada ? p.derrota : p.textoSuave;
      return FilaJugador(
        tag: a.tag,
        nombre: a.nombre,
        th: a.th,
        pos: '${a.pos}',
        detalle: texto,
        detalleColor: estado == EstadoGuerra.enCurso ? p.aviso : color,
        derecha: Icon(icono, size: 20, color: color),
      );
    }
    final flecha = _flechaTH(context, a.th, a.thRival);
    return FilaJugador(
      tag: a.tag,
      nombre: a.nombre,
      th: a.th,
      pos: '${a.pos}',
      extra: [
        Row(children: [
          Flexible(child: Text('Atacó a #${a.posRival ?? '?'} TH${a.thRival ?? '?'}', style: context.txt.bodyMedium)),
          if (flecha != null) ...[const SizedBox(width: 4), flecha],
        ]),
      ],
      derecha: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Estrellas(a.estrellas!),
        Text(pct(a.destruccion ?? 0), style: context.txt.labelSmall),
      ]),
    );
  }
}

/// Jugador de una ronda de temporadas anteriores: a quién atacó y cómo le fue defendiendo.
class _FilaJugadorRonda extends StatelessWidget {
  const _FilaJugadorRonda({required this.j});
  final JugadorGuerra j;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final faltan = j.disponibles - j.usados;
    final defensa = j.vecesAtacado == null
        ? null
        : j.vecesAtacado == 0
            ? 'No lo atacaron'
            : 'Le sacaron ${j.estrellasRecibidas}★ (${pct(j.destruccionRecibida ?? 0)}) en ${j.vecesAtacado} '
                '${plural(j.vecesAtacado!, 'ataque')}';
    return FilaJugador(
      tag: j.tag,
      nombre: j.nombre,
      th: j.th,
      pos: '${j.pos}',
      extra: [
        if (j.detalle.isEmpty) Text('No atacó', style: context.txt.bodyMedium!.copyWith(color: p.derrota)),
        for (final a in j.detalle)
          Row(children: [
            Text('Atacó a #${a.posRival ?? '?'} TH${a.thRival ?? '?'} · ${estrellasTexto(a.estrellas)} ${pct(a.destruccion)}',
                style: context.txt.bodyMedium),
            if (_flechaTH(context, j.th, a.thRival) case final f?) ...[const SizedBox(width: 4), f],
          ]),
        if (j.detalle.isNotEmpty && faltan > 0)
          Text('$faltan sin usar', style: context.txt.bodyMedium!.copyWith(color: p.derrota)),
        if (defensa != null)
          Row(children: [
            Icon(PhosphorIconsRegular.shield, size: 14, color: p.textoSuave),
            const SizedBox(width: 4),
            Text(defensa, style: context.txt.bodyMedium),
          ]),
      ],
      derecha: ValorDerecha('${j.estrellas}★', color: j.usados < j.disponibles ? p.derrota : p.oro),
    );
  }
}
