# Pendientes

Estado: ⏳ pendiente · 🔄 en curso · ✅ hecho (con fecha y commit).

## Fase 2 · Supabase
- 🔄 **Cambio de teléfono (traspaso):** migración aplicada el 2026-12-29 (`20261229222021_traspasos.sql`). Pantallas hechas en la app (*Pasar a otro teléfono* con QR y *Traer de otro teléfono* con cámara o código). Falta probarlo con el teléfono nuevo.
- ⏳ **Teléfono perdido o roto:** buscar una solución. Hoy un líder necesita otra invitación y un miembro pierde sus metas. Idea: "vincular con Google" como respaldo opcional.
- ✅ 2026-12-29 · **"Este soy yo"** en la app, probado en el teléfono viejo: Samuel `#UG8UQPRV` guardado en `perfiles`.
- ⏳ **Primer líder:** `insert into lideres` con el usuario del dueño. Se puede hacer en el teléfono viejo y pasarlo con el traspaso, que además sirve de prueba real.
- ⏳ **Edge Functions** `actualizar-guerras` y `actualizar-miembros`, portadas de `Codigo.gs`. Deben escribir solo lo que cambió (ver [bugs.md](bugs.md), hallazgo 4).
- ⏳ **Secretos:** `COC_API_KEY` en Edge Functions → Secrets; `service_role_key` y `project_url` en Vault.
- ⏳ **Aplicar `cron.sql`** después de las Edge Functions.
- ⏳ **`SupabaseRepository`** en la app, pidiendo solo lo que se muestra para cuidar el egress.
- ⏳ **Pantalla de Gestión** de líderes: lista, generar código y quitar.
- ⏳ "Este soy yo", metas, plan de guerra interactivo, anuncios, push (FCM), preferencias de avisos y widget.
- ⏳ **Importar el historial** del Apps Script a Supabase (guerras, ligas, capital, miembros).
- ⏳ *(Opcional)* 3 índices para las llaves foráneas sin índice (`anuncios.autor` e `invitaciones_lider`). Hoy no hace falta.

## App
- ⏳ Reemplazar el `README.md` genérico de `app/` por uno propio, o enlazar a [app.md](app.md).
- ⏳ Quitar el PIN de líderes cuando la zona use `es_lider()`.

## Diseño
- ⏳ Prototipo navegable y versión para tableta (no pedidos todavía).
- ⏳ Avisos de espaciado del `design.audit`: el diseño usa pasos de 2 px y la regla pide 4 px.

## Hecho
- ✅ 2026-12-28 · App de la fase 1 leyendo el Apps Script (`79fdb3e`).
- ✅ 2026-12-29 · Esquema de Supabase aplicado: 4 migraciones (`93dad21`, `76f23b1`, `cc53a75`, `ecff379`).
- ✅ 2026-12-29 · Sesiones anónimas activadas y probadas en el teléfono (`3197562`).
