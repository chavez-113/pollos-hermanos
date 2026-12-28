import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import 'guerra_actual.dart';
import 'guerra_historial.dart';

export 'bases_page.dart' show BasesPage;
export 'guerra_historial.dart' show DetalleGuerraPage;

enum _Vista { actual, historial }

/// Pestaña Guerra: lo que pasa ahora y el historial de guerras normales.
class GuerraPage extends StatefulWidget {
  const GuerraPage({super.key});

  @override
  State<GuerraPage> createState() => _GuerraPageState();
}

class _GuerraPageState extends State<GuerraPage> {
  var _vista = _Vista.actual;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    // Las cuentas regresivas se actualizan cada 30 s
    _reloj = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _vista == _Vista.actual) setState(() {});
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ClanScope.of(context).datos!;
    // La misma guerra que va primero en la vista Actual: la que no está en preparación
    final w = d.activas.isEmpty
        ? null
        : d.activas.firstWhere((x) => !x.enPreparacion, orElse: () => d.activas.first);
    return PantallaTab(
      titulo: 'Guerra',
      subtitulo: _vista == _Vista.historial
          ? 'Historial de guerras normales'
          : w != null
              ? 'vs ${w.rival} · ${w.jugadores.length} vs ${w.jugadores.length}'
              : 'Sin guerra en curso',
      segmentos: Segmentos(
        opciones: const {_Vista.actual: 'Actual', _Vista.historial: 'Historial'},
        valor: _vista,
        onChanged: (v) => setState(() => _vista = v),
      ),
      hijos: _vista == _Vista.actual ? vistaGuerraActual(context, d) : const [HistorialGuerras()],
    );
  }
}
