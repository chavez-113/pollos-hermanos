import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import '../../data/supabase_sesion.dart';

/// Ajustes: tema, datos, zona de líderes y aviso de contenido no oficial.
class AjustesPage extends StatelessWidget {
  const AjustesPage({super.key});

  static const version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final store = ClanScope.of(context);
    final sesion = SesionSupabase.instancia;
    final actualizado = store.datos?.actualizado;
    Widget seccion(String t) => Text(t, style: context.txt.titleMedium);

    return PantallaDetalle(titulo: 'Ajustes', hijos: [
      seccion('Apariencia'),
      Tarjeta(children: [
        Text('Tema', style: context.txt.labelLarge),
        const SizedBox(height: 10),
        Segmentos<ThemeMode>(
          opciones: const {ThemeMode.system: 'Sistema', ThemeMode.light: 'Claro', ThemeMode.dark: 'Oscuro'},
          valor: store.tema,
          onChanged: store.cambiarTema,
        ),
      ]),
      seccion('Datos'),
      Tarjeta(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        FilaLista(
          titulo: 'Última actualización',
          detalle: 'Cada 15 min (guerras) y cada hora (miembros). Toca para actualizar ahora.',
          icono: PhosphorIconsRegular.arrowsClockwise,
          valor: store.cargando ? 'actualizando…' : actualizado == null ? '—' : hace(actualizado),
          onTap: store.cargando
              ? null
              : () async {
                  await store.cargar(refrescar: true);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(store.error == null ? 'Actualizado' : 'No se pudo actualizar: ${store.error}')));
                  }
                },
        ),
        const Divider(),
        FilaLista(
          titulo: 'Fuente de datos',
          detalle: store.repo.origen,
          icono: PhosphorIconsRegular.link,
        ),
        const Divider(),
        ValueListenableBuilder(
          valueListenable: sesion.estado,
          builder: (_, estado, _) =>
              FilaLista(titulo: 'Supabase (fase 2)', detalle: estado, icono: PhosphorIconsRegular.database),
        ),
      ]),
      seccion('Cuenta'),
      Tarjeta(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        FilaLista(
          titulo: 'Zona de líderes',
          detalle: store.lideresDesbloqueado ? 'Desbloqueada · toca para bloquear' : 'Entrar con PIN',
          icono: store.lideresDesbloqueado ? PhosphorIconsRegular.lockOpen : PhosphorIconsRegular.lock,
          onTap: () {
            if (store.lideresDesbloqueado) {
              store.desbloquearLideres('');
            } else {
              context.go('/miembros/lideres');
            }
          },
        ),
        const Divider(),
        ValueListenableBuilder(
          valueListenable: sesion.miTag,
          builder: (_, tag, _) {
            final yo = store.datos?.miembros.where((m) => m.tag == tag).firstOrNull;
            return FilaLista(
              titulo: 'Este soy yo',
              detalle: !sesion.conectada
                  ? 'Disponible en la fase 2'
                  : tag == null
                      ? 'Toca para elegir tu cuenta'
                      : '${yo?.nombre ?? 'Cuenta'} · $tag',
              icono: PhosphorIconsRegular.userCircle,
              onTap: sesion.conectada ? () => context.go('/ajustes/yo') : null,
            );
          },
        ),
        const Divider(),
        FilaLista(
          titulo: 'Pasar a otro teléfono',
          detalle: 'Código de un solo uso para llevar tus datos',
          icono: PhosphorIconsRegular.qrCode,
          onTap: sesion.conectada ? () => context.go('/ajustes/pasar') : null,
        ),
        const Divider(),
        FilaLista(
          titulo: 'Traer de otro teléfono',
          detalle: 'Escanea el código del teléfono viejo',
          icono: PhosphorIconsRegular.scan,
          onTap: sesion.conectada ? () => context.go('/ajustes/traer') : null,
        ),
        const Divider(),
        const FilaLista(titulo: 'Avisos', detalle: 'Disponible en la fase 2', icono: PhosphorIconsRegular.bell),
      ]),
      seccion('Acerca de'),
      Tarjeta(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        FilaLista(
          titulo: 'Pollos Hermanos $version',
          detalle: 'Contenido no oficial. Esta app no está afiliada, respaldada, patrocinada ni aprobada '
              'específicamente por Supercell, y Supercell no es responsable de ella. Para más información, '
              'consulta la Política de contenido de fans de Supercell.',
          icono: PhosphorIconsRegular.info,
          onTap: () => abrirUrl('https://supercell.com/en/fan-content-policy/'),
        ),
      ]),
    ]);
  }
}
