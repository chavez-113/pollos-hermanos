// Prueba de humo: abre cada pantalla con assets/demo.json, en claro y oscuro, y falla si alguna lanza una excepción
// (errores de tipos, desbordes de layout, etc.). Correr: flutter test test/smoke_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pollos_hermanos/app.dart';
import 'package:pollos_hermanos/core/models.dart';
import 'package:pollos_hermanos/data/clan_repository.dart';
import 'package:pollos_hermanos/data/clan_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RepoDemo implements ClanRepository {
  RepoDemo(this.datos);
  final DatosClan datos;

  @override
  String get origen => 'Prueba';

  @override
  Future<DatosClan?> enCache() async => datos;

  @override
  Future<DatosClan> cargar({bool refrescar = false}) async => datos;
}

void main() {
  final json = jsonDecode(File('assets/demo.json').readAsStringSync()) as Json;
  final datos = DatosClan.fromJson(json);
  final temporada = datos.liga!.temporada;
  final tag = Uri.encodeComponent(datos.miembros.first.tag);

  final rutas = [
    '/guerra',
    '/guerra/detalle/0',
    '/guerra/bases?th=15',
    '/liga',
    '/liga/ronda/$temporada/0',
    '/capital',
    '/clan',
    '/miembros',
    '/miembros/perfil/$tag',
    '/miembros/comparar',
    '/miembros/lideres',
    '/miembros/lideres/multicuentas',
    '/ajustes',
  ];

  setUpAll(() {
    // Sin red en las pruebas: las fuentes caen a la del sistema de pruebas
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  for (final tema in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('todas las pantallas abren sin errores (${tema.name})', (tester) async {
      SharedPreferences.setMockInitialValues({'tema': tema.name});
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // google_fonts avisa con un error asíncrono cuando no puede descargar una fuente: se ignora solo ese caso
      // Guarda dónde ocurrió cada error (archivo:línea en lib/) para mostrarlo en el mensaje de la prueba
      final onError = FlutterError.onError;
      final donde = <String>[];
      FlutterError.onError = (d) {
        if ('${d.exception}'.contains('GoogleFonts') || '${d.exception}'.contains('allowRuntimeFetching')) return;
        donde.addAll(d.toString().split('\n').where((l) => l.contains('lib/')).map((l) => l.trim()).take(3));
        onError?.call(d);
      };
      addTearDown(() => FlutterError.onError = onError);

      final store = ClanStore(RepoDemo(datos));
      await store.iniciar();
      await tester.pumpWidget(PollosApp(store: store));
      await tester.pump(const Duration(seconds: 1));

      for (final ruta in rutas) {
        router.go(ruta);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final error = tester.takeException();
        expect(error, isNull, reason: 'La ruta $ruta lanzó: $error\n${donde.join('\n')}');
        donde.clear();
      }
      router.go('/guerra');
      await tester.pump();
    });
  }
}
