import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/logica.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import '../miembros/rangos.dart';

/// Zona de líderes: pide el PIN y, desbloqueada, muestra la gestión del clan.
class LideresPage extends StatelessWidget {
  const LideresPage({super.key});

  @override
  Widget build(BuildContext context) =>
      ClanScope.of(context).lideresDesbloqueado ? const _Gestion() : const _Pin();
}

// ─── PIN ───
class _Pin extends StatefulWidget {
  const _Pin();

  @override
  State<_Pin> createState() => _PinState();
}

class _PinState extends State<_Pin> {
  String _pin = '';

  void _tecla(String t) {
    if (_pin.length >= pinLideres.length) return;
    setState(() => _pin += t);
    if (_pin.length < pinLideres.length) return;
    if (!ClanScope.of(context).desbloquearLideres(_pin)) {
      setState(() => _pin = '');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('PIN incorrecto')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget tecla(String t) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => _tecla(t),
            child: SizedBox(height: 64, child: Center(child: Text(t, style: Estilos.numL(p.texto)))),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Zona de líderes')),
      body: ListView(padding: const EdgeInsets.fromLTRB(32, 24, 32, 32), children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: p.oroSuave, shape: BoxShape.circle),
            child: Icon(PhosphorIconsRegular.lock, size: 32, color: p.sobreOroSuave),
          ),
        ),
        const SizedBox(height: 16),
        Text('Escribe el PIN de líderes', textAlign: TextAlign.center, style: context.txt.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Lo cambian los líderes al publicar la app. En la fase 1 el PIN no es seguridad real: '
          'los datos del clan siguen siendo públicos. En la fase 2 se entra con tu cuenta.',
          textAlign: TextAlign.center,
          style: context.txt.bodyMedium,
        ),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < pinLideres.length; i++)
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(color: i < _pin.length ? p.oro : p.borde, shape: BoxShape.circle),
            ),
        ]),
        const SizedBox(height: 24),
        for (final fila in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [for (final t in fila) tecla(t)]),
        Row(children: [
          const Spacer(),
          tecla('0'),
          Expanded(
            child: IconButton(
              tooltip: 'Borrar',
              onPressed: _pin.isEmpty ? null : () => setState(() => _pin = _pin.substring(0, _pin.length - 1)),
              icon: Icon(PhosphorIconsRegular.backspace, color: p.texto),
            ),
          ),
        ]),
      ]),
    );
  }
}

// ─── Gestión ───
class _Gestion extends StatelessWidget {
  const _Gestion();

  @override
  Widget build(BuildContext context) {
    final store = ClanScope.of(context);
    final d = store.datos!;
    final todos = d.miembros.map((m) => ResumenMiembro(m, d)).toList();
    final ctx = ContextoRangos(d);

    final veteranos = todos
        .where((x) => !esSecundaria(d, x.m.tag) && (x.m.rol == 'Veterano' || x.m.rol == 'Miembro'))
        .map((x) => evaluarVeterano(d, x, ctx))
        .toList();
    final colideres = todos
        .where((x) => !esSecundaria(d, x.m.tag) && (x.m.rol == 'Colíder' || x.m.rol == 'Veterano'))
        .map((x) => evaluarColider(d, x, ctx))
        .toList();
    final paraSubir = veteranos.where((e) => e.x.m.rol == 'Miembro' && e.cumple).length;
    final aRevisar = veteranos.where((e) => e.x.m.rol == 'Veterano' && e.motivos.isNotEmpty).length +
        colideres.where((e) => e.x.m.rol == 'Colíder' && e.racha >= ReglasColider.semanasBajar).length;
    final sinWhatsapp = d.miembros.where((m) => !m.whatsapp && !esSecundaria(d, m.tag)).toList();

    return PantallaDetalle(
      titulo: 'Gestión',
      acciones: [
        IconButton(
          tooltip: 'Bloquear la zona de líderes',
          onPressed: () {
            store.desbloquearLideres('');
            if (context.canPop()) context.pop();
          },
          icon: const Icon(PhosphorIconsRegular.lockOpen),
        ),
      ],
      hijos: [
        Text('Solo líderes y colíderes', style: context.txt.bodyMedium),
        Row(children: [
          Expanded(child: _Cuadro('$paraSubir', 'listos para veterano')),
          const SizedBox(width: 8),
          Expanded(child: _Cuadro('$aRevisar', 'a revisar')),
          const SizedBox(width: 8),
          Expanded(child: _Cuadro(d.miembros.any((m) => m.whatsapp) ? '${sinWhatsapp.length}' : '—', 'sin WhatsApp')),
        ]),
        _TarjetaGestion(todos: todos),
        _TarjetaVeteranos(evaluados: veteranos),
        _TarjetaColideres(evaluados: colideres),
        _TarjetaWhatsapp(sinGrupo: sinWhatsapp, hayDatos: d.miembros.any((m) => m.whatsapp)),
        Tarjeta(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
          FilaLista(
            titulo: 'Multicuentas',
            detalle: '${d.multicuentas.length} ${plural(d.multicuentas.length, 'cuenta secundaria', 'cuentas secundarias')}',
            icono: PhosphorIconsRegular.usersFour,
            onTap: () => context.push('/miembros/lideres/multicuentas'),
          ),
        ]),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: context.pal.infoSuave, borderRadius: BorderRadius.circular(14)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(PhosphorIconsRegular.info, size: 18, color: context.pal.info),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'En la fase 1 las casillas de WhatsApp, la prueba de colíder y las multicuentas se editan en la hoja '
                'de Google; la app solo las muestra.',
                style: context.txt.bodyMedium!.copyWith(color: context.pal.info),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class _Cuadro extends StatelessWidget {
  const _Cuadro(this.valor, this.etiqueta);
  final String valor, etiqueta;

  @override
  Widget build(BuildContext context) => Tarjeta(
        padding: const EdgeInsets.all(12),
        children: [Metrica(valor: valor, etiqueta: etiqueta)],
      );
}

/// Grupo desplegable: título con cantidad, criterio y filas (o "Nadie por ahora.").
Widget _grupo(String titulo, String criterio, List<Widget> filas) => Desplegable(
      titulo: '$titulo (${filas.length})',
      children: [
        Align(alignment: Alignment.centerLeft, child: Nota(criterio)),
        filas.isEmpty ? const Vacio('Nadie por ahora.', icono: PhosphorIconsRegular.check) : ListaFilas(filas),
      ],
    );

/// Requisitos en una línea: verde cumple · rojo no cumple · gris no se puede medir todavía.
class _Requisitos extends StatelessWidget {
  const _Requisitos(this.req);
  final List<Requisito> req;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 2, children: [
        for (final r in req)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
              r.ok == null
                  ? PhosphorIconsRegular.circle
                  : r.ok!
                      ? PhosphorIconsRegular.checkCircle
                      : PhosphorIconsRegular.xCircle,
              size: 14,
              color: colorNivel(context, r.ok == null ? Nivel.gris : r.ok! ? Nivel.verde : Nivel.rojo),
            ),
            const SizedBox(width: 3),
            Text(r.texto,
                style: context.txt.labelSmall!.copyWith(
                    color: colorNivel(context, r.ok == null ? Nivel.gris : r.ok! ? Nivel.verde : Nivel.rojo))),
          ]),
      ]);
}

Widget _lineaColor(BuildContext context, String texto, Nivel n, {bool negrita = false}) => Text(
      texto,
      style: context.txt.bodyMedium!.copyWith(color: colorNivel(context, n), fontWeight: negrita ? FontWeight.w700 : null),
    );

// ─── Gestión del clan: destacados, van bien, en la mira, expulsar ───
class _TarjetaGestion extends StatelessWidget {
  const _TarjetaGestion({required this.todos});
  final List<ResumenMiembro> todos;

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    int? pct(ResumenMiembro x) => x.participacionPct;
    bool inactivo3(ResumenMiembro x) => !actividadSinDatos(x.m) && x.m.dias! >= 3;
    bool inactivo7(ResumenMiembro x) => !actividadSinDatos(x.m) && x.m.dias! >= 7;
    bool activo(ResumenMiembro x) => !actividadSinDatos(x.m) && x.m.dias! < 3;
    int guerras(ResumenMiembro x) => x.guerra.guerras + x.liga.guerras;
    // Las cuentas secundarias no se evalúan aparte: cuenta la persona por su cuenta principal
    final candidatos = todos.where((x) => x.m.rol != 'Líder' && !esSecundaria(d, x.m.tag)).toList();

    // Expulsar: participación en rojo y 3+ días sin actividad, o 7+ días sin actividad
    final expulsar =
        candidatos.where((x) => (pct(x) != null && pct(x)! < partAmarillo && inactivo3(x)) || inactivo7(x)).toList();
    final enLaMira = candidatos
        .where((x) =>
            !expulsar.contains(x) &&
            ((pct(x) != null && pct(x)! < partAmarillo) || (pct(x) == null && inactivo3(x))))
        .toList();
    final destacados = candidatos
        .where((x) => pct(x) != null && pct(x)! >= partVerde && activo(x) && guerras(x) >= minGuerrasDestacado)
        .toList()
      ..sort((a, b) => pct(b)! - pct(a)! != 0 ? pct(b)! - pct(a)! : guerras(b) - guerras(a));
    final vanBien = candidatos
        .where((x) => pct(x) != null && pct(x)! >= partAmarillo && pct(x)! < partVerde && activo(x))
        .toList()
      ..sort((a, b) => pct(b)! - pct(a)!);
    int porParticipacion(ResumenMiembro a, ResumenMiembro b) => (pct(a) ?? -1) - (pct(b) ?? -1);
    enLaMira.sort(porParticipacion);
    expulsar.sort(porParticipacion);

    Widget fila(ResumenMiembro x) {
      final p = pct(x);
      final usados = x.guerra.usados + x.liga.usados;
      final total = usados + x.guerra.perdidos + x.liga.perdidos;
      final a = nivelActividad(x.m);
      return FilaJugador(
        tag: x.m.tag,
        nombre: x.m.nombre,
        th: x.m.th,
        detalle: x.m.rol,
        extra: [
          p == null
              ? _lineaColor(context, 'sin guerras registradas', Nivel.gris)
              : _lineaColor(context, '$p % participación ($usados/$total ataques)', colorParticipacion(p)),
          _lineaColor(
            context,
            actividadSinDatos(x.m) ? 'actividad sin datos' : x.m.dias! >= 3 ? '${diasTxt(x.m)} días sin actividad' : 'activo',
            a.nivel,
          ),
        ],
        derecha: ValorDerecha(p == null ? '—' : '$p %',
            color: p == null ? context.pal.textoSuave : colorNivel(context, colorParticipacion(p))),
      );
    }

    return Tarjeta(titulo: 'Gestión del clan', children: [
      const Nota('Según la participación en guerras y liga registradas (rojo menos de 40 % · amarillo 40 % a 79 % · '
          'verde 80 % o más) y los días sin actividad. Las cuentas secundarias no aparecen aquí. '
          'Es una guía: la decisión final es de los líderes.'),
      _grupo('Destacados', 'Participación en verde, activos y con al menos $minGuerrasDestacado guerras registradas.',
          destacados.map(fila).toList()),
      _grupo('Van bien', 'Participación en amarillo y activos: seguirlos de cerca.', vanBien.map(fila).toList()),
      _grupo('En la mira', 'Participación en rojo pero activos, o 3 días o más inactivos sin guerras registradas.',
          enLaMira.map(fila).toList()),
      _grupo('Recomendados para expulsar',
          'Participación en rojo y 3 días o más sin actividad, o 7 días o más sin actividad.', expulsar.map(fila).toList()),
    ]);
  }
}

Widget _filaRango(BuildContext context, Evaluacion e, List<Widget> extra) => FilaJugador(
      tag: e.x.m.tag,
      nombre: e.x.m.nombre,
      th: e.x.m.th,
      detalle: e.x.m.rol,
      extra: [_Requisitos(e.req), ...extra],
      derecha: ValorDerecha('${e.cuantos}/${e.total}', color: colorNivel(context, e.nivel)),
    );

Widget _requisitosTexto(BuildContext context, List<String> lineas) => Desplegable(
      titulo: 'Requisitos',
      children: [
        for (final l in lineas)
          Align(alignment: Alignment.centerLeft, child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(l, style: context.txt.bodyMedium),
          )),
      ],
    );

// ─── Veteranos ───
class _TarjetaVeteranos extends StatelessWidget {
  const _TarjetaVeteranos({required this.evaluados});
  final List<Evaluacion> evaluados;

  @override
  Widget build(BuildContext context) {
    final veteranos = evaluados.where((e) => e.x.m.rol == 'Veterano').toList();
    final miembros = evaluados.where((e) => e.x.m.rol == 'Miembro').toList();
    final aBajar = veteranos.where((e) => e.motivos.isNotEmpty).toList()
      ..sort((a, b) => (b.reincide ? 1 : 0) - (a.reincide ? 1 : 0) != 0
          ? (b.reincide ? 1 : 0) - (a.reincide ? 1 : 0)
          : ordenRango(a, b));
    final subir = miembros.where((e) => e.cumple).toList()..sort(ordenRango);
    final faltaUno = miembros.where((e) => !e.cumple && e.cuantos == e.total - 1).toList()..sort(ordenRango);
    final noCumplen = veteranos.where((e) => !e.cumple && !aBajar.contains(e)).toList()..sort(ordenRango);
    final alDia = veteranos.where((e) => e.cumple && !aBajar.contains(e)).toList()..sort(ordenRango);

    Widget fila(Evaluacion e) => _filaRango(context, e, [
          if (e.x.m.rol == 'Veterano' && e.motivos.isNotEmpty)
            _lineaColor(context, 'Bajar: ${e.motivos.join(' · ')}', Nivel.rojo),
          if (e.x.m.rol == 'Veterano' && e.motivos.isNotEmpty && e.reincide)
            _lineaColor(context, 'Ya había bajado antes: corresponde expulsión', Nivel.rojo, negrita: true),
        ]);

    final p = context.pal;
    return Tarjeta(titulo: 'Veteranos', children: [
      FilaMetricas([
        Metrica(valor: '${veteranos.length}', etiqueta: 'veteranos'),
        Metrica(valor: '${subir.length}', etiqueta: 'para subir', color: subir.isNotEmpty ? p.victoria : null),
        Metrica(valor: '${aBajar.length}', etiqueta: 'para bajar', color: aBajar.isNotEmpty ? p.derrota : p.victoria),
      ]),
      const SizedBox(height: 8),
      _requisitosTexto(context, [
        'El rango de veterano distingue al miembro comprometido del recién llegado (y a un veterano solo lo pueden '
            'expulsar los colíderes o el líder).',
        'Al menos 1 mes seguido en el clan.',
        'Participación en verde: usar el $partVerde % o más de sus ataques en guerras y ligas.',
        'Usar sus ataques del fin de semana de capital (al menos ${ReglasVeterano.capital} de ${ReglasColider.ataquesCapital}).',
        'Regla de descenso: si pierde ataques en ${ReglasVeterano.guerrasBajar} guerras seguidas o pasa más de '
            '${ReglasVeterano.diasInactivo} días sin conectarse sin avisar, baja a miembro. Si reincide, expulsión.',
      ]),
      _grupo('Para subir a veterano', 'Miembros que cumplen todos los requisitos.', subir.map(fila).toList()),
      _grupo('Les falta uno', 'Miembros que cumplen todo menos un requisito.', faltaUno.map(fila).toList()),
      _grupo(
          'Para bajar a miembro',
          'Veteranos que perdieron ataques en ${ReglasVeterano.guerrasBajar} guerras seguidas o llevan más de '
              '${ReglasVeterano.diasInactivo} días sin actividad.',
          aBajar.map(fila).toList()),
      _grupo('Veteranos que no cumplen hoy', 'No cumplen algún requisito, pero todavía no les corresponde bajar.',
          noCumplen.map(fila).toList()),
      _grupo('Veteranos al día', 'Cumplen todos los requisitos.', alDia.map(fila).toList()),
    ]);
  }
}

// ─── Colíderes ───
class _TarjetaColideres extends StatelessWidget {
  const _TarjetaColideres({required this.evaluados});
  final List<Evaluacion> evaluados;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final colideres = evaluados.where((e) => e.x.m.rol == 'Colíder').toList();
    final veteranos = evaluados.where((e) => e.x.m.rol == 'Veterano').toList();
    final cupos = ReglasColider.maximo - colideres.length;
    final aBajar = colideres.where((e) => e.racha >= ReglasColider.semanasBajar).toList()
      ..sort((a, b) => b.racha - a.racha != 0 ? b.racha - a.racha : ordenRango(a, b));
    final listos = veteranos.where((e) => e.cumple && e.prueba != null && e.prueba! >= ReglasColider.diasPrueba).toList()
      ..sort(ordenRango);
    final enPrueba = veteranos
        .where((e) => e.prueba != null && !(e.cumple && e.prueba! >= ReglasColider.diasPrueba))
        .toList()
      ..sort((a, b) => b.prueba! - a.prueba!);
    final candidatos = veteranos.where((e) => e.cumple && e.prueba == null).toList()..sort(ordenRango);
    final noCumplen = colideres.where((e) => !e.cumple && !aBajar.contains(e)).toList()
      ..sort((a, b) => b.racha - a.racha != 0 ? b.racha - a.racha : ordenRango(a, b));
    final alDia = colideres.where((e) => e.cumple && !aBajar.contains(e)).toList()..sort(ordenRango);

    Widget semanas(Evaluacion e) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(spacing: 8, runSpacing: 2, children: [
            for (final h in e.historia.reversed)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  h.s.enCurso
                      ? PhosphorIconsRegular.hourglass
                      : h.ok == null
                          ? PhosphorIconsRegular.circle
                          : h.ok!
                              ? PhosphorIconsRegular.checkCircle
                              : PhosphorIconsRegular.xCircle,
                  size: 14,
                  color: colorNivel(context, h.ok == null ? Nivel.gris : h.ok! ? Nivel.verde : Nivel.rojo),
                ),
                const SizedBox(width: 3),
                Text(fecha(h.s.ini), style: context.txt.labelSmall),
              ]),
            if (e.racha >= ReglasColider.semanasBajar)
              _lineaColor(context, '${e.racha} semanas seguidas sin cumplir', Nivel.rojo, negrita: true),
          ]),
        );

    Widget prueba(Evaluacion e) {
      final desde = fecha(e.x.m.pruebaDesde!);
      final completa = e.prueba! >= ReglasColider.diasPrueba;
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: _lineaColor(
                context,
                completa
                    ? 'Prueba completa: ${e.prueba} días desde el $desde'
                    : 'En prueba: día ${e.prueba} de ${ReglasColider.diasPrueba} (desde el $desde)',
                completa ? Nivel.verde : Nivel.amarillo,
              ),
            ),
          ]),
          const SizedBox(height: 4),
          BarraProgreso(e.prueba! / ReglasColider.diasPrueba, alto: 6),
        ]),
      );
    }

    Widget fila(Evaluacion e) => _filaRango(context, e, [
          if (e.x.m.rol == 'Colíder' || e.prueba != null) semanas(e),
          if (e.x.m.rol != 'Colíder' && e.prueba != null) prueba(e),
        ]);

    return Tarjeta(titulo: 'Colíderes', children: [
      FilaMetricas([
        Metrica(
            valor: '${colideres.length}/${ReglasColider.maximo}',
            etiqueta: 'colíderes',
            color: cupos < 0 ? p.derrota : null),
        Metrica(valor: '${cupos < 0 ? 0 : cupos}', etiqueta: 'cupos libres', color: cupos > 0 ? p.victoria : p.derrota),
        Metrica(
          valor: '${colideres.where((e) => !e.cumple).length}',
          etiqueta: 'no cumplen hoy',
          color: colideres.any((e) => !e.cumple) ? p.aviso : p.victoria,
        ),
      ]),
      const SizedBox(height: 8),
      _requisitosTexto(context, [
        'El colíder no es un premio por jugar bien: es un cargo de gestión, de confianza del líder.',
        'Estar en el grupo de WhatsApp, activo y coordinado con el líder.',
        'Antigüedad probada, confianza del líder o un rol importante en el clan (lo deciden los líderes).',
        'Apoyar en la planificación de guerras y ligas: marcar bases, avisar suplencias y revisar que no queden '
            'rivales sin atacar.',
        '100 % de sus ataques en guerras y ligas.',
        'Donaciones ejemplares: más de ${miles(ReglasColider.donaciones)} tropas por temporada.',
        'Al menos ${ReglasColider.capital} de ${ReglasColider.ataquesCapital} ataques en el fin de semana de capital.',
        'Al menos 1 mes seguido en el clan.',
        'Período de prueba: ${ReglasColider.diasPrueba} días como veterano cumpliendo todo antes de ascender.',
        'Si un colíder deja de cumplir ${ReglasColider.semanasBajar}–3 semanas seguidas, vuelve a veterano.',
        'Máximo ${ReglasColider.maximo} colíderes: nadie más sube salvo necesidad del clan.',
        'Semana a semana (de lunes a domingo), para colíderes y veteranos en prueba: cumple si usó al menos el '
            '$partVerde % de sus ataques de guerra de la semana y al menos ${ReglasColider.capital} de capital; círculo gris '
            'si no hubo guerras ni capital que contar; reloj de arena, semana en curso.',
      ]),
      _grupo(
          'Listos para ascender',
          'Cumplen todo y ya completaron los ${ReglasColider.diasPrueba} días de prueba.'
              '${cupos <= 0 ? ' No hay cupos libres.' : ''}',
          listos.map(fila).toList()),
      _grupo('En período de prueba',
          'Veteranos que están haciendo su período de prueba. Si alguno deja de cumplir, aparece en rojo.',
          enPrueba.map(fila).toList()),
      _grupo('Candidatos', 'Veteranos que cumplen todo lo medible. Además deben contar con la confianza del líder.',
          candidatos.map(fila).toList()),
      _grupo('Para volver a veterano',
          'Colíderes con ${ReglasColider.semanasBajar} semanas o más seguidas sin cumplir (en guerras o capital).',
          aBajar.map(fila).toList()),
      _grupo('Colíderes que no cumplen hoy',
          'No cumplen algún requisito ahora. Si se repite 2–3 semanas seguidas, vuelven a veterano.',
          noCumplen.map(fila).toList()),
      _grupo('Colíderes al día', 'Cumplen todos los requisitos medibles.', alDia.map(fila).toList()),
    ]);
  }
}

// ─── Grupo de WhatsApp ───
class _TarjetaWhatsapp extends StatelessWidget {
  const _TarjetaWhatsapp({required this.sinGrupo, required this.hayDatos});
  final List<Miembro> sinGrupo;
  final bool hayDatos;

  @override
  Widget build(BuildContext context) {
    final lista = [...sinGrupo]..sort((a, b) => rango(a.rol) - rango(b.rol) != 0 ? rango(a.rol) - rango(b.rol) : b.th - a.th);
    return Tarjeta(
      titulo: 'Grupo de WhatsApp',
      accion: hayDatos
          ? Text('${lista.length} faltan', style: context.txt.labelMedium!.copyWith(color: context.pal.oro))
          : null,
      children: [
        if (!hayDatos)
          const Nota('Todavía no hay nadie marcado en la hoja. Mientras tanto, este requisito no cuenta para colíder.')
        else if (lista.isEmpty)
          const Vacio('Todos están en el grupo.', icono: PhosphorIconsRegular.checkCircle)
        else
          Desplegable(titulo: 'No están en el grupo (${lista.length})', children: [
            ListaFilas([
              for (final m in lista)
                FilaJugador(
                  tag: m.tag,
                  nombre: m.nombre,
                  th: m.th,
                  detalle: m.rol,
                  derecha: Icon(PhosphorIconsRegular.whatsappLogo, color: context.pal.textoSuave),
                ),
            ]),
          ]),
      ],
    );
  }
}

// ─── Multicuentas ───
class MulticuentasPage extends StatelessWidget {
  const MulticuentasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    // Agrupa por cuenta principal: principal → secundarias
    final grupos = <String, List<Multicuenta>>{};
    for (final x in d.multicuentas) {
      grupos.putIfAbsent(x.principal.tag ?? x.principal.nombre, () => []).add(x);
    }

    String estado(CuentaRef c) {
      final m = c.tag == null ? null : d.miembro(c.tag!);
      if (m != null) return 'En el clan · TH${m.th}';
      return c.tag == null ? 'No encontrada en el registro' : 'Fuera del clan';
    }

    Widget cuenta(CuentaRef c, String rol) => FilaJugador(
          tag: c.tag ?? '',
          nombre: c.nombre,
          detalle: '$rol · ${estado(c)}',
          detalleColor: c.tag != null && d.miembro(c.tag!) != null ? null : context.pal.aviso,
          derecha: c.tag != null ? Icon(PhosphorIconsRegular.caretRight, size: 18, color: context.pal.textoSuave) : null,
        );

    return PantallaDetalle(titulo: 'Multicuentas', hijos: [
      const Nota('Cuentas de la misma persona. Sirve para no contar dos veces a la misma persona en ascensos y en la liga. '
          'En la fase 1 se editan en la hoja "Multicuentas".'),
      if (grupos.isEmpty)
        const Tarjeta(children: [Vacio('No hay multicuentas registradas.', icono: PhosphorIconsRegular.usersFour)])
      else
        for (final g in grupos.values)
          Tarjeta(children: [
            cuenta(g.first.principal, 'Principal'),
            for (final x in g) ...[
              const Divider(),
              Row(children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(PhosphorIconsRegular.arrowElbowDownRight, size: 18, color: context.pal.textoSuave),
                ),
                Expanded(child: cuenta(x.secundaria, 'Cuenta secundaria')),
              ]),
            ],
          ]),
    ]);
  }
}
