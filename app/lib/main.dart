import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/clan_repository.dart';
import 'data/clan_store.dart';
import 'data/supabase_sesion.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SesionSupabase.instancia.iniciar(); // sin await: no retrasa el arranque
  final ClanRepository repo = appsScriptUrl.isEmpty ? DemoRepository() : AppsScriptRepository(appsScriptUrl);
  final store = ClanStore(repo)..iniciar();
  runApp(PollosApp(store: store));
}
