-- Pollos Hermanos — tablas de las mejoras de la fase 2
-- Este soy yo / Mi perfil y metas, plan de guerra, anuncios, push y avisos.

-- ───────────── Este soy yo: vínculo usuario ↔ jugador ─────────────
create table perfiles (
  user_id  uuid primary key references auth.users on delete cascade,
  tag      text not null,               -- tag de su cuenta principal; sin unique: varios teléfonos
                                        -- o una sesión anónima nueva pueden reclamar el mismo tag
  creado   timestamptz not null default now()
);
create index on perfiles (tag);

-- ───────────── Mi perfil y metas ─────────────
create table metas (
  id        bigserial primary key,
  user_id   uuid not null references auth.users on delete cascade,
  tipo      text not null,               -- p. ej. 'th', 'heroe', 'donadas', 'estrellas_guerra'
  detalle   jsonb not null default '{}', -- {heroe: 'Rey Bárbaro', nivel: 90}
  objetivo  numeric not null,
  creada    timestamptz not null default now(),
  cumplida  timestamptz
);
create index on metas (user_id);

-- ───────────── Plan de guerra interactivo ─────────────
create table plan_guerra (
  guerra_id       text not null references guerras on delete cascade,
  posicion_rival  int not null,
  tag             text not null,         -- quién ataca esa base
  nota            text default '',
  actualizado     timestamptz not null default now(),
  primary key (guerra_id, posicion_rival)
);

-- ───────────── Anuncios ─────────────
create table anuncios (
  id      bigserial primary key,
  autor   uuid references auth.users on delete set null,
  titulo  text not null,
  texto   text not null default '',
  fijado  boolean not null default false,
  creado  timestamptz not null default now()
);
create index on anuncios (fijado desc, creado desc);

-- ───────────── Push y avisos ─────────────
create table push_tokens (
  token       text primary key,          -- token de FCM
  user_id     uuid not null references auth.users on delete cascade,
  plataforma  text not null check (plataforma in ('android','ios')),
  creado      timestamptz not null default now()
);
create index on push_tokens (user_id);

create table preferencias_avisos (
  user_id              uuid primary key references auth.users on delete cascade,
  guerra_horas_antes   int[] not null default '{4,1}',   -- recordatorio si no ha atacado
  capital              boolean not null default true,
  anuncios             boolean not null default true,
  no_molestar_desde    time,
  no_molestar_hasta    time
);

-- ───────────── Seguridad (RLS) ─────────────
alter table perfiles enable row level security;
create policy "propio" on perfiles for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "lideres ven" on perfiles for select using (es_lider());

alter table metas enable row level security;
create policy "propias" on metas for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table plan_guerra enable row level security;
create policy "lectura" on plan_guerra for select using (true);
create policy "lideres editan" on plan_guerra for all using (es_lider()) with check (es_lider());

alter table anuncios enable row level security;
create policy "lectura" on anuncios for select using (true);
create policy "lideres publican" on anuncios for all using (es_lider()) with check (es_lider());

alter table push_tokens enable row level security;
create policy "propios" on push_tokens for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table preferencias_avisos enable row level security;
create policy "propias" on preferencias_avisos for all using (user_id = auth.uid()) with check (user_id = auth.uid());
