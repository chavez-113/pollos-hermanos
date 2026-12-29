-- Pollos Hermanos — esquema inicial (fase 2, Supabase)
-- Basado en pollos-hermanos-apps-script/apps-script/supabase/schema.sql, con los arreglos de la revisión:
--   * Los datos de líderes (WhatsApp, prueba de colíder, multicuentas) ya no son públicos.
--   * Las vistas usan security_invoker (respetan el RLS de quien consulta).
--   * Novedades con limpieza automática (ver migración de cron).
-- Idempotente: se puede correr varias veces. Ojo: "if not exists" no agrega columnas
-- nuevas a una tabla que ya existe; los cambios de columnas van en una migración nueva.

-- ───────────── Líderes (quién puede editar) ─────────────
create table if not exists lideres (
  user_id uuid primary key references auth.users on delete cascade,
  nombre  text
);

create or replace function es_lider() returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from lideres where user_id = auth.uid()) $$;

-- ───────────── Clan (una sola fila; antes CLAN_INFO y otras propiedades) ─────────────
create table if not exists clan (
  id              int primary key default 1 check (id = 1),
  nombre          text,
  nivel           int,
  insignia        text,
  miembros        int,
  victorias       int,
  racha           int,
  liga_guerra     text,
  actualizado     timestamptz,      -- ULTIMA_ACTUALIZACION
  aportes_desde   timestamptz       -- APORTES_DESDE
);
insert into clan (id) values (1) on conflict (id) do nothing;

-- ───────────── Jugadores (hoja Miembros) ─────────────
create table if not exists jugadores (
  tag                          text primary key,
  nombre                       text not null,
  rol                          text,                 -- Líder / Colíder / Veterano / Miembro
  en_clan                      boolean not null default true,
  th                           int,
  nivel                        int,
  trofeos                      int,
  donadas                      int,
  recibidas                    int,
  victorias_multijugador       int,
  estrellas_guerra             int,
  puntos_juegos_clan           int,
  primera_vez_visto            timestamptz,
  ultima_actividad             timestamptz,
  firma                        text,                 -- uso interno: detecta cambios entre consultas
  preferencia_guerra           text,                 -- Dentro / Fuera
  aporte_capital_total         bigint,
  aporte_capital_clan          bigint default 0,
  heroes                       jsonb not null default '{}',
  ejercito                     jsonb not null default '{}',
  liga_ranked                  text,
  liga_ranked_id               int,
  liga_ranked_icono            text,
  fecha_salida                 timestamptz,
  donadas_temporada_anterior   int
);
create index if not exists jugadores_en_clan_idx on jugadores (en_clan);

-- Columnas manuales de los líderes: tabla aparte para que solo ellos las vean
create table if not exists jugadores_lideres (
  tag                    text primary key references jugadores on delete cascade,
  en_grupo_whatsapp      boolean not null default false,
  inicio_prueba_colider  date
);

create or replace view jugadores_actividad with (security_invoker = true) as
select j.*,
  floor(extract(epoch from now() - coalesce(j.ultima_actividad, j.primera_vez_visto)) / 86400)::int as dias_sin_actividad
from jugadores j;

-- ───────────── Guerras ─────────────
-- id = warTag en liga, o 'N|<preparationStartTime>|<tag rival>' en guerra normal
create table if not exists guerras (
  id                 text primary key,
  tipo               text not null check (tipo in ('Normal','Liga')),
  temporada          text,
  ronda              int,
  inicio             timestamptz,
  fin                timestamptz,
  rival              text,
  rival_tag          text,
  estado             text not null check (estado in ('Preparación','En curso','Terminada')),
  resultado          text check (resultado in ('Victoria','Empate','Derrota')),
  estrellas          int,
  estrellas_rival    int,
  destruccion        numeric(5,1),
  destruccion_rival  numeric(5,1),
  ataques            int,
  ataques_rival      int,
  tamano             int,
  rival_nivel        int,
  rival_insignia     text,
  rival_miembros     jsonb not null default '[]'   -- [[posición, TH, nombre], ...]
);
create index if not exists guerras_inicio_idx on guerras (inicio desc);
create index if not exists guerras_tipo_temporada_idx on guerras (tipo, temporada);

create table if not exists guerra_jugadores (
  guerra_id              text not null references guerras on delete cascade,
  tag                    text not null,
  nombre                 text,
  th                     int,
  posicion               int,
  ataques_usados         int default 0,
  ataques_disponibles    int,
  estrellas              int default 0,
  destruccion            numeric(5,1),
  ataques_detalle        jsonb not null default '[]', -- [[pos rival, TH rival, estrellas, %], ...]
  veces_atacado          int,
  estrellas_recibidas    int,
  destruccion_recibida   numeric(5,1),
  actualizado            timestamptz default now(),
  primary key (guerra_id, tag)
);
create index if not exists guerra_jugadores_tag_idx on guerra_jugadores (tag);

create or replace view guerra_jugadores_v with (security_invoker = true) as
select gj.*, g.tipo, g.temporada, g.estado, g.inicio, g.rival, g.resultado,
  case when g.estado = 'Terminada' then gj.ataques_disponibles - gj.ataques_usados end as ataques_perdidos
from guerra_jugadores gj join guerras g on g.id = gj.guerra_id;

-- ───────────── Liga ─────────────
create table if not exists ligas (
  temporada   text primary key,             -- '2026-10-01'
  posicion    int,
  de          int,
  liga        text,                         -- la liga EN la que se jugó (no la actual del clan)
  victorias   int,
  derrotas    int,
  empates     int,
  tabla       jsonb not null default '[]',
  inscritos   jsonb not null default '[]'
);

-- ───────────── Capital ─────────────
create table if not exists capital_fines (
  inicio     timestamptz primary key,
  fin        timestamptz,
  estado     text,
  oro        bigint default 0,
  ataques    int default 0,
  distritos  int default 0,
  raids      int default 0,
  medallas   int default 0
);

create table if not exists capital_participantes (
  inicio      timestamptz not null references capital_fines on delete cascade,
  tag         text not null,
  nombre      text,
  ataques     int default 0,
  limite      int default 0,
  oro         bigint default 0,
  actualizado timestamptz default now(),
  primary key (inicio, tag)
);

-- ───────────── Novedades y movimientos ─────────────
create table if not exists novedades (   -- tipos: entro, volvio, salio, th, rol, heroe, guerra
  id      bigserial primary key,
  fecha   timestamptz not null default now(),
  tipo    text not null,
  tag     text,
  nombre  text,
  detalle jsonb not null default '{}'
);
create index if not exists novedades_fecha_idx on novedades (fecha desc);

create table if not exists movimientos (
  id          bigserial primary key,
  fecha       timestamptz not null default now(),
  movimiento  text not null check (movimiento in ('Entró','Volvió','Se fue')),
  tag         text,
  nombre      text,
  th          int
);
create index if not exists movimientos_fecha_idx on movimientos (fecha desc);

-- ───────────── Hojas manuales de los líderes ─────────────
create table if not exists multicuentas (
  id          bigserial primary key,
  secundaria  text not null,
  principal   text not null
);

create table if not exists bases (
  id      bigserial primary key,
  th      int not null,
  tipo    text not null check (tipo in ('Guerra','Clasificatorias','Farmeo')),
  nombre  text,
  link    text not null unique,
  notas   text default '',
  imagen  text default ''
);
create index if not exists bases_th_idx on bases (th);

-- ───────────── Estado interno ─────────────
create table if not exists avisos_enviados (
  clave      text primary key,       -- '<guerra>|<horas>' o '<guerra>|fin'
  enviado_en timestamptz not null default now()
);
-- Las claves secretas (COC_API_KEY, etc.) van en Edge Functions → Secrets, no en tablas.

-- ───────────── Seguridad (RLS) ─────────────
-- Lectura pública de lo que ve todo el clan; la recolección escribe con service_role (Edge Functions).
do $$
declare t text;
begin
  foreach t in array array['clan','jugadores','guerras','guerra_jugadores','ligas','capital_fines',
    'capital_participantes','novedades','movimientos','bases'] loop
    execute format('alter table %I enable row level security', t);
    execute format('drop policy if exists "lectura" on %I', t);
    execute format('create policy "lectura" on %I for select using (true)', t);
  end loop;
end $$;

alter table lideres enable row level security;
drop policy if exists "ver propio" on lideres;
create policy "ver propio" on lideres for select using (user_id = auth.uid());

alter table avisos_enviados enable row level security;   -- sin políticas: solo service_role

-- Solo líderes: ver y editar
alter table jugadores_lideres enable row level security;
drop policy if exists "solo lideres" on jugadores_lideres;
create policy "solo lideres" on jugadores_lideres for all using (es_lider()) with check (es_lider());

alter table multicuentas enable row level security;
drop policy if exists "solo lideres" on multicuentas;
create policy "solo lideres" on multicuentas for all using (es_lider()) with check (es_lider());

drop policy if exists "lideres editan bases" on bases;
create policy "lideres editan bases" on bases for all using (es_lider()) with check (es_lider());
