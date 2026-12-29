# Pollos Hermanos · Contexto para una sesión nueva

> Pégale este archivo a la sesión nueva o dile: "lee `~/Documents/Personal/pollos-hermanos/HANDOFF.md`".

## Sesión de origen
- **ID de sesión:** `1d25612c-2aff-4ed0-b1e9-658a9deae309`
- **Cuenta:** `acc_38cbcfd1e01f` (dai)
- **Transcripción completa:** `~/.local/share/dai/data/accounts/acc_38cbcfd1e01f/projects/-home-grupoplatinodev-Documents-Personal/1d25612c-2aff-4ed0-b1e9-658a9deae309.jsonl`
- **Fecha:** 2026-12-24
- **Sesión anterior relacionada (Piggy, otra cuenta, alias "personal"):** `8e467f25-7377-42c1-b766-e54001eb301f`, en `~/.claude/projects/-home-grupoplatinodev/`.

## Regla obligatoria (del CLAUDE.md del usuario)
**Producción: prohibido por defecto.**
- Nunca tocar producción (bases de datos, SAP, servidores, APIs, despliegues, colas, archivos), ni siquiera en solo lectura, a menos que el usuario lo pida explícitamente en ese mismo momento.
- Aunque lo pida, antes de ejecutar cualquier acción contra producción hay que mostrar exactamente qué se va a ejecutar (comando, consulta o endpoint, y entorno) y esperar su confirmación explícita. Una autorización no se extiende a otras acciones ni a sesiones posteriores.
- Si no está claro si algo es producción, tratarlo como producción y preguntar.
- Esto incluye la hoja de Google, el Apps Script desplegado (`/exec`), la API de Clash of Clans con la key real y cualquier proyecto de Supabase.

## Qué es el proyecto
Clan **Pollos Hermanos** de Clash of Clans (tag `#2JCV9C9CC`). Hoy funciona con:
- un **Google Apps Script** dentro de una hoja de cálculo, que consulta la API oficial de CoC a través del proxy `https://cocproxy.royaleapi.dev/v1` (IP fija `45.79.218.79`), guarda todo en hojas y manda avisos por correo, Telegram y WhatsApp (CallMeBot);
- un **dashboard web** (`Dashboard.html`), servido por el mismo Apps Script.

**Objetivo:** convertirlo en una **app Flutter**.

## Documentación
La documentación viva del proyecto está en [`docs/`](docs/README.md): arquitectura, app, Supabase, decisiones, notas, pendientes y bugs. Mantenerla al día en cada cambio.

## Archivos
| Qué | Ruta |
|---|---|
| Zip original | `~/Documents/Personal/pollos-hermanos-apps-script (2).zip` |
| Código descomprimido | `~/Documents/Personal/pollos-hermanos/pollos-hermanos-apps-script/apps-script/` |
| ↳ Backend Apps Script (1350 líneas) | `Codigo.gs` |
| ↳ Dashboard actual (2649 líneas) | `Dashboard.html` |
| ↳ Mismo dashboard con adaptador `fetch` al `/exec` | `web/index.html` (`API_URL` sin llenar) |
| ↳ Esquema para la fase 2 | `supabase/schema.sql` |
| Diseño en FigCraft | `~/Documents/ArtCraft/Agents/FigCraft/Pollos-Hermanos-app.figcraft` |
| Guía de diseño (tokens, tipografía, componentes → Flutter, pantallas) | `~/Documents/ArtCraft/Agents/FigCraft/Pollos-Hermanos-DESIGN.md` |
| Scripts que generan el diseño | `~/Documents/Personal/pollos-hermanos/figcraft-scripts/` |

## Decisiones del usuario
1. **Backend híbrido:**
   - **Fase 1:** la app consume el Apps Script tal como está: `GET <URL>/exec?formato=json`, y `&accion=refrescar` para el botón "actualizar", que consulta la API antes de responder. Todo lo que ya existe se hace en esta fase.
   - **Fase 2:** se migra a **Supabase** (`schema.sql`, más Edge Functions que todavía no existen) para las mejoras.
   - La app debe tener una capa de datos intercambiable: `ClanRepository`, con `AppsScriptRepository` y `SupabaseRepository`.
2. **Usuarios:** cualquier miembro entra sin cuenta, y hay una zona de líderes.
   - En la fase 1 la zona de líderes usa un PIN. No es seguridad real, porque el JSON del `/exec` es público.
   - En la fase 2 se entra con login (Google o enlace mágico).
3. **Mejoras para la fase 2:** push y recordatorios (FCM), plan de guerra interactivo, "Este soy yo" con Mi perfil y metas, muro de anuncios y widget de pantalla de inicio.
4. **Estilo:**
   - Modo claro y oscuro completos, al mismo nivel.
   - Paleta dorado más carbón (oscuro) y crema (claro).
   - Material 3 con piel propia.
   - Íconos Phosphor (`phosphor_flutter`).
   - Fuentes Rubik (títulos y números, con cifras tabulares) y Figtree (texto), ambas con `google_fonts`.

## El diseño (ya hecho)
Archivo `Pollos-Hermanos-app.figcraft`, 6 páginas:
1. **Guía y tokens:** documento con la guía, muestras de color en claro y oscuro, tipografía y 12 estilos de texto `Pollos/<estilo>`.
2. **Componentes:** 108 íconos Phosphor y 16 sets de componentes con propiedades:
   - Botón, Chip, Segmento, Etiqueta, Insignia TH, Estrellas, Avatar, Interruptor, Métrica, Progreso, Búsqueda, Sello fase, Barra de estado, Fila jugador, Fila lista y Navegación.
   - Los IDs están en `figcraft-scripts/comps.json` y `figcraft-scripts/icons.json`.
3. **Fase 1 · Claro (23 pantallas):**
   - **Guerra:** En curso, Preparación, Historial, Detalle, Bases.
   - **Liga:** Actual, Ronda, Alineación, Historial.
   - **Capital:** Fin de semana, Historial.
   - **Clan:** Resumen, Altas y bajas, Estadísticas.
   - **Miembros:** Lista, Perfil, Comparar.
   - **Líderes:** PIN, Gestión, Multicuentas.
   - **Sistema:** Cargando, Sin conexión, Ajustes.
4. **Fase 1 · Oscuro:** las mismas pantallas con la colección de variables `Color` en modo `Oscuro`.
5. **Fase 2 · Claro (9 pantallas, con el sello morado "FASE 2 · Supabase"):** Este soy yo, Login de líderes, Mi perfil y metas, Plan de guerra · Líder, Mi guerra · Miembro, Anuncios, Avisos, Push · Pantalla bloqueada, Widgets.
6. **Fase 2 · Oscuro.**

Detalles:
- **Navegación inferior:** Guerra · Liga · Capital · Clan · Miembros. Bases queda dentro de Guerra y Gestión dentro de Miembros, con candado.
- **Revisión de diseño (`design.audit`):** 0 hallazgos graves. Quedan avisos de espaciado: el diseño usa pasos de 2 px (10, 14, 18) y la regla pide 4 px.
- **Pendiente de diseño, no pedido todavía:** prototipo navegable y versión para tableta.

## Cómo usar FigCraft
- **App:** FigCraft 0.21.0, local. Se puede guardar y abrir solo dentro de `~/Documents/ArtCraft/Agents/FigCraft`.
- **MCP:** registrado en esta cuenta como `figcraft` (`figcraft-cli mcp --automation-read-root … --automation-write-root …` sobre esa carpeta). En una sesión nueva sus herramientas aparecen como `mcp__figcraft__*`.
- **Sin el MCP cargado:** usar `figcraft-scripts/fc.py`, un cliente MCP por stdio.
  - Funciones: `fc.cmd(command, **params)`, `fc.tool(name, **args)`, `fc.batch([...])` y `fc.shot(path, ids=[...], maxSize=…)` para capturas.
  - Correr con `python3` desde una copia de los scripts en el scratchpad.
- **DSL** (`ui.py` y `common.py`):
  - `F/Row/Col/T/R/E/I/Ic` y `build(spec)`.
  - Los colores van como variables (`fill={"$var": "oro"}`).
  - Las instancias se crean con `I("Set|Variante", props={...})`.
- **Errores que ya se encontraron:**
  - Un frame sin padre no acepta `sizingH="fill"`.
  - Para tener propiedad de documento hay que usar `fc.cmd("node.create", type="document", markdown=…)`, no `create_node`.
  - El documento no soporta tablas Markdown: hay que pasarlas a listas.
  - Los textos largos necesitan `sizingH="fill"` y `textAutoResize="height"` (lo corrige `wrapfix.py`).
- **Variables:** colección `Color` (modos Claro y Oscuro) y colección `Medidas` (espacios y radios).

## JSON que la app consume en la fase 1 (`datosDashboard()` en `Codigo.gs`)
Claves principales:
- **Clan y estado:** `clanTag`, `clan` (nombre, nivel, insignia, miembros, victorias, racha, ligaGuerra), `actualizado` (ms).
- **Guerras:** `activas[]` y `ultima`/`ultimaNormal` (guerras con `jugadores[]`: tag, nombre, th, pos, usados, disponibles, estrellas, destruccion, detalle, vecesAtacado, estrellasRecibidas, destruccionRecibida), `historialNormal[]` (con `marcador`), `resumenGuerras[]`, `rivales[]`.
- **Liga:** `liga`, `temporadasLiga[]`, `ligaEstado` (rondas y tabla del grupo), `ligaDetalle{ronda}`, `ligasHistorial[]`, `rosterLiga`.
- **Capital:** `capital[]` (fines de semana con participantes).
- **Miembros:** `miembros[]`, con rol, th, donadas, recibidas, días, héroes, ejército, ranked, whatsapp, pruebaDesde, donadasAnterior, aporteCapital y más; `historial{tag}`, `estrellasClan{tag}`, `degradados{tag}`.
- **Clan:** `novedades[]`, `movimientos[]`, `multicuentas[]`, `bases[]`, `aportesDesde`.

Fechas en milisegundos epoch. Los nombres de campo están en español.

## Hallazgos de la revisión del código (sin corregir)
1. `doGet` con `accion=refrescar` es público y sin límite: cualquiera puede gastar el cupo de la API (error 429). Conviene no refrescar si la última actualización tiene menos de 2 minutos.
2. `datosDashboard()` y la política RLS `lectura` del `schema.sql` exponen datos de líderes (multicuentas, WhatsApp, colíderes en prueba, degradados).
3. `guardarEstadoLiga_` guarda la liga actual del clan en la temporada que acaba de terminar: si hubo ascenso o descenso, queda la liga equivocada.
4. La hoja Guerras crece sin límite, se reescribe completa cada 15 minutos y se lee completa en cada carga.
5. `schema.sql`:
   - las vistas no tienen `security_invoker`;
   - `novedades` no tiene tope;
   - el cron trae la `service_role_key` escrita directamente en el SQL.
6. Menores: `hoja_` crea hojas al leer; `datosDashboard` lee sin lock.

## Siguientes pasos posibles
- Crear el proyecto Flutter de la fase 1:
  - tema desde los tokens de `Pollos-Hermanos-DESIGN.md`;
  - `go_router` con `StatefulShellRoute` para las 5 pestañas;
  - `AppsScriptRepository` con caché local;
  - modelos del JSON.
- Pedirle al usuario la URL `/exec`. No usarla sin su permiso explícito (ver la regla de producción).
- Fase 2: Edge Functions de Supabase (portar `actualizarGuerras` y `actualizarMiembros`), login, FCM y las tablas nuevas que faltan en `schema.sql` (anuncios, plan de guerra, vínculo usuario ↔ tag, tokens de push).
- Corregir los hallazgos 1 a 3 del Apps Script si el usuario lo pide.

## Preferencias del usuario que se vieron
- Responde en español.
- Le gusta que le pregunten las decisiones con opciones, y que le expliquen el porqué de cada opción.
- Usa las skills `simplicidad`, `commits` y `auto-tickets`.

## Supabase (fase 2) · actualizado 2026-12-29
- Proyecto **nuevo y vacío**: ref `<ref>`. Tratarlo como producción: mostrar el SQL o la función exacta y esperar el OK antes de ejecutar.
- MCP `supabase` registrado con `--scope local` para la carpeta `pollos-hermanos` (no en `.mcp.json`, porque el repo es público). Hay que autenticarse con `/mcp` → supabase.
- Migraciones aplicadas en el proyecto el 2026-12-29 (idempotentes; el nombre de cada archivo usa la versión real que registró Supabase):
  - `supabase/migrations/20261229195742_esquema_inicial.sql`: el `schema.sql` del zip con los arreglos (datos de líderes en `jugadores_lideres` y `multicuentas` solo para líderes, vistas con `security_invoker`).
  - `supabase/migrations/20261229200649_mejoras.sql`: perfiles (este soy yo), metas, plan_guerra, anuncios, push_tokens, preferencias_avisos.
  - `supabase/cron.sql`: se aplica después de las Edge Functions; usa Vault para la `service_role_key` y limpia novedades de más de 90 días.
- **Acceso (decidido 2026-12-29):** los miembros usan sesión anónima de Supabase (sin login visible; "Este soy yo", metas y push quedan en su `auth.uid()`). Los líderes entran con un **código de invitación** de un solo uso (24 h) que genera otro líder en Gestión (`20261229211403_invitaciones_lider.sql`). Nada de Google ni enlace mágico. Hay que activar "Anonymous sign-ins" en el proyecto (pedir OK). El primer líder se da de alta a mano con un `insert into lideres`.
- Falta: Edge Functions `actualizar-guerras` y `actualizar-miembros` (portar de `Codigo.gs`), login, FCM, `SupabaseRepository` en la app.
