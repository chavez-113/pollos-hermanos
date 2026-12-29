# Arquitectura

## Piezas

| Pieza | Dónde | Qué hace |
|---|---|---|
| Apps Script (fase 1) | `pollos-hermanos-apps-script/apps-script/Codigo.gs` | Consulta la API oficial de CoC por el proxy `cocproxy.royaleapi.dev` (IP fija), guarda todo en hojas de Google y manda avisos por correo, Telegram y WhatsApp (CallMeBot). Activadores: guerras cada 15 min y miembros cada hora. |
| Dashboard web (fase 1) | `pollos-hermanos-apps-script/apps-script/Dashboard.html` | Página que sirve el mismo Apps Script. |
| Copia propia | `mi-copia/` | `Codigo.gs`, `Dashboard.html` e `Importar.gs` para una hoja propia. `Importar.gs` llena una hoja nueva con el historial de otro dashboard (una sola lectura del origen). |
| App Flutter | `app/` | App de los miembros y de los líderes. Ver [app.md](app.md). |
| Supabase (fase 2) | `supabase/` | Base de datos Postgres con RLS, sesiones anónimas y, más adelante, Edge Functions y cron. Ver [supabase.md](supabase.md). |
| Diseño | `figcraft-scripts/` + archivo FigCraft (fuera del repo) | Scripts que generan el diseño de la app en FigCraft: tokens, componentes y pantallas en claro y oscuro. |

## Fases

**Fase 1 (en uso):** la app lee el JSON del Apps Script.
```
API CoC ──(proxy)──> Apps Script ──> Hojas de Google
                          │
                          └── GET /exec?formato=json ──> App Flutter (caché local)
                              (&accion=refrescar consulta la API antes de responder)
```

**Fase 2 (en construcción):** Supabase reemplaza al Apps Script.
```
API CoC ──(proxy)──> Edge Functions (actualizar-guerras, actualizar-miembros)
                          │  programadas con pg_cron (cron.sql)
                          ▼
                     Postgres (Supabase) con RLS
                          ▲
                          └── supabase_flutter ──> App Flutter
                              miembros: sesión anónima · líderes: código de invitación
```

## Capa de datos intercambiable
Las pantallas solo conocen la interfaz `ClanRepository` (`app/lib/data/clan_repository.dart`):
- `AppsScriptRepository`: fase 1, con caché en `SharedPreferences`.
- `DemoRepository`: datos de demostración cuando no hay URL configurada.
- `SupabaseRepository`: fase 2, todavía no existe.

## Identidad (fase 2)
- **Miembros:** sesión anónima de Supabase, invisible. "Este soy yo", metas, push y preferencias quedan ligados a su `auth.uid()`.
- **Líderes:** un líder genera un código de invitación de un solo uso; quien lo canjea queda en la tabla `lideres`. `es_lider()` decide los permisos en la base de datos.
- **Cambio de teléfono:** código de traspaso de 10 minutos que mueve los datos del usuario viejo al nuevo (migración preparada, sin aplicar).

Detalle y motivos en [decisiones.md](decisiones.md).
