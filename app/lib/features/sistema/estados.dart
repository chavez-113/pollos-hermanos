import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme.dart';
import '../../data/clan_store.dart';

/// Primera carga, sin datos guardados todavía.
class Cargando extends StatelessWidget {
  const Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(color: context.pal.oroSuave, shape: BoxShape.circle),
          child: Icon(PhosphorIconsDuotone.shieldStar, size: 44, color: context.pal.oro),
        ),
        const SizedBox(height: 20),
        Text('Pollos Hermanos', style: context.txt.headlineMedium),
        const SizedBox(height: 4),
        Text('Cargando los datos del clan…', style: context.txt.bodyMedium),
        const SizedBox(height: 24),
        SizedBox(width: 160, child: LinearProgressIndicator(borderRadius: BorderRadius.circular(999))),
      ]),
    );
  }
}

/// Sin datos guardados y sin poder conectarse.
class SinConexion extends StatelessWidget {
  const SinConexion({super.key, required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    final store = ClanScope.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(PhosphorIconsDuotone.wifiSlash, size: 56, color: context.pal.textoSuave),
          const SizedBox(height: 16),
          Text('Sin conexión', style: context.txt.titleLarge),
          const SizedBox(height: 8),
          Text(
            'No se pudieron cargar los datos del clan. Revisa tu conexión e inténtalo de nuevo.',
            textAlign: TextAlign.center,
            style: context.txt.bodyLarge,
          ),
          const SizedBox(height: 8),
          Text(error, textAlign: TextAlign.center, style: context.txt.bodyMedium),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: store.cargar,
            icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
            label: const Text('Reintentar'),
          ),
        ]),
      ),
    );
  }
}
