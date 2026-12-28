import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import 'guerra_actual.dart' show thMinimo;

const _urlClashloot = 'https://clashloot.com/es/coc/bases/cwl_war';
const _urlGoogle = 'https://www.google.com/search?q=';
const _tipos = {'guerra': 'Guerra / Liga', 'clasificatorias': 'Clasificatorias', 'farmeo': 'Farmeo'};

/// El tipo se escribe a mano en la hoja, así que se interpreta con flexibilidad.
String claseBase(String tipo) {
  final t = tipo.toLowerCase();
  if (RegExp('guerra|liga|cwl|war').hasMatch(t)) return 'guerra';
  if (RegExp('clasif|rank|leyenda|legend|trofe').hasMatch(t)) return 'clasificatorias';
  if (RegExp('farm|recurs').hasMatch(t)) return 'farmeo';
  return 'otra';
}

/// Bases que guardan los líderes en la hoja "Bases", desde TH6, con filtros por TH y tipo.
class BasesPage extends StatefulWidget {
  const BasesPage({super.key, required this.th});
  final int? th;

  @override
  State<BasesPage> createState() => _BasesPageState();
}

class _BasesPageState extends State<BasesPage> {
  int? _th; // null = todos
  String _tipo = 'todos';

  @override
  void initState() {
    super.initState();
    // Desde Guerra se llega con un TH: se muestran sus bases de guerra
    _th = widget.th;
    if (widget.th != null) _tipo = 'guerra';
  }

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    final bases = d.bases.where((b) => b.th >= thMinimo).toList();
    final maxTH = [18, ...bases.map((b) => b.th), ...d.miembros.map((m) => m.th)].reduce((a, b) => a > b ? a : b);
    final ths = [for (var t = maxTH; t >= thMinimo; t--) t];
    bool pasaTH(Base b) => _th == null || b.th == _th;
    bool pasaTipo(Base b) => _tipo == 'todos' || claseBase(b.tipo) == _tipo;
    final visibles = bases.where((b) => pasaTH(b) && pasaTipo(b)).toList()
      ..sort((a, b) {
        if (a.th != b.th) return b.th - a.th;
        final c = claseBase(a.tipo).compareTo(claseBase(b.tipo));
        return c != 0 ? c : a.nombre.compareTo(b.nombre);
      });
    final anio = DateTime.now().year;
    final thBusqueda = _th == null ? '' : 'TH$_th ';

    return PantallaDetalle(
      titulo: 'Bases',
      hijos: [
        Text('Bases elegidas por los líderes, desde TH$thMinimo. "Copiar en el juego" abre Clash of Clans '
            'con la base lista para guardarla en tu aldea.', style: context.txt.bodyMedium),
        // Los TH van sin contador (se confundía "TH18 3" con "TH183"); "Todos" y los tipos sí lo llevan
        Filtros<int?>(
          opciones: {null: 'Todos (${bases.where(pasaTipo).length})', for (final t in ths) t: 'TH$t'},
          valor: _th,
          onChanged: (v) => setState(() => _th = v),
        ),
        Filtros<String>(
          opciones: {
            'todos': 'Todos los tipos (${bases.where(pasaTH).length})',
            for (final e in _tipos.entries)
              e.key: '${e.value} (${bases.where((b) => claseBase(b.tipo) == e.key && pasaTH(b)).length})',
          },
          valor: _tipo,
          onChanged: (v) => setState(() => _tipo = v),
        ),
        if (visibles.isEmpty)
          const Tarjeta(children: [Vacio('Todavía no hay bases para este filtro.', icono: PhosphorIconsRegular.mapTrifold)]),
        for (final b in visibles) _TarjetaBase(base: b),
        Tarjeta(titulo: 'Buscar más bases', children: [
          const Nota('¿No encuentras la que buscas? En estas páginas hay muchas más bases, '
              'con su botón para copiarlas en el juego.'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ActionChip(
              avatar: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 16),
              label: const Text('ClashLoot · guerra y liga'),
              onPressed: () => abrirUrl(_urlClashloot),
            ),
            ActionChip(
              avatar: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 16),
              label: Text('Google $thBusqueda'.trim()),
              onPressed: () =>
                  abrirUrl(_urlGoogle + Uri.encodeComponent('base ${thBusqueda}clash of clans $anio link')),
            ),
          ]),
        ]),
      ],
    );
  }
}

class _TarjetaBase extends StatelessWidget {
  const _TarjetaBase({required this.base});
  final Base base;

  @override
  Widget build(BuildContext context) {
    final b = base, p = context.pal;
    final clase = claseBase(b.tipo);
    final sinFoto = Container(
      height: 150,
      alignment: Alignment.center,
      color: p.superficiePresionada,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(PhosphorIconsRegular.mapTrifold, color: p.textoSuave),
        const SizedBox(width: 8),
        Text('TH${b.th}', style: context.txt.labelLarge!.copyWith(color: p.textoSuave)),
      ]),
    );
    final artesanal = RegExp('catapulta|cazah|vela', caseSensitive: false).hasMatch(b.notas);
    return Tarjeta(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: b.imagen.isEmpty
            ? sinFoto
            : Image.network(b.imagen, height: 150, fit: BoxFit.cover, errorBuilder: (_, _, _) => sinFoto),
      ),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.nombre.isEmpty ? 'Base' : b.nombre, style: context.txt.labelLarge),
            if (b.notas.isNotEmpty)
              Text('${artesanal ? 'Defensa artesanal: ' : ''}${b.notas}', style: context.txt.bodyMedium),
          ]),
        ),
        const SizedBox(width: 8),
        Wrap(spacing: 4, children: [InsigniaTH(b.th), Etiqueta(_tipos[clase] ?? b.tipo)]),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: () => abrirUrl(b.link),
            icon: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 20),
            label: const Text('Copiar en el juego'),
          ),
        ),
        const SizedBox(width: 12),
        IconButton.filledTonal(
          tooltip: 'Copiar el enlace',
          onPressed: () => copiar(context, b.link, aviso: 'Enlace copiado'),
          icon: const Icon(PhosphorIconsRegular.copy),
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
      ]),
    ]);
  }
}
