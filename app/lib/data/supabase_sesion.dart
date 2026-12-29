import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fase 2: proyecto de Supabase, fijado al compilar (`config/<nombre>.json`).
/// Vacío = la app no usa Supabase.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_KEY');

/// Estado de la sesión, para mostrarlo en Ajustes.
final estadoSupabase = ValueNotifier<String>(supabaseUrl.isEmpty ? 'Sin configurar' : 'Conectando…');

/// Inicia Supabase y, si el teléfono no tiene sesión, crea una anónima (los miembros no usan cuenta).
/// Si falla, la app sigue funcionando con el Apps Script.
Future<void> iniciarSupabase() async {
  if (supabaseUrl.isEmpty) return;
  try {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    final auth = Supabase.instance.client.auth;
    if (auth.currentSession == null) await auth.signInAnonymously();
    final u = auth.currentUser!;
    estadoSupabase.value = 'Sesión ${u.isAnonymous ? 'anónima' : 'con cuenta'} · ${u.id.substring(0, 8)}';
  } catch (e) {
    estadoSupabase.value = 'Error: $e';
  }
}
