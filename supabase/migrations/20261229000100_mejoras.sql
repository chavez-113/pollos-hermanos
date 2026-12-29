-- Pollos Hermanos — tablas de las mejoras de la fase 2
-- Este soy yo / Mi perfil y metas, plan de guerra, anuncios, push y avisos.
-- Idempotente: se puede correr varias veces.

-- ───────────── Este soy yo: vínculo usuario ↔ jugador ─────────────
create table if not exists perfiles (
  user_id  uuid primary key references auth.users on delete cascade,
  tag      text not null,               -- tag de su cuenta principal; sin unique: varios teléfonos
                                        -- o una sesión anónima nueva pueden reclamar el mismo tag
  creado   timestamptz not null default now()
);
create index if not exists perfiles_tag_idx on perfiles (tag);

-- ───────────── Mi perfil y metas ─────────────
create table if not exists metas (
  id        bigserial primary key,
  user_id   uuid not null references auth.users on delete cascade,
  tipo      text not null,               -- p. ej. 'th', 'heroe', 'donadas', 'estrellas_guerra'
  detalle   jsonb not null default '{}', -- {heroe: 'Rey Bárbaro', nivel: 90}
  objetivo  numeric not null,
  creada    timestamptz not null default now(),
  cumplida  timestamptz
);
create index if not exists metas_user_id_idx on metas (user_id);

-- ───────────── Plan de guerra interactivo ─────────────
create table if not exists plan_guerra (
  guerra_id       text not null references guerras on delete cascade,
  posicion_rival  int not null,
  tag             text not null,         -- quién ataca esa base
  nota            text default '',
  actualizado     timestamptz not null default now(),
  primary key (guerra_id, posicion_rival)
);

-- ───────────── Anuncios ─────────────
create table if not exists anuncios (
  id      bigserial primary key,
  autor   uuid references auth.users on delete set null,
  titulo  text not null,
  texto   text not null default '',
  fijado  boolean not null default false,
  creado  timestamptz not null default now()
);
create index if not exists anuncios_fijado_creado_idx on anuncios (fijado desc, creado desc);

-- ───────────── Push y avisos ─────────────
create table if not exists push_tokens (
  token       text primary key,          -- token de FCM
  user_id     uuid not null references auth.users on delete cascade,
  plataforma  text not null check (plataforma in ('android','ios')),
  creado      timestamptz not null default now()
);
create index if not exists push_tokens_user_id_idx on push_tokens (user_id);

create table if not exists preferencias_avisos (
  user_id              uuid primary key references auth.users on delete cascade,
  guerra_horas_antes   int[] not null default '{4,1}',   -- recordatorio si no ha atacado
  capital              boolean not null default true,
  anuncios             boolean not null default true,
  no_molestar_desde    time,
  no_molestar_hasta    time
);

-- ───────────── Seguridad (RLS) ─────────────
alter table perfiles enable row level security;
drop policy if exists "propio" on perfiles;
create policy "propio" on perfiles for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "lideres ven" on perfiles;
create policy "lideres ven" on perfiles for select using (es_lider());

alter table metas enable row level security;
drop policy if exists "propias" on metas;
create policy "propias" on metas for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table plan_guerra enable row level security;
drop policy if exists "lectura" on plan_guerra;
create policy "lectura" on plan_guerra for select using (true);
drop policy if exists "lideres editan" on plan_guerra;
create policy "lideres editan" on plan_guerra for all using (es_lider()) with check (es_lider());

alter table anuncios enable row level security;
drop policy if exists "lectura" on anuncios;
create policy "lectura" on anuncios for select using (true);
drop policy if exists "lideres publican" on anuncios;
create policy "lideres publican" on anuncios for all using (es_lider()) with check (es_lider());

alter table push_tokens enable row level security;
drop policy if exists "propios" on push_tokens;
create policy "propios" on push_tokens for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table preferencias_avisos enable row level security;
drop policy if exists "propias" on preferencias_avisos;
create policy "propias" on preferencias_avisos for all using (user_id = auth.uid()) with check (user_id = auth.uid());
