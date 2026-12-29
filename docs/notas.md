# Notas y aprendizajes

Cosas no obvias que conviene recordar.

## Supabase
- **Plan gratis:**
  - **Espacio:** 500 MB de base. El esquema crece unos 10 MB al año, así que no es problema.
  - **Transferencia (egress):** unos 5 GB al mes. Es el límite real: la app debe pedir solo lo que muestra y usar la caché.
  - **Pausa:** el proyecto se pausa tras cerca de una semana sin actividad. Se reactiva desde el panel sin perder datos.
  - Confirmar los límites en la página de precios, porque pueden cambiar.
- **`apply_migration` del MCP:** pide una confirmación propia del servidor que **vence a los 10 minutos**. Si vence, no se aplica nada; se vuelve a llamar.
- **Versión de las migraciones:** al aplicar por MCP la versión es la hora del servidor, no la del archivo. Hay que renombrar el archivo (ver [decisiones.md](decisiones.md)).
- **El MCP no configura Authentication.** Interruptores como *Allow anonymous sign-ins* se cambian en el panel, y hay que tocar **Save**. Si no se guarda, la app recibe `422 anonymous_provider_disabled`.
- **`es_lider()` debe seguir ejecutable por `anon`:** las políticas de lectura de `bases`, `anuncios` y `plan_guerra` la evalúan. Si se le quita el permiso, los miembros sin sesión no podrían leer esas tablas. El WARN del panel sobre eso es intencional.
- **Llave de la app:** usar la *publishable* (`sb_publishable_…`), no la *legacy anon* (JWT). Nunca la `service_role` en la app.
- **Los proyectos nuevos no dan GRANT automáticos** a `anon`, `authenticated` ni `service_role`: solo `REFERENCES, TRIGGER, TRUNCATE`. Sin GRANT explícitos la app recibe `permission denied for table …` (42501) aunque RLS lo permita. Se arregló con `permisos_api`; cada tabla nueva debe traer los suyos.
- **`create index if not exists` necesita nombre.** Se usan los mismos nombres que Postgres genera solo (`tabla_columna_idx`), así que correr la versión idempotente sobre la base ya creada no duplica índices.

## Probar migraciones en local
Hay un Postgres 17 en podman (`docker.io/library/postgres:17-alpine`). Se levanta un contenedor desechable y se carga un *stub* mínimo de Supabase antes de las migraciones:
```sql
create role anon; create role authenticated;
create schema auth; create schema extensions;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable as
  $$ select nullif(current_setting('request.jwt.sub', true), '')::uuid $$;
grant usage on schema auth, extensions, public to anon, authenticated;
grant execute on function auth.uid() to anon, authenticated;
```
Agregar también `create role service_role bypassrls;`. **No dar GRANT a mano en las pruebas**: deben venir de las migraciones, igual que en Supabase. Por dar GRANT a mano no se detectó que faltaba `permisos_api`.

Para simular a un usuario: `set role authenticated; set request.jwt.sub = '<uuid>';`. Los roles son de todo el servidor, así que conviene un contenedor nuevo por escenario. `pg_cron` no viene en esa imagen, así que `cron.sql` no se puede probar ahí.

## Android
- **Teléfono de prueba:** Samsung SM-G990U con Android 14. Es el **teléfono viejo** del dueño del proyecto; su usuario anónimo en Supabase empieza con `1fb6bf5e`.
- **Samsung:** `adb shell pm list packages` falla con *Shell does not have permission to access user 150* (Carpeta segura). Hay que pasar `--user 0` a `pm`, `install` y `am start`.
- **Depuración USB:** la primera vez el teléfono aparece `unauthorized` hasta aceptar el aviso en pantalla.
- **Firma:** el release se firma con la llave de depuración, así que un APK debug se instala encima (`adb install -r`) sin perder datos.

## Apps Script
- Fechas en milisegundos epoch y nombres de campo en español en el JSON de `datosDashboard()`.
- Activadores: `actualizarGuerras` cada 15 min y `actualizarMiembros` cada hora.
