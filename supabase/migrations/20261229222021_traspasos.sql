-- Pollos Hermanos — pasar la sesión anónima a otro teléfono
-- El teléfono viejo genera un código de un solo uso (10 min). El teléfono nuevo, con su propia
-- sesión anónima, lo canjea y recibe todo lo del usuario viejo: perfil, metas, preferencias,
-- lugar de líder y autoría de anuncios. Los tokens de push del viejo se borran.
-- Idempotente: se puede correr varias veces.

create extension if not exists pgcrypto with schema extensions;

create table if not exists traspasos (
  codigo_hash text primary key,          -- sha256 del código; el código en claro no se guarda
  de_usuario  uuid not null references auth.users on delete cascade,
  vence       timestamptz not null default now() + interval '10 minutes',
  usado       timestamptz,
  a_usuario   uuid references auth.users on delete set null
);
create index if not exists traspasos_de_usuario_idx on traspasos (de_usuario);
create index if not exists traspasos_a_usuario_idx on traspasos (a_usuario);
alter table traspasos enable row level security;   -- sin políticas: solo vía funciones

-- Teléfono viejo: genera el código. Solo queda activo el último de cada usuario.
create or replace function crear_traspaso() returns text
language plpgsql security definer set search_path = public, extensions as $$
declare c text := upper(encode(gen_random_bytes(5), 'hex'));   -- 10 caracteres
begin
  if auth.uid() is null then raise exception 'sin sesión'; end if;
  delete from traspasos where de_usuario = auth.uid() and usado is null;
  delete from traspasos where vence < now() - interval '1 day';   -- limpieza
  insert into traspasos (codigo_hash, de_usuario) values (encode(digest(c, 'sha256'), 'hex'), auth.uid());
  return c;
end $$;

-- Teléfono nuevo: canjea el código y se queda con todo lo del usuario viejo.
create or replace function canjear_traspaso(codigo text) returns void
language plpgsql security definer set search_path = public, extensions as $$
declare
  nuevo uuid := auth.uid();
  viejo uuid;
begin
  if nuevo is null then raise exception 'sin sesión'; end if;
  update traspasos set usado = now(), a_usuario = nuevo
   where codigo_hash = encode(digest(upper(trim(codigo)), 'sha256'), 'hex')
     and usado is null and vence > now() and de_usuario <> nuevo
  returning de_usuario into viejo;
  if viejo is null then raise exception 'código inválido, usado o vencido'; end if;

  if exists (select 1 from perfiles where user_id = viejo) then
    delete from perfiles where user_id = nuevo;
    update perfiles set user_id = nuevo where user_id = viejo;
  end if;
  if exists (select 1 from preferencias_avisos where user_id = viejo) then
    delete from preferencias_avisos where user_id = nuevo;
    update preferencias_avisos set user_id = nuevo where user_id = viejo;
  end if;
  update metas set user_id = nuevo where user_id = viejo;
  delete from push_tokens where user_id = viejo;
  -- Líder: primero se agrega el nuevo y luego se quita el viejo, para no dejar el clan sin líderes
  insert into lideres (user_id, nombre) select nuevo, nombre from lideres where user_id = viejo
  on conflict (user_id) do nothing;
  delete from lideres where user_id = viejo;
  update anuncios set autor = nuevo where autor = viejo;
end $$;

revoke execute on function crear_traspaso(), canjear_traspaso(text) from public, anon;
grant execute on function crear_traspaso(), canjear_traspaso(text) to authenticated;
