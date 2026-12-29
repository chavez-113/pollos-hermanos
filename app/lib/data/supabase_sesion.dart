import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fase 2: proyecto de Supabase, fijado al compilar (`config/<nombre>.json`).
/// Vacío = la app no usa Supabase.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_KEY');

/// Prefijo del QR de traspaso, para no aceptar cualquier QR.
const prefijoTraspaso = 'pollos-traspaso:';

/// Sesión de Supabase del teléfono: anónima para los miembros (sin cuenta visible).
class SesionSupabase {
  SesionSupabase._();
  static final instancia = SesionSupabase._();

  /// Texto de estado para Ajustes.
  final estado = ValueNotifier<String>(supabaseUrl.isEmpty ? 'Sin configurar' : 'Conectando…');

  /// Tag de "Este soy yo" (null si no ha elegido).
  final miTag = ValueNotifier<String?>(null);

  /// Si la sesión está en la tabla de líderes.
  final esLider = ValueNotifier<bool>(false);

  bool get conectada => supabaseUrl.isNotEmpty && Supabase.instance.client.auth.currentUser != null;

  SupabaseClient get _db => Supabase.instance.client;

  /// Inicia Supabase y, si el teléfono no tiene sesión, crea una anónima.
  /// Si falla, la app sigue funcionando con el Apps Script.
  Future<void> iniciar() async {
    if (supabaseUrl.isEmpty) return;
    try {
      await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
      if (_db.auth.currentSession == null) await _db.auth.signInAnonymously();
      await recargar();
    } catch (e) {
      estado.value = 'Error: $e';
    }
  }

  /// Vuelve a leer el perfil y el rol de la sesión actual.
  Future<void> recargar() async {
    final u = _db.auth.currentUser!;
    final perfil = await _db.from('perfiles').select('tag').eq('user_id', u.id).maybeSingle();
    miTag.value = perfil?['tag'] as String?;
    esLider.value = await _db.rpc('es_lider') as bool;
    estado.value = 'Sesión ${u.isAnonymous ? 'anónima' : 'con cuenta'} · ${u.id.substring(0, 8)}'
        '${esLider.value ? ' · líder' : ''}';
  }

  /// "Este soy yo": liga la sesión a un jugador del clan.
  Future<void> guardarMiTag(String tag) async {
    await _db.from('perfiles').upsert({'user_id': _db.auth.currentUser!.id, 'tag': tag});
    miTag.value = tag;
  }

  /// Teléfono viejo: código de un solo uso (10 min) para pasar la sesión.
  Future<String> crearTraspaso() async => await _db.rpc('crear_traspaso') as String;

  /// Teléfono nuevo: recibe todo lo del teléfono viejo.
  Future<void> canjearTraspaso(String codigo) async {
    await _db.rpc('canjear_traspaso', params: {'codigo': codigo.replaceFirst(prefijoTraspaso, '')});
    await recargar();
  }
}

/// Mensaje legible de un error de Supabase.
String mensajeError(Object e) => e is PostgrestException ? e.message : '$e';
