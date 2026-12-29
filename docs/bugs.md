# Bugs y problemas conocidos

Estado: 🔴 abierto · 🟡 mitigado o resuelto solo en fase 2 · ✅ resuelto.

## Apps Script (revisión de código del 2026-12-24)

| # | Problema | Estado |
|---|---|---|
| 1 | `doGet` con `accion=refrescar` es público y no tiene límite: cualquiera puede agotar el cupo de la API (429). Arreglo sugerido: no refrescar si la última actualización tiene menos de 2 minutos. | 🔴 abierto |
| 2 | `datosDashboard()` expone datos de líderes (multicuentas, WhatsApp, colíderes en prueba, degradados) en el JSON público. | 🟡 resuelto en Supabase (tablas solo para líderes); sigue en el Apps Script |
| 3 | `guardarEstadoLiga_` guarda la liga *actual* del clan en la temporada que acaba de terminar: si hubo ascenso o descenso, queda la liga equivocada. | 🔴 abierto (en Supabase, `ligas.liga` documenta que es la liga en la que se jugó) |
| 4 | La hoja Guerras crece sin límite, se reescribe completa cada 15 minutos y se lee completa en cada carga. | 🔴 abierto; las Edge Functions deben escribir solo lo que cambió |
| 6 | `hoja_` crea hojas al leer; `datosDashboard` lee sin lock. | 🔴 abierto (menor) |

## `schema.sql` original del zip

| # | Problema | Estado |
|---|---|---|
| 5a | Las vistas no tenían `security_invoker`. | ✅ 2026-12-29, migración `esquema_inicial` |
| 5b | `novedades` no tenía tope. | ✅ 2026-12-29, `cron.sql` borra lo de más de 90 días (falta aplicarlo) |
| 5c | El cron traía la `service_role_key` escrita en el SQL. | ✅ 2026-12-29, ahora se lee de Vault |
| 5d | La política `lectura` exponía datos de líderes. | ✅ 2026-12-29, igual que el #2 |

## Supabase

| Problema | Estado |
|---|---|
| Faltaban los GRANT de tabla: la app no podía leer ni escribir (`permission denied for table perfiles`). Las pruebas locales no lo detectaron porque daban GRANT a mano. | ✅ 2026-12-29, migración `permisos_api` |

## App

| Problema | Estado |
|---|---|
| El PIN de líderes no es seguridad real: el JSON del `/exec` es público. | 🟡 por diseño en la fase 1; en la fase 2 lo reemplaza `es_lider()` |

## Fase 2 · limitaciones conocidas

| Problema | Estado |
|---|---|
| Si un miembro desinstala la app o pierde el teléfono, pierde su sesión anónima: metas y preferencias se pierden, y un líder deja de serlo. | 🔴 abierto; el traspaso cubre el cambio de teléfono, no la pérdida |
| Cualquiera puede marcar cualquier tag en "Este soy yo". | 🟡 aceptado: solo recibe los avisos de ese tag, sin permisos |
