import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';
import 'clan_repository.dart';

/// URL del /exec del Apps Script, fijada al compilar: --dart-define=APPS_SCRIPT_URL=https://...
/// Vacía = datos de demostración.
const appsScriptUrl = String.fromEnvironment('APPS_SCRIPT_URL');

/// PIN de la zona de líderes (fase 1). No es seguridad real: el JSON del /exec es público.
const pinLideres = String.fromEnvironment('PIN_LIDERES', defaultValue: '0000');

/// Estado de la app: datos del clan, carga, errores, tema y zona de líderes.
class ClanStore extends ChangeNotifier {
  ClanStore(this.repo);
  final ClanRepository repo;

  DatosClan? datos;
  bool cargando = false;

  /// Mensaje del último error al cargar (null si la última carga salió bien).
  String? error;
  ThemeMode tema = ThemeMode.system;

  /// Se desbloquea con el PIN y dura hasta cerrar la app.
  bool lideresDesbloqueado = false;

  Future<void> iniciar() async {
    final prefs = await SharedPreferences.getInstance();
    tema = ThemeMode.values.byName(prefs.getString('tema') ?? 'system');
    datos = await repo.enCache();
    notifyListeners();
    await cargar();
  }

  Future<void> cargar({bool refrescar = false}) async {
    if (cargando) return;
    cargando = true;
    notifyListeners();
    try {
      datos = await repo.cargar(refrescar: refrescar);
      error = null;
    } catch (e) {
      error = '$e'.replaceFirst('Exception: ', '');
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  Future<void> cambiarTema(ThemeMode t) async {
    tema = t;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString('tema', t.name);
  }

  bool desbloquearLideres(String pin) {
    lideresDesbloqueado = pin == pinLideres;
    notifyListeners();
    return lideresDesbloqueado;
  }
}

/// Da acceso al [ClanStore] desde cualquier widget: `ClanScope.of(context)`.
class ClanScope extends InheritedNotifier<ClanStore> {
  const ClanScope({super.key, required ClanStore store, required super.child}) : super(notifier: store);

  static ClanStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ClanScope>()!.notifier!;
}
