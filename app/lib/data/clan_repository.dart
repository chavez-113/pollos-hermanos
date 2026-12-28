import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';

/// Fuente de los datos del clan. Las pantallas solo conocen esta interfaz:
/// fase 1 → [AppsScriptRepository]; fase 2 → SupabaseRepository.
abstract class ClanRepository {
  /// Últimos datos guardados en el teléfono (null si nunca se cargaron).
  Future<DatosClan?> enCache();

  /// Datos actuales. Con [refrescar], el servidor consulta la API del juego antes de responder.
  Future<DatosClan> cargar({bool refrescar = false});

  /// Texto para Ajustes: de dónde salen los datos.
  String get origen;
}

/// Lee el JSON del Apps Script: `GET <url>?formato=json` (y `&accion=refrescar`).
class AppsScriptRepository implements ClanRepository {
  AppsScriptRepository(this.url);
  final String url;
  static const _claveCache = 'datos_clan';

  @override
  String get origen => 'Apps Script';

  @override
  Future<DatosClan?> enCache() async {
    final texto = (await SharedPreferences.getInstance()).getString(_claveCache);
    if (texto == null) return null;
    try {
      return DatosClan.fromJson(jsonDecode(texto) as Json);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<DatosClan> cargar({bool refrescar = false}) async {
    final uri = Uri.parse(url).replace(queryParameters: {
      'formato': 'json',
      if (refrescar) 'accion': 'refrescar',
    });
    // El Apps Script lee todas las hojas en cada carga y puede tardar más de un minuto;
    // refrescar además consulta la API del juego. Apps Script corta a los 6 minutos.
    final res = await http.get(uri).timeout(Duration(minutes: refrescar ? 5 : 2));
    if (res.statusCode != 200) throw Exception('El servidor respondió ${res.statusCode}');
    final texto = utf8.decode(res.bodyBytes);
    final Object? json;
    try {
      json = jsonDecode(texto);
    } on FormatException {
      throw Exception('La respuesta no es JSON. Revisa que la URL sea la del /exec publicado.');
    }
    if (json is! Map) throw Exception('La respuesta no tiene el formato esperado.');
    final datos = DatosClan.fromJson(json.cast<String, dynamic>());
    await (await SharedPreferences.getInstance()).setString(_claveCache, texto);
    return datos;
  }
}

/// Datos de ejemplo incluidos en la app, para probarla sin la URL del Apps Script.
class DemoRepository implements ClanRepository {
  @override
  String get origen => 'Datos de demostración';

  @override
  Future<DatosClan?> enCache() async => null;

  @override
  Future<DatosClan> cargar({bool refrescar = false}) async {
    final texto = await rootBundle.loadString('assets/demo.json');
    return DatosClan.fromJson(jsonDecode(texto) as Json);
  }
}
