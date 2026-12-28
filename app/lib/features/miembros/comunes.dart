// Piezas que comparten la lista, el perfil y Comparar.

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/logica.dart';
import '../../core/maximos.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'rangos.dart';

/// "Pulga" → "PU".
String iniciales(String nombre) {
  final t = nombre.trim();
  return t.isEmpty ? '?' : t.substring(0, t.length < 2 ? t.length : 2).toUpperCase();
}

/// "activo hace 1 h", "4 días sin actividad" o "sin datos".
String textoActividadCorto(Miembro m) {
  if (actividadSinDatos(m)) return 'sin datos de actividad';
  if (m.dias! >= 3) return '${diasTxt(m)} días sin actividad';
  return m.ultimaActividad != null ? 'activo ${hace(m.ultimaActividad!)}' : 'activo';
}

class PuntoActividad extends StatelessWidget {
  const PuntoActividad(this.nivel, {super.key});
  final Nivel nivel;

  @override
  Widget build(BuildContext context) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: colorNivel(context, nivel), shape: BoxShape.circle),
      );
}

/// Recuadro de estado: ícono, título en color y texto (el bloque "actividad" del dashboard).
class CajaEstado extends StatelessWidget {
  const CajaEstado({super.key, required this.nivel, required this.icono, required this.titulo, this.texto});
  final Nivel nivel;
  final IconData icono;
  final String titulo;
  final String? texto;

  @override
  Widget build(BuildContext context) {
    final c = colorNivel(context, nivel);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: fondoNivel(context, nivel), borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icono, color: c, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: context.txt.labelLarge!.copyWith(color: c)),
            if (texto != null && texto!.isNotEmpty) Text(texto!, style: context.txt.bodyMedium),
          ]),
        ),
      ]),
    );
  }
}

IconData iconoNivel(Nivel n) => switch (n) {
      Nivel.verde => PhosphorIconsRegular.checkCircle,
      Nivel.amarillo => PhosphorIconsRegular.warning,
      Nivel.rojo => PhosphorIconsRegular.warningOctagon,
      Nivel.gris => PhosphorIconsRegular.circleDashed,
    };

/// Ícono remoto de héroe, tropa, hechizo… (si no carga, no ocupa lugar).
class IconoJuego extends StatelessWidget {
  const IconoJuego(this.api, {super.key, this.tamano = 24});
  final String api;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final ruta = maximos[api]?.i;
    if (ruta == null || ruta.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Image.network(
        urlIconos + ruta,
        width: tamano,
        height: tamano,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Ícono de la liga de ranked (remoto, tolera fallos).
class IconoRanked extends StatelessWidget {
  const IconoRanked(this.r, {super.key, this.tamano = 18});
  final Ranked? r;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    if (r == null || r!.icono.isEmpty) return const SizedBox.shrink();
    return Image.network(r!.icono, width: tamano, height: tamano, errorBuilder: (_, _, _) => const SizedBox.shrink());
  }
}

/// Lista de requisitos: cumple · no cumple · no se puede medir todavía.
class ListaRequisitos extends StatelessWidget {
  const ListaRequisitos(this.req, {super.key});
  final List<Requisito> req;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 12, runSpacing: 6, children: [
        for (final r in req)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
              r.ok == null
                  ? PhosphorIconsRegular.circleDashed
                  : r.ok!
                      ? PhosphorIconsRegular.checkCircle
                      : PhosphorIconsRegular.xCircle,
              size: 16,
              color: r.ok == null ? context.pal.textoSuave : (r.ok! ? context.pal.victoria : context.pal.derrota),
            ),
            const SizedBox(width: 4),
            Text(r.texto,
                style: context.txt.bodyMedium!.copyWith(
                    color: r.ok == null ? null : (r.ok! ? context.pal.victoria : context.pal.derrota))),
          ]),
      ]);
}
