-- Pollos Hermanos — invitaciones de líder y pantalla de Gestión
-- Los miembros usan sesión anónima. Un líder genera un código de un solo uso (24 h);
-- quien lo canjea queda como líder con su sesión actual. Sin Google ni correo.
-- Idempotente: se puede correr varias veces.

create extension if not exists pgcrypto with schema extensions;

create table if not exists invitaciones_lider (
  codigo_hash text primary key,          -- sha256 del código; el código en claro no se guarda
  creada_por  uuid references auth.users on delete set null,
  vence       timestamptz not null default now() + interval '24 hours',
  usada_por   uuid references auth.users on delete set null,
  usada       timestamptz
);
alter table invitaciones_lider enable row level security;   -- sin políticas: solo vía funciones

-- Los líderes ven la lista de líderes (pantalla Gestión)
drop policy if exists "lideres ven" on lideres;
create policy "lideres ven" on lideres for select using (es_lider());

-- Genera un código para un nuevo líder. Solo líderes.
create or replace function crear_invitacion() returns text
language plpgsql security definer set search_path = public, extensions as $$
declare c text := upper(encode(gen_random_bytes(5), 'hex'));   -- 10 caracteres
begin
  if not es_lider() then raise exception 'solo líderes'; end if;
  insert into invitaciones_lider (codigo_hash, creada_por)
  values (encode(digest(c, 'sha256'), 'hex'), auth.uid());
  return c;
end $$;

-- Canjea un código: la sesión actual queda como líder.
create or replace function canjear_invitacion(codigo text, nombre text) returns void
language plpgsql security definer set search_path = public, extensions as $$
begin
  if auth.uid() is null then raise exception 'sin sesión'; end if;
  update invitaciones_lider set usada_por = auth.uid(), usada = now()
   where codigo_hash = encode(digest(upper(trim(codigo)), 'sha256'), 'hex')
     and usada is null and vence > now();
  if not found then raise exception 'código inválido, usado o vencido'; end if;
  insert into lideres (user_id, nombre) values (auth.uid(), nombre)
  on conflict (user_id) do update set nombre = excluded.nombre;
end $$;

-- Quita a un líder. Solo líderes, y nunca al último.
create or replace function quitar_lider(id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not es_lider() then raise exception 'solo líderes'; end if;
  lock table lideres in share row exclusive mode;   -- dos bajas a la vez no dejan el clan sin líderes
  if (select count(*) from lideres where user_id <> id) = 0 then
    raise exception 'no se puede quitar al último líder';
  end if;
  delete from lideres where user_id = id;
end $$;

revoke execute on function crear_invitacion(), canjear_invitacion(text, text), quitar_lider(uuid)
  from public, anon;
grant execute on function crear_invitacion(), canjear_invitacion(text, text), quitar_lider(uuid)
  to authenticated;
