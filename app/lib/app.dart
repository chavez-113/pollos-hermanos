import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'core/theme.dart';
import 'data/clan_store.dart';
import 'features/capital/capital_page.dart';
import 'features/clan/clan_page.dart';
import 'features/guerra/guerra_page.dart';
import 'features/liga/liga_page.dart';
import 'features/lideres/lideres_page.dart';
import 'features/miembros/miembros_page.dart';
import 'features/sistema/ajustes_page.dart';
import 'features/sistema/cuenta_pages.dart';
import 'features/sistema/estados.dart';

final router = GoRouter(
  initialLocation: '/guerra',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => ShellPrincipal(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/guerra', builder: (_, _) => const GuerraPage(), routes: [
            GoRoute(
              path: 'detalle/:indice',
              builder: (_, s) => DetalleGuerraPage(indice: int.parse(s.pathParameters['indice']!)),
            ),
            GoRoute(
              path: 'bases',
              builder: (_, s) => BasesPage(th: int.tryParse(s.uri.queryParameters['th'] ?? '')),
            ),
          ]),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/liga', builder: (_, _) => const LigaPage(), routes: [
            GoRoute(
              path: 'ronda/:temporada/:ronda',
              builder: (_, s) => RondaLigaPage(
                temporada: s.pathParameters['temporada']!,
                ronda: int.parse(s.pathParameters['ronda']!),
              ),
            ),
          ]),
        ]),
        StatefulShellBranch(routes: [GoRoute(path: '/capital', builder: (_, _) => const CapitalPage())]),
        StatefulShellBranch(routes: [GoRoute(path: '/clan', builder: (_, _) => const ClanPage())]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/miembros', builder: (_, _) => const MiembrosPage(), routes: [
            GoRoute(path: 'perfil/:tag', builder: (_, s) => PerfilPage(tag: s.pathParameters['tag']!)),
            GoRoute(
              path: 'comparar',
              builder: (_, s) => CompararPage(a: s.uri.queryParameters['a'], b: s.uri.queryParameters['b']),
            ),
            GoRoute(path: 'lideres', builder: (_, _) => const LideresPage(), routes: [
              GoRoute(path: 'multicuentas', builder: (_, _) => const MulticuentasPage()),
            ]),
          ]),
        ]),
      ],
    ),
    GoRoute(path: '/ajustes', builder: (_, _) => const AjustesPage(), routes: [
      GoRoute(path: 'yo', builder: (_, _) => const EsteSoyYoPage()),
      GoRoute(path: 'pasar', builder: (_, _) => const PasarTelefonoPage()),
      GoRoute(path: 'traer', builder: (_, _) => const TraerTelefonoPage()),
    ]),
  ],
);

class PollosApp extends StatelessWidget {
  const PollosApp({super.key, required this.store});
  final ClanStore store;

  @override
  Widget build(BuildContext context) {
    return ClanScope(
      store: store,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp.router(
          title: 'Pollos Hermanos',
          debugShowCheckedModeBanner: false,
          theme: construirTema(Brightness.light),
          darkTheme: construirTema(Brightness.dark),
          themeMode: store.tema,
          routerConfig: router,
        ),
      ),
    );
  }
}

/// Navegación inferior de 5 pestañas. Mientras no hay datos muestra Cargando o Sin conexión.
class ShellPrincipal extends StatelessWidget {
  const ShellPrincipal({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _destinos = [
    ('Guerra', PhosphorIconsRegular.sword, PhosphorIconsDuotone.sword),
    ('Liga', PhosphorIconsRegular.trophy, PhosphorIconsDuotone.trophy),
    ('Capital', PhosphorIconsRegular.castleTurret, PhosphorIconsDuotone.castleTurret),
    ('Clan', PhosphorIconsRegular.chartLineUp, PhosphorIconsDuotone.chartLineUp),
    ('Miembros', PhosphorIconsRegular.usersThree, PhosphorIconsDuotone.usersThree),
  ];

  @override
  Widget build(BuildContext context) {
    final store = ClanScope.of(context);
    final Widget cuerpo = store.datos != null
        ? shell
        : store.error != null && !store.cargando
            ? SinConexion(error: store.error!)
            : const Cargando();
    return Scaffold(
      body: cuerpo,
      bottomNavigationBar: store.datos == null
          ? null
          : NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
              destinations: [
                for (final (texto, icono, activo) in _destinos)
                  NavigationDestination(
                    icon: Icon(icono, color: context.pal.textoSuave),
                    selectedIcon: Icon(activo, color: context.pal.sobreOroSuave),
                    label: texto,
                  ),
              ],
            ),
    );
  }
}
