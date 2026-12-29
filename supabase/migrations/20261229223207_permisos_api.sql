-- Pollos Hermanos — permisos de tabla (GRANT) para la API
-- Este proyecto no da permisos automáticos a las tablas nuevas: sin GRANT, ni la app ni las
-- Edge Functions pueden leer o escribir. Los GRANT dicen si un rol puede tocar la tabla; RLS
-- sigue decidiendo qué filas. Idempotente: se puede correr varias veces.
-- Una tabla nueva debe traer sus propios GRANT en su migración.

-- ───────────── service_role (Edge Functions y backend; se salta RLS) ─────────────
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;
alter default privileges in schema public grant select, insert, update, delete on tables to service_role;
alter default privileges in schema public grant usage, select on sequences to service_role;

-- ───────────── Lectura para todos, con o sin sesión ─────────────
grant select on clan, jugadores, guerras, guerra_jugadores, ligas, capital_fines, capital_participantes,
  novedades, movimientos, bases, anuncios, plan_guerra, jugadores_actividad, guerra_jugadores_v
  to anon, authenticated;

-- ───────────── Con sesión (RLS limita a líderes o al dueño) ─────────────
grant select on lideres to authenticated;
grant insert, update, delete on bases, anuncios, plan_guerra to authenticated;   -- líderes
grant select, insert, update, delete on jugadores_lideres, multicuentas to authenticated;   -- líderes
grant select, insert, update, delete on perfiles, metas, push_tokens, preferencias_avisos to authenticated;   -- dueño
grant usage on sequence anuncios_id_seq, bases_id_seq, metas_id_seq, multicuentas_id_seq to authenticated;

-- Sin GRANT para anon ni authenticated: invitaciones_lider, traspasos y avisos_enviados
-- (solo se usan a través de funciones security definer o del backend).
