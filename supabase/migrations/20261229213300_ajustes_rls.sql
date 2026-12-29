-- Pollos Hermanos — ajustes de rendimiento en las políticas RLS (avisos de Supabase)
-- Los permisos no cambian; solo cómo se escriben las políticas:
--   1. auth.uid() y es_lider() van dentro de (select ...): se calculan una vez por consulta, no por fila.
--   2. Una sola política permisiva por acción: las de líderes ya no usan "for all" (que también
--      cubría select) y las dos de lectura de lideres y perfiles se unen con "or".
-- Idempotente: se puede correr varias veces.

-- ───────────── Líderes ─────────────
drop policy if exists "ver propio" on lideres;
drop policy if exists "lideres ven" on lideres;
drop policy if exists "ver" on lideres;
create policy "ver" on lideres for select
  using (user_id = (select auth.uid()) or (select es_lider()));

-- ───────────── Tablas que lee todo el clan y editan los líderes ─────────────
do $$
declare t text;
begin
  foreach t in array array['bases','anuncios','plan_guerra'] loop
    execute format('drop policy if exists "lideres editan bases" on %I', t);
    execute format('drop policy if exists "lideres publican" on %I', t);
    execute format('drop policy if exists "lideres editan" on %I', t);
    execute format('drop policy if exists "lideres insertan" on %I', t);
    execute format('drop policy if exists "lideres actualizan" on %I', t);
    execute format('drop policy if exists "lideres borran" on %I', t);
    execute format('create policy "lideres insertan" on %I for insert with check ((select es_lider()))', t);
    execute format('create policy "lideres actualizan" on %I for update using ((select es_lider())) with check ((select es_lider()))', t);
    execute format('create policy "lideres borran" on %I for delete using ((select es_lider()))', t);
  end loop;
end $$;
-- (la política "lectura" de estas tablas no cambia)

-- ───────────── Solo líderes ─────────────
drop policy if exists "solo lideres" on jugadores_lideres;
create policy "solo lideres" on jugadores_lideres for all
  using ((select es_lider())) with check ((select es_lider()));

drop policy if exists "solo lideres" on multicuentas;
create policy "solo lideres" on multicuentas for all
  using ((select es_lider())) with check ((select es_lider()));

-- ───────────── Perfiles: el dueño todo; los líderes, leer ─────────────
drop policy if exists "propio" on perfiles;
drop policy if exists "lideres ven" on perfiles;
drop policy if exists "ver" on perfiles;
drop policy if exists "propio inserta" on perfiles;
drop policy if exists "propio actualiza" on perfiles;
drop policy if exists "propio borra" on perfiles;
create policy "ver" on perfiles for select
  using (user_id = (select auth.uid()) or (select es_lider()));
create policy "propio inserta" on perfiles for insert with check (user_id = (select auth.uid()));
create policy "propio actualiza" on perfiles for update
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "propio borra" on perfiles for delete using (user_id = (select auth.uid()));

-- ───────────── Datos de cada usuario ─────────────
drop policy if exists "propias" on metas;
create policy "propias" on metas for all
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

drop policy if exists "propios" on push_tokens;
create policy "propios" on push_tokens for all
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

drop policy if exists "propias" on preferencias_avisos;
create policy "propias" on preferencias_avisos for all
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
