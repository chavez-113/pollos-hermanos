-- Pollos Hermanos — esquema para Supabase (Postgres)
-- Reemplaza las hojas de Google Sheets y las propiedades del script de Codigo.gs.
-- Ejecutar en el SQL Editor de Supabase. Las columnas "(manual)" las editan los líderes desde la app.

-- ───────────── Líderes (quién puede editar) ─────────────
create table lideres (
  user_id uuid primary key references auth.users on delete cascade,
  nombre  text
);

create function es_lider() returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from lideres where user_id = auth.uid()) $$;

-- ───────────── Clan (una sola fila; antes CLAN_INFO y otras propiedades) ─────────────
create table clan (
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
insert into clan (id) values (1);

-- ───────────── Jugadores (hoja Miembros) ─────────────
create table jugadores (
  tag                          text primary key,
  nombre                       text not null,
  rol                          text,                 -- Líder / Colíder / Veterano / Miembro
  en_clan                      boolean not null default true,   -- antes "Estado"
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
  aporte_capital_total         bigint,               -- total del juego
  aporte_capital_clan          bigint default 0,     -- solo dentro de Pollos Hermanos
  heroes                       jsonb not null default '{}',
  ejercito                     jsonb not null default '{}',
  liga_ranked                  text,
  liga_ranked_id               int,
  liga_ranked_icono            text,
  fecha_salida                 timestamptz,
  donadas_temporada_anterior   int,
  en_grupo_whatsapp            boolean not null default false,  -- (manual)
  inicio_prueba_colider        date                             -- (manual)
);
create index on jugadores (en_clan);

-- Días sin actividad: antes una columna calculada en la hoja
create view jugadores_actividad as
select j.*,
  floor(extract(epoch from now() - coalesce(j.ultima_actividad, j.primera_vez_visto)) / 86400)::int as dias_sin_actividad
from jugadores j;

-- ───────────── Guerras (hojas Guerras + Resultados + RIVALES + LIGA_DETALLE_*) ─────────────
-- id = warTag en liga, o 'N|<preparationStartTime>|<tag rival>' en guerra normal (la antigua "Clave")
create table guerras (
  id                 text primary key,
  tipo               text not null check (tipo in ('Normal','Liga')),
  temporada          text,                  -- liga: '2026-10-01'; normal: '2026-10'
  ronda              int,                   -- solo liga (0 = primera ronda)
  inicio             timestamptz,           -- inicio de la batalla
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
  -- Alineación del rival mientras la guerra está activa: [[posición, TH, nombre], ...]
  rival_nivel        int,
  rival_insignia     text,
  rival_miembros     jsonb not null default '[]'
);
create index on guerras (inicio desc);
create index on guerras (tipo, temporada);

-- Una fila por jugador y guerra (antes una fila de la hoja Guerras)
create table guerra_jugadores (
  guerra_id              text not null references guerras on delete cascade,
  tag                    text not null,
  nombre                 text,
  th                     int,
  posicion               int,
  ataques_usados         int default 0,
  ataques_disponibles    int,
  estrellas              int default 0,
  destruccion            numeric(5,1),               -- promedio de sus ataques
  ataques_detalle        jsonb not null default '[]', -- [[pos rival, TH rival, estrellas, %], ...]
  veces_atacado          int,                         -- defensa (null en preparación)
  estrellas_recibidas    int,
  destruccion_recibida   numeric(5,1),
  actualizado            timestamptz default now(),
  primary key (guerra_id, tag)
);
create index on guerra_jugadores (tag);

-- "Ataques perdidos" = disponibles - usados, pero solo cuenta si la guerra terminó
create view guerra_jugadores_v as
select gj.*, g.tipo, g.temporada, g.estado, g.inicio, g.rival, g.resultado,
  case when g.estado = 'Terminada' then gj.ataques_disponibles - gj.ataques_usados end as ataques_perdidos
from guerra_jugadores gj join guerras g on g.id = gj.guerra_id;

-- ───────────── Liga (LIGAS_HISTORIAL, LIGA_ESTADO, ROSTER_LIGA) ─────────────
create table ligas (
  temporada   text primary key,             -- '2026-10-01'
  posicion    int,
  de          int,
  liga        text,
  victorias   int,
  derrotas    int,
  empates     int,
  tabla       jsonb not null default '[]',  -- posiciones del grupo: [{tag,nombre,insignia,estrellas,destruccion,victorias,...}]
  inscritos   jsonb not null default '[]'   -- [{tag,nombre,th}] para recomendar reemplazos
);

-- ───────────── Capital (hoja Capital + CAPITAL_RESUMEN) ─────────────
create table capital_fines (
  inicio     timestamptz primary key,
  fin        timestamptz,
  estado     text,                 -- En curso / Terminado
  oro        bigint default 0,
  ataques    int default 0,
  distritos  int default 0,
  raids      int default 0,
  medallas   int default 0
);

create table capital_participantes (
  inicio      timestamptz not null references capital_fines on delete cascade,
  tag         text not null,
  nombre      text,
  ataques     int default 0,
  limite      int default 0,       -- ataques disponibles
  oro         bigint default 0,
  actualizado timestamptz default now(),
  primary key (inicio, tag)
);

-- ───────────── Novedades y movimientos ─────────────
create table novedades (             -- tipos: entro, volvio, salio, th, rol, heroe, guerra
  id      bigserial primary key,
  fecha   timestamptz not null default now(),
  tipo    text not null,
  tag     text,
  nombre  text,
  detalle jsonb not null default '{}'
);
create index on novedades (fecha desc);

create table movimientos (           -- registro permanente de entradas, regresos y salidas
  id          bigserial primary key,
  fecha       timestamptz not null default now(),
  movimiento  text not null check (movimiento in ('Entró','Volvió','Se fue')),
  tag         text,
  nombre      text,
  th          int
);
create index on movimientos (fecha desc);

-- ───────────── Hojas manuales de los líderes ─────────────
create table multicuentas (          -- por nombre o por tag, como en la hoja
  id          bigserial primary key,
  secundaria  text not null,
  principal   text not null
);

create table bases (
  id      bigserial primary key,
  th      int not null,
  tipo    text not null check (tipo in ('Guerra','Clasificatorias','Farmeo')),
  nombre  text,
  link    text not null unique,
  notas   text default '',
  imagen  text default ''
);
create index on bases (th);

-- ───────────── Estado interno (antes AVISOS_ENVIADOS) ─────────────
create table avisos_enviados (
  clave      text primary key,       -- '<guerra>|<horas>' o '<guerra>|fin'
  enviado_en timestamptz not null default now()
);
-- Las claves secretas (COC_API_KEY, TELEGRAM_TOKEN, etc.) van en Supabase → Edge Functions → Secrets, no en tablas.

-- ───────────── Seguridad (RLS) ─────────────
-- Lectura pública (como el dashboard actual); escritura de recolección solo con service_role (Edge Functions).
-- Los líderes editan únicamente lo manual.
do $$
declare t text;
begin
  foreach t in array array['clan','jugadores','guerras','guerra_jugadores','ligas','capital_fines',
    'capital_participantes','novedades','movimientos','multicuentas','bases'] loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy "lectura" on %I for select using (true)', t);
  end loop;
end $$;

alter table lideres enable row level security;
create policy "ver propio" on lideres for select using (user_id = auth.uid());
alter table avisos_enviados enable row level security;   -- sin políticas: solo service_role

create policy "lideres editan multicuentas" on multicuentas for all using (es_lider()) with check (es_lider());
create policy "lideres editan bases"        on bases        for all using (es_lider()) with check (es_lider());

-- En jugadores solo pueden tocar las dos columnas manuales
revoke update on jugadores from authenticated;
grant update (en_grupo_whatsapp, inicio_prueba_colider) on jugadores to authenticated;
create policy "lideres editan manual" on jugadores for update using (es_lider()) with check (es_lider());

-- ───────────── Cron (ejecutar después de desplegar las Edge Functions) ─────────────
-- create extension if not exists pg_cron;
-- create extension if not exists pg_net;
-- select cron.schedule('actualizar-guerras', '*/15 * * * *', $$
--   select net.http_post('https://<proyecto>.supabase.co/functions/v1/actualizar-guerras',
--     headers := jsonb_build_object('Authorization', 'Bearer <service_role_key>')) $$);
-- select cron.schedule('actualizar-miembros', '0 * * * *', $$
--   select net.http_post('https://<proyecto>.supabase.co/functions/v1/actualizar-miembros',
--     headers := jsonb_build_object('Authorization', 'Bearer <service_role_key>')) $$);
