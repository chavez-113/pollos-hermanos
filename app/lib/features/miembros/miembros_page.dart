import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/logica.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import 'comunes.dart';

export 'comparar_page.dart';
export 'perfil_page.dart';

class _Filtro {
  const _Filtro(this.texto, this.cumple);
  final String texto;
  final bool Function(ResumenMiembro x, DatosClan d) cumple;
}

class _Orden {
  const _Orden(this.texto, this.comparar);
  final String texto;
  final int Function(ResumenMiembro a, ResumenMiembro b) comparar;
}

final _filtros = <String, _Filtro>{
  'todos': _Filtro('Todos', (_, _) => true),
  'colideres': _Filtro('Colíderes', (x, _) => x.m.rol == 'Colíder'),
  'veteranos': _Filtro('Veteranos', (x, _) => x.m.rol == 'Veterano'),
  'miembros': _Filtro('Miembros', (x, _) => x.m.rol == 'Miembro'),
  'perdidos': _Filtro('Pierden ataques', (x, _) => x.perdidos > 0),
  'inactivos': _Filtro('Inactivos', (x, _) => !actividadSinDatos(x.m) && x.m.dias! >= 3),
  'prefFuera': _Filtro('Pref. fuera', (x, _) => x.m.preferencia == 'Fuera'),
  'heroes': _Filtro('Héroes atrasados', (x, _) => x.heroes != null && x.heroes! < 70),
};

final _ordenes = <String, _Orden>{
  'rol': _Orden('Rol (como en el juego)', (a, b) {
    final r = rango(a.m.rol) - rango(b.m.rol);
    return r != 0 ? r : b.m.th - a.m.th;
  }),
  'perdidos': _Orden('Más ataques perdidos', (a, b) => b.perdidos - a.perdidos),
  'participacion': _Orden('Menor participación', (a, b) => (a.participacion ?? 2).compareTo(b.participacion ?? 2)),
  'actividad': _Orden('Más días sin actividad', (a, b) => (b.m.dias ?? -1) - (a.m.dias ?? -1)),
  'donaciones': _Orden('Más donaciones', (a, b) => b.m.donadas - a.m.donadas),
  'heroes': _Orden('Héroes más atrasados', (a, b) => (a.heroes ?? 101) - (b.heroes ?? 101)),
  'desarrollo': _Orden('Menor desarrollo total', (a, b) => (desarrolloTotal(a.m) ?? 101) - (desarrolloTotal(b.m) ?? 101)),
  'th': _Orden('TH más alto', (a, b) => b.m.th - a.m.th),
  'ranked': _Orden('Mejor liga de ranked', (a, b) => ordenRanked(a.m, b.m)),
  'nombre': _Orden('Nombre', (_, _) => 0),
};

/// Lista del clan con buscador, filtros y orden.
class MiembrosPage extends StatefulWidget {
  const MiembrosPage({super.key});

  @override
  State<MiembrosPage> createState() => _MiembrosPageState();
}

class _MiembrosPageState extends State<MiembrosPage> {
  String filtro = 'todos', orden = 'rol', busqueda = '';

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final todos = d.miembros.map((m) => ResumenMiembro(m, d)).toList();
    final inactivos = todos.where((x) => _filtros['inactivos']!.cumple(x, d)).length;
    final q = busqueda.trim().toLowerCase();
    final cmp = _ordenes[orden]!.comparar;
    final lista = todos
        .where((x) => _filtros[filtro]!.cumple(x, d))
        .where((x) => q.isEmpty || x.m.nombre.toLowerCase().contains(q) || x.m.tag.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) {
        final r = cmp(a, b);
        return r != 0 ? r : a.m.nombre.toLowerCase().compareTo(b.m.nombre.toLowerCase());
      });

    return PantallaTab(
      titulo: 'Miembros',
      subtitulo: '${todos.length} en el clan · $inactivos inactivos',
      hijos: [
        TextField(
          onChanged: (v) => setState(() => busqueda = v),
          decoration: InputDecoration(
            hintText: 'Buscar jugador o tag',
            prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: context.pal.borde)),
            enabledBorder:
                OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: context.pal.borde)),
          ),
        ),
        Filtros<String>(
          opciones: {
            for (final e in _filtros.entries) e.key: '${e.value.texto} ${todos.where((x) => e.value.cumple(x, d)).length}',
          },
          valor: filtro,
          onChanged: (v) => setState(() => filtro = v),
        ),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.push('/miembros/comparar'),
              icon: const Icon(PhosphorIconsRegular.scales, size: 18),
              label: const Text('Comparar'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.push('/miembros/lideres'),
              icon: const Icon(PhosphorIconsRegular.lockSimple, size: 18),
              label: const Text('Zona de líderes'),
            ),
          ),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('${lista.length} ${lista.length == 1 ? 'miembro' : 'miembros'}', style: context.txt.labelMedium)),
            PopupMenuButton<String>(
              initialValue: orden,
              onSelected: (v) => setState(() => orden = v),
              itemBuilder: (_) => [
                for (final e in _ordenes.entries) PopupMenuItem(value: e.key, child: Text(e.value.texto)),
              ],
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(PhosphorIconsRegular.sortAscending, size: 16, color: context.pal.oro),
                const SizedBox(width: 4),
                Text(_ordenes[orden]!.texto, style: context.txt.labelMedium!.copyWith(color: context.pal.oro)),
              ]),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            'Guerra y liga: % de ataques usados · héroes: % del máximo de su TH · donadas esta temporada. '
            'A la derecha, ataques perdidos.',
            style: context.txt.labelSmall,
          ),
        ]),
        Tarjeta(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          children: [
            if (lista.isEmpty)
              const Vacio('Nadie coincide con la búsqueda.', icono: PhosphorIconsRegular.magnifyingGlass)
            else
              ListaFilas([for (final x in lista) _FilaMiembro(x: x, d: d)]),
          ],
        ),
      ],
    );
  }
}

class _FilaMiembro extends StatelessWidget {
  const _FilaMiembro({required this.x, required this.d});
  final ResumenMiembro x;
  final DatosClan d;

  @override
  Widget build(BuildContext context) {
    final m = x.m;
    final suave = context.txt.bodyMedium!;
    TextSpan pct(String etiqueta, int? p, [Nivel Function(int)? color]) => TextSpan(children: [
          TextSpan(text: '$etiqueta '),
          p == null
              ? const TextSpan(text: '—')
              : TextSpan(
                  text: '$p %',
                  style: TextStyle(color: colorNivel(context, (color ?? colorParticipacion)(p)), fontWeight: FontWeight.w600)),
        ]);
    final Widget derecha = x.perdidos > 0
        ? ValorDerecha('${x.perdidos}', detalle: x.perdidos == 1 ? 'perdido' : 'perdidos', color: context.pal.derrota)
        : x.participacion == null
            ? Text('—', style: Estilos.num(context.pal.textoSuave))
            : Icon(PhosphorIconsRegular.checkCircle, color: context.pal.victoria);

    return FilaJugador(
      tag: m.tag,
      nombre: m.nombre,
      th: m.th,
      pos: iniciales(m.nombre),
      extra: [
        Row(children: [
          PuntoActividad(x.act.nivel),
          const SizedBox(width: 6),
          Expanded(
            child: Text('${m.rol} · ${textoActividadCorto(m)}',
                style: suave.copyWith(color: x.act.nivel == Nivel.verde ? null : colorNivel(context, x.act.nivel))),
          ),
        ]),
        Text.rich(
          TextSpan(style: suave, children: [
            pct('Guerra', x.guerra.participacion),
            const TextSpan(text: ' · '),
            pct('Liga', x.liga.participacion),
            const TextSpan(text: ' · '),
            pct('Héroes', x.heroes, (p) => estadoHeroes(p).$1),
            TextSpan(text: ' · ${m.donadas} donadas'),
            if (m.preferencia == 'Fuera')
              TextSpan(text: ' · pref. fuera', style: TextStyle(color: context.pal.derrota)),
          ]),
        ),
        if (esSecundaria(d, m.tag))
          Text(textoMulticuenta(d, m.tag), style: suave.copyWith(color: context.pal.oro)),
      ],
      derecha: Row(mainAxisSize: MainAxisSize.min, children: [
        derecha,
        const SizedBox(width: 4),
        Icon(PhosphorIconsRegular.caretRight, size: 16, color: context.pal.textoSuave),
      ]),
    );
  }
}
