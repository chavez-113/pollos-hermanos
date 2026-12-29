# App Flutter

Paquete `hn.pollos.pollos_hermanos`. Material 3 con piel propia, modo claro y oscuro, íconos Phosphor y fuentes Rubik (títulos y números) y Figtree (texto).

## Estructura de `app/lib`

| Carpeta / archivo | Qué hay |
|---|---|
| `main.dart` | Arranque: elige el repositorio (Apps Script o demo), inicia Supabase sin bloquear y lanza la app. |
| `app.dart` | Navegación inferior de 5 pestañas (`go_router`). Mientras no hay datos muestra Cargando o Sin conexión. |
| `core/models.dart` | Modelos del JSON del Apps Script (`DatosClan`, guerras, jugadores, liga, capital…). |
| `core/logica.dart` | Reglas compartidas, como el semáforo verde, amarillo, rojo o gris. |
| `core/theme.dart` | Colores y tipografía desde los tokens del diseño (colección `Color`, modos Claro y Oscuro). |
| `core/widgets.dart` | Componentes comunes: pantalla de pestaña, tarjetas, filas, segmentos, etc. |
| `core/format.dart`, `core/maximos.dart` | Formato de números y fechas; niveles máximos por TH. |
| `data/clan_repository.dart` | Interfaz `ClanRepository` y sus implementaciones de fase 1. |
| `data/clan_store.dart` | Estado de la app: datos, carga, errores, tema y PIN de líderes (fase 1). |
| `data/supabase_sesion.dart` | Fase 2: inicia Supabase y crea la sesión anónima. Su estado se ve en Ajustes. |
| `features/guerra/` | Guerra actual (plan de ataque, enfrentamiento), historial y bases. |
| `features/liga/` | Liga actual, rondas, alineación, historial y recomendación de alineación. |
| `features/capital/` | Fin de semana de capital e historial. |
| `features/clan/` | Resumen, novedades, altas y bajas, estadísticas. |
| `features/miembros/` | Lista con filtros, perfil, comparar y rangos. |
| `features/lideres/` | Zona de líderes: gestión y multicuentas (fase 1: entra con PIN). |
| `features/sistema/` | Ajustes y estados (cargando, sin conexión). |

Navegación: **Guerra · Liga · Capital · Clan · Miembros**. Bases queda dentro de Guerra y la zona de líderes dentro de Miembros.

## Configuración
Los valores se fijan al compilar con `--dart-define-from-file=config/<nombre>.json`:

| Clave | Para qué |
|---|---|
| `APPS_SCRIPT_URL` | URL `/exec` del Apps Script. Vacía = datos de demostración. |
| `PIN_LIDERES` | PIN de la zona de líderes en fase 1. No es seguridad real, porque el JSON es público. |
| `SUPABASE_URL` | URL del proyecto de Supabase. Vacía = la app no usa Supabase. |
| `SUPABASE_KEY` | Llave **publishable** del proyecto (pública por diseño; los permisos los pone RLS). |

Plantilla: `config/ejemplo.json`. Los reales (`lider.json`, `mio.json`) están en `.gitignore`.

## Compilar y probar
```bash
cd app
./compilar.sh lider        # APK release en ../apk/pollos-hermanos-lider.apk
```
Probar en un Android conectado por USB:
```bash
flutter build apk --debug --dart-define-from-file=config/lider.json
adb install -r --user 0 build/app/outputs/flutter-apk/app-debug.apk
adb shell am start --user 0 -n hn.pollos.pollos_hermanos/.MainActivity
```
- El release usa la llave de depuración, así que el APK debug se instala encima sin borrar datos.
- En Samsung hace falta `--user 0` (ver [notas.md](notas.md)).
- Al abrir la app con Supabase configurado se crea un usuario anónimo **en producción**.
