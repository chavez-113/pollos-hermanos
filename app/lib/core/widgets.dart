// Componentes del diseño (página "Componentes" de Pollos-Hermanos-app.figcraft), compartidos por todas las pantallas.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/clan_store.dart';
import 'format.dart';
import 'logica.dart';
import 'theme.dart';

const margen = 20.0, separacion = 16.0;

// ─── Colores por estado ───
Color colorNivel(BuildContext c, Nivel n) => switch (n) {
  Nivel.verde => c.pal.victoria,
  Nivel.amarillo => c.pal.aviso,
  Nivel.rojo => c.pal.derrota,
  Nivel.gris => c.pal.textoSuave,
};

Color fondoNivel(BuildContext c, Nivel n) => switch (n) {
  Nivel.verde => c.pal.victoriaSuave,
  Nivel.amarillo => c.pal.avisoSuave,
  Nivel.rojo => c.pal.derrotaSuave,
  Nivel.gris => c.pal.superficiePresionada,
};

// ─── Acciones ───
Future<void> copiar(BuildContext context, String texto, {String aviso = 'Copiado'}) async {
  await Clipboard.setData(ClipboardData(text: texto));
  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(aviso)));
  }
}

Future<void> abrirUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

Future<void> enviarWhatsApp(String texto) => abrirUrl('https://wa.me/?text=${Uri.encodeComponent(texto)}');

void abrirPerfil(BuildContext context, String tag) => context.push('/miembros/perfil/${Uri.encodeComponent(tag)}');

// ─── Estructura de pantalla ───

/// Pantalla de una pestaña: cabecera (POLLOS HERMANOS, título, subtítulo, actualizar y ajustes),
/// segmentos opcionales y la lista de tarjetas. Tirar hacia abajo vuelve a cargar.
class PantallaTab extends StatelessWidget {
  const PantallaTab({super.key, required this.titulo, this.subtitulo, this.segmentos, required this.hijos});
  final String titulo;
  final String? subtitulo;
  final Widget? segmentos;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    final store = ClanScope.of(context);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: store.cargar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(margen, 12, margen, 32),
          children: [
            Cabecera(titulo: titulo, subtitulo: subtitulo),
            if (store.error != null && store.datos != null) ...[
              const SizedBox(height: 12),
              AvisoSinConexion(error: store.error!, actualizado: store.datos!.actualizado),
            ],
            if (segmentos != null) ...[const SizedBox(height: 16), segmentos!],
            for (final h in hijos) ...[const SizedBox(height: separacion), h],
          ],
        ),
      ),
    );
  }
}

class Cabecera extends StatelessWidget {
  const Cabecera({super.key, required this.titulo, this.subtitulo, this.volver = false});
  final String titulo;
  final String? subtitulo;
  final bool volver;

  @override
  Widget build(BuildContext context) {
    final store = ClanScope.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('POLLOS HERMANOS', style: Estilos.over(context.pal.oro)),
              const SizedBox(height: 2),
              Text(titulo, style: context.txt.headlineMedium),
              if (subtitulo != null) ...[const SizedBox(height: 2), Text(subtitulo!, style: context.txt.bodyMedium)],
            ],
          ),
        ),
        BotonRedondo(
          icono: PhosphorIconsRegular.arrowsClockwise,
          tooltip: 'Actualizar desde el juego',
          girando: store.cargando,
          onTap: () async {
            await store.cargar(refrescar: true);
            if (context.mounted && store.error == null) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Actualizado')));
            }
          },
        ),
        const SizedBox(width: 8),
        BotonRedondo(icono: PhosphorIconsRegular.gearSix, tooltip: 'Ajustes', onTap: () => context.push('/ajustes')),
      ],
    );
  }
}

class BotonRedondo extends StatelessWidget {
  const BotonRedondo({super.key, required this.icono, required this.onTap, this.tooltip, this.girando = false});
  final IconData icono;
  final VoidCallback onTap;
  final String? tooltip;
  final bool girando;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: context.pal.superficie,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: girando ? null : onTap,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: girando
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: context.pal.oro),
                    )
                  : Icon(icono, size: 20, color: context.pal.texto),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra de "sin conexión" cuando hay datos guardados pero la última carga falló.
class AvisoSinConexion extends StatelessWidget {
  const AvisoSinConexion({super.key, required this.error, this.actualizado});
  final String error;
  final DateTime? actualizado;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: context.pal.infoSuave, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(PhosphorIconsRegular.wifiSlash, size: 18, color: context.pal.info),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sin conexión. Mostrando los datos guardados${actualizado != null ? ' (${hace(actualizado!)})' : ''}.',
              style: context.txt.labelMedium!.copyWith(color: context.pal.info),
            ),
          ),
        ],
      ),
    );
  }
}

/// Segmentos tipo píldora (Actual / Historial ...).
class Segmentos<T> extends StatelessWidget {
  const Segmentos({super.key, required this.opciones, required this.valor, required this.onChanged});
  final Map<T, String> opciones;
  final T valor;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.pal.superficie,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.pal.borde),
      ),
      child: Row(
        children: [
          for (final e in opciones.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: e.key == valor ? context.pal.oroSuave : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    e.value,
                    style: context.txt.labelMedium!.copyWith(
                      color: e.key == valor ? context.pal.sobreOroSuave : context.pal.textoSuave,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tarjeta del diseño (superficie, radio 16, padding 16).
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, this.titulo, this.accion, this.color, required this.children, this.padding});
  final String? titulo;
  final Widget? accion;
  final Color? color;
  final List<Widget> children;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    // Material (no Container) para que las filas tocables y los desplegables pinten bien sobre la tarjeta
    return Material(
      color: color ?? context.pal.superficie,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (titulo != null) ...[
              Row(
                children: [
                  Expanded(child: Text(titulo!, style: context.txt.titleMedium)),
                  if (accion != null) accion!,
                ],
              ),
              const SizedBox(height: 12),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Título de sección fuera de tarjeta ("Alineación" + acción a la derecha).
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.accion});
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(texto, style: context.txt.titleLarge)),
      if (accion != null) accion!,
    ],
  );
}

/// Texto de ayuda pequeño dentro de una tarjeta.
class Nota extends StatelessWidget {
  const Nota(this.texto, {super.key, this.color});
  final String texto;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(texto, style: context.txt.bodyMedium!.copyWith(color: color)),
  );
}

/// Número grande con su etiqueta debajo.
class Metrica extends StatelessWidget {
  const Metrica({super.key, required this.valor, required this.etiqueta, this.color, this.grande = false});
  final String valor, etiqueta;
  final Color? color;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.pal.texto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(valor, style: grande ? Estilos.hero(c) : Estilos.numL(c)),
        const SizedBox(height: 2),
        Text(etiqueta, style: context.txt.labelSmall),
      ],
    );
  }
}

/// Fila de métricas repartidas a lo ancho.
class FilaMetricas extends StatelessWidget {
  const FilaMetricas(this.metricas, {super.key});
  final List<Metrica> metricas;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [for (final m in metricas) Expanded(child: m)],
  );
}

enum TipoEtiqueta { victoria, derrota, empate, enCurso, preparacion, perdido, completo, neutra }

/// Etiqueta de estado (chip pequeño no interactivo).
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, this.tipo = TipoEtiqueta.neutra, this.icono});
  final String texto;
  final TipoEtiqueta tipo;
  final IconData? icono;

  /// Etiqueta según el resultado del marcador ('victoria', 'derrota', 'empate').
  factory Etiqueta.resultado(String resultado) => switch (resultado) {
    'victoria' => const Etiqueta('Victoria', tipo: TipoEtiqueta.victoria, icono: PhosphorIconsRegular.trophy),
    'derrota' => const Etiqueta('Derrota', tipo: TipoEtiqueta.derrota, icono: PhosphorIconsRegular.skull),
    'empate' => const Etiqueta('Empate', tipo: TipoEtiqueta.empate, icono: PhosphorIconsRegular.handshake),
    _ => const Etiqueta('Sin marcador'),
  };

  /// Etiqueta según el estado de la guerra.
  factory Etiqueta.estado(String estado) => switch (estado) {
    'En curso' => const Etiqueta('En curso', tipo: TipoEtiqueta.enCurso, icono: PhosphorIconsRegular.sword),
    'Preparación' => const Etiqueta('Preparación', tipo: TipoEtiqueta.preparacion, icono: PhosphorIconsRegular.clock),
    _ => Etiqueta(estado),
  };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (fondo, color) = switch (tipo) {
      TipoEtiqueta.victoria || TipoEtiqueta.completo => (p.victoriaSuave, p.victoria),
      TipoEtiqueta.derrota || TipoEtiqueta.perdido => (p.derrotaSuave, p.derrota),
      TipoEtiqueta.empate || TipoEtiqueta.preparacion => (p.infoSuave, p.info),
      TipoEtiqueta.enCurso => (p.avisoSuave, p.aviso),
      TipoEtiqueta.neutra => (p.oroSuave, p.sobreOroSuave),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[Icon(icono, size: 14, color: color), const SizedBox(width: 4)],
          Text(texto, style: context.txt.labelSmall!.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// "TH15" sobre oro suave.
class InsigniaTH extends StatelessWidget {
  const InsigniaTH(this.th, {super.key});
  final int th;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: context.pal.oroSuave, borderRadius: BorderRadius.circular(6)),
    child: Text('TH$th', style: context.txt.labelSmall!.copyWith(color: context.pal.sobreOroSuave)),
  );
}

/// Estrellas ganadas (fill) y por ganar (regular).
class Estrellas extends StatelessWidget {
  const Estrellas(this.n, {super.key, this.total = 3, this.tamano = 16});
  final int n, total;
  final double tamano;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < total; i++)
        Icon(
          i < n ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
          size: tamano,
          color: i < n ? context.pal.oro : context.pal.borde,
        ),
    ],
  );
}

/// Círculo con la posición en el mapa (o un número de orden).
class AvatarPos extends StatelessWidget {
  const AvatarPos(this.texto, {super.key, this.fondo, this.color});
  final String texto;
  final Color? fondo, color;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: fondo ?? context.pal.oroSuave, shape: BoxShape.circle),
    child: Text(texto, style: Estilos.num(color ?? context.pal.sobreOroSuave).copyWith(fontSize: 13)),
  );
}

/// Fila de jugador: posición, nombre + TH, detalle y lo que va a la derecha. Tocarla abre su perfil.
class FilaJugador extends StatelessWidget {
  const FilaJugador({
    super.key,
    required this.tag,
    required this.nombre,
    this.th,
    this.pos,
    this.detalle,
    this.detalleColor,
    this.extra,
    this.derecha,
    this.onTap,
  });
  final String tag, nombre;
  final int? th;
  final String? pos, detalle;
  final Color? detalleColor;

  /// Líneas adicionales bajo el detalle.
  final List<Widget>? extra;
  final Widget? derecha;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? (tag.isEmpty ? null : () => abrirPerfil(context, tag)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (pos != null) ...[AvatarPos(pos!), const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(nombre, style: context.txt.labelLarge),
                      if (th != null) InsigniaTH(th!),
                    ],
                  ),
                  if (detalle != null) Text(detalle!, style: context.txt.bodyMedium!.copyWith(color: detalleColor)),
                  ...?extra,
                ],
              ),
            ),
            if (derecha != null) ...[const SizedBox(width: 8), derecha!],
          ],
        ),
      ),
    );
  }
}

/// Lista de filas separadas por divisores.
class ListaFilas extends StatelessWidget {
  const ListaFilas(this.filas, {super.key});
  final List<Widget> filas;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < filas.length; i++) ...[if (i > 0) const Divider(), filas[i]],
    ],
  );
}

/// Texto de valor a la derecha de una fila (estrellas, oro, %).
class ValorDerecha extends StatelessWidget {
  const ValorDerecha(this.valor, {super.key, this.detalle, this.color});
  final String valor;
  final String? detalle;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(valor, style: Estilos.num(color ?? context.pal.texto)),
      if (detalle != null) Text(detalle!, style: context.txt.labelSmall),
    ],
  );
}

/// Fila de lista (Ajustes, menús): ícono, título, detalle y flecha o valor.
class FilaLista extends StatelessWidget {
  const FilaLista({super.key, required this.titulo, this.detalle, this.icono, this.valor, this.onTap, this.final_});
  final String titulo;
  final String? detalle, valor;
  final IconData? icono;
  final VoidCallback? onTap;
  final Widget? final_;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            if (icono != null) ...[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: context.pal.oroSuave, borderRadius: BorderRadius.circular(12)),
                child: Icon(icono, size: 18, color: context.pal.sobreOroSuave),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: context.txt.labelLarge),
                  if (detalle != null) Text(detalle!, style: context.txt.bodyMedium),
                ],
              ),
            ),
            if (valor != null) Text(valor!, style: Estilos.num(context.pal.textoSuave)),
            if (final_ != null) final_!,
            if (valor == null && final_ == null && onTap != null)
              Icon(PhosphorIconsRegular.caretRight, size: 18, color: context.pal.textoSuave),
          ],
        ),
      ),
    );
  }
}

/// Barra de progreso del diseño (pista de borde, relleno oro u otro color).
class BarraProgreso extends StatelessWidget {
  const BarraProgreso(this.valor, {super.key, this.color, this.alto = 8});
  final double valor;
  final Color? color;
  final double alto;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: LinearProgressIndicator(
      value: valor.isNaN ? 0 : valor.clamp(0, 1),
      minHeight: alto,
      color: color ?? context.pal.oro,
      backgroundColor: context.pal.borde,
    ),
  );
}

/// "Copiar para el chat" + WhatsApp, para todo lo que se pega en el chat del clan.
class BotonesCompartir extends StatelessWidget {
  const BotonesCompartir(this.texto, {super.key, this.etiqueta = 'Copiar para el chat'});
  final String texto, etiqueta;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: () => copiar(context, texto),
          icon: const Icon(PhosphorIconsRegular.copy, size: 20),
          label: Text(etiqueta),
        ),
      ),
      const SizedBox(width: 12),
      IconButton.filledTonal(
        tooltip: 'Enviar por WhatsApp',
        onPressed: () => enviarWhatsApp(texto),
        icon: const Icon(PhosphorIconsRegular.whatsappLogo),
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    ],
  );
}

/// Estado vacío dentro de una tarjeta.
class Vacio extends StatelessWidget {
  const Vacio(this.texto, {super.key, this.icono = PhosphorIconsRegular.smileyBlank, this.color});
  final String texto;
  final IconData icono;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.pal.textoSuave;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(icono, size: 32, color: c),
          const SizedBox(height: 8),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: context.txt.bodyLarge!.copyWith(color: c),
          ),
        ],
      ),
    );
  }
}

/// Filtros tipo chip en una fila deslizable.
class Filtros<T> extends StatelessWidget {
  const Filtros({super.key, required this.opciones, required this.valor, required this.onChanged});
  final Map<T, String> opciones;
  final T valor;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final e in opciones.entries) ...[
          FilterChip(label: Text(e.value), selected: e.key == valor, onSelected: (_) => onChanged(e.key)),
          const SizedBox(width: 8),
        ],
      ],
    ),
  );
}

/// Desplegable de sección ("Ya atacaron (12)") sin bordes de ExpansionTile.
class Desplegable extends StatelessWidget {
  const Desplegable({super.key, required this.titulo, required this.children, this.abierto = false});
  final String titulo;
  final List<Widget> children;
  final bool abierto;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      initiallyExpanded: abierto,
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      title: Text(titulo, style: context.txt.labelLarge),
      iconColor: context.pal.oro,
      collapsedIconColor: context.pal.textoSuave,
      children: children,
    ),
  );
}

/// Gráfico de barras simple (participación, oro de la capital...). Tocar una barra muestra su valor.
class GraficoBarras extends StatelessWidget {
  const GraficoBarras({
    super.key,
    required this.valores,
    required this.etiquetas,
    this.maximo,
    this.colores,
    this.formato,
    this.alto = 140,
  });
  final List<double> valores;
  final List<String> etiquetas;
  final double? maximo;
  final List<Color>? colores;
  final String Function(double v, int i)? formato;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final max = maximo ?? valores.fold<double>(0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: alto + 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < valores.length; i++)
            Expanded(
              child: Tooltip(
                message: formato?.call(valores[i], i) ?? decimal(valores[i], 0),
                triggerMode: TooltipTriggerMode.tap,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: max > 0 ? (valores[i] / max * alto).clamp(2, alto) : 2,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: colores != null ? colores![i] : context.pal.oro,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      etiquetas[i],
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: context.txt.labelSmall!.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pantalla secundaria (Perfil, Detalle, Bases...): AppBar con volver y lista con el mismo espaciado.
class PantallaDetalle extends StatelessWidget {
  const PantallaDetalle({super.key, required this.titulo, required this.hijos, this.acciones});
  final String titulo;
  final List<Widget> hijos;
  final List<Widget>? acciones;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo), actions: acciones),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(margen, 4, margen, 32),
        children: [
          for (var i = 0; i < hijos.length; i++) ...[if (i > 0) const SizedBox(height: separacion), hijos[i]],
        ],
      ),
    );
  }
}
