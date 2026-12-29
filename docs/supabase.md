# Supabase (fase 2)

Proyecto en el plan gratis. El ref no se escribe en el repo; está en la configuración local del MCP y en `app/config/*.json`. **Es producción:** todo SQL se muestra antes y espera el OK.

## Migraciones

Todas son idempotentes: se pueden correr varias veces. El nombre de cada archivo usa la versión que registró Supabase al aplicarla.

| Archivo | Estado | Qué hace |
|---|---|---|
| `20261229195742_esquema_inicial.sql` | ✅ aplicada | Tablas del Apps Script, más `lideres` y `es_lider()`. Datos de líderes separados y vistas con `security_invoker`. |
| `20261229200649_mejoras.sql` | ✅ aplicada | `perfiles`, `metas`, `plan_guerra`, `anuncios`, `push_tokens`, `preferencias_avisos`. |
| `20261229211403_invitaciones_lider.sql` | ✅ aplicada | Códigos de invitación de líder y `quitar_lider`. |
| `20261229213300_ajustes_rls.sql` | ✅ aplicada | Rendimiento de RLS: `(select auth.uid())` y una política por acción. |
| `20261229222021_traspasos.sql` | ✅ aplicada | Pasar la sesión a otro teléfono. |
| `20261229223207_permisos_api.sql` | ✅ aplicada | GRANT de tablas para `anon`, `authenticated` y `service_role`. Sin esto la API no puede leer ni escribir nada. |
| `cron.sql` | ⏳ sin aplicar | Programa las Edge Functions y limpia `novedades` de más de 90 días. Va **después** de desplegar las funciones. Usa Vault para la `service_role_key`. |

## Tablas y permisos

Hay dos capas: los **GRANT** (si un rol puede tocar la tabla, en `permisos_api`) y **RLS** (qué filas). Este proyecto no da GRANT automáticos: **toda tabla nueva debe traer sus GRANT en su migración**.

| Tabla | Quién lee | Quién escribe |
|---|---|---|
| `clan`, `jugadores`, `guerras`, `guerra_jugadores`, `ligas`, `capital_fines`, `capital_participantes`, `novedades`, `movimientos` | Todos, sin sesión | Solo el backend (`service_role`) |
| `bases`, `anuncios`, `plan_guerra` | Todos, sin sesión | Líderes |
| `jugadores_lideres` (WhatsApp, prueba de colíder), `multicuentas` | Líderes | Líderes |
| `lideres` | Cada uno su fila; los líderes, todas | Solo vía funciones |
| `perfiles` (Este soy yo) | El dueño; los líderes, todos | El dueño |
| `metas`, `push_tokens`, `preferencias_avisos` | El dueño | El dueño |
| `invitaciones_lider`, `traspasos`, `avisos_enviados` | Nadie por la API | Solo vía funciones o backend |

Vistas: `jugadores_actividad` (días sin actividad) y `guerra_jugadores_v` (con datos de la guerra y ataques perdidos).

## Funciones (RPC)

| Función | Quién | Qué hace |
|---|---|---|
| `es_lider()` | Cualquiera | ¿Quien llama es líder? La usan las políticas. |
| `crear_invitacion()` | Líderes | Devuelve un código de 10 caracteres, de un solo uso, que vence en 24 h. |
| `canjear_invitacion(codigo, nombre)` | Con sesión | La sesión actual queda como líder. |
| `quitar_lider(id)` | Líderes | Quita a un líder; nunca al último. |
| `crear_traspaso()` | Con sesión | Código de 10 minutos para pasar la sesión a otro teléfono. |
| `canjear_traspaso(codigo)` | Con sesión | Mueve perfil, metas, preferencias, lugar de líder y anuncios al usuario actual. |

Los códigos se guardan como sha256; el código en claro solo lo ve quien lo generó.

## Configuración del proyecto
- **Authentication → Allow anonymous sign-ins:** activado el 2026-12-29.
- **Avisos del panel (Advisors), a 2026-12-29:** 0 WARN de rendimiento. Quedan como intencionales los WARN de seguridad de funciones `security definer` ejecutables (`es_lider`, invitaciones) y los INFO de tablas sin políticas, índices sin usar (la base está vacía) y llaves foráneas sin índice en tablas diminutas.

## Cómo aplicar una migración
1. Escribirla idempotente y probarla en local (ver [notas.md](notas.md#probar-migraciones-en-local)).
2. Mostrar el SQL completo y esperar el OK.
3. Aplicarla con `apply_migration` del MCP. El servidor pide una confirmación propia que vence a los 10 minutos.
4. Revisar con `list_migrations` y renombrar el archivo con la versión real.
5. Correr los avisos (`get_advisors`) de seguridad y rendimiento.
