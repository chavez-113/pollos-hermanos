# Decisiones

Formato: fecha · decisión · por qué · qué se descartó.

## 2026-12-24 · Backend híbrido en dos fases
- **Decisión:** fase 1, la app consume el Apps Script tal como está. Fase 2, migrar a Supabase para las mejoras.
- **Por qué:** la app sale rápido sin tocar lo que funciona, y Supabase da permisos reales, push y escritura desde la app.
- **Cómo:** capa de datos intercambiable (`ClanRepository`).

## 2026-12-24 · Estilo de la app
- Modo claro y oscuro completos, al mismo nivel. Paleta dorado más carbón (oscuro) y crema (claro).
- Material 3 con piel propia, íconos Phosphor, fuentes Rubik (con cifras tabulares) y Figtree, ambas con `google_fonts`.

## 2026-12-24 · Mejoras de la fase 2
Push y recordatorios (FCM), plan de guerra interactivo, "Este soy yo" con perfil y metas, muro de anuncios y widget de pantalla de inicio.

## 2026-12-29 · Datos de líderes fuera de lo público
- **Decisión:** WhatsApp, prueba de colíder y multicuentas van en tablas que solo leen los líderes (`jugadores_lideres`, `multicuentas`).
- **Por qué:** en la fase 1 el JSON del `/exec` expone todo a cualquiera.

## 2026-12-29 · Miembros con sesión anónima
- **Decisión:** la app crea una sesión anónima de Supabase al abrirse. El miembro no ve ningún login.
- **Por qué:** "Este soy yo", metas, avisos configurables por persona y push necesitan saber quién es el usuario, sin pedirle cuenta.
- **Descartado:**
  - Guardar todo en el teléfono con temas de FCM: el "no molestar" y las horas de aviso por persona se complican, y los líderes no ven quién usa la app.
  - Login obligatorio: le pone fricción a los miembros.

## 2026-12-29 · Líderes con código de invitación
- **Decisión:** un líder genera en Gestión un código de un solo uso que vence en 24 h; quien lo canjea queda como líder. El primer líder se da de alta a mano con SQL.
- **Por qué:** es lo más práctico, sin Google ni correo, y los permisos los aplica la base de datos (`es_lider()`), no la app.
- **Descartado:**
  - Google o enlace mágico: piden cuenta o correo.
  - Usuario y contraseña: no hay cómo recuperarla sin correo.
  - SMS: cuesta dinero.

## 2026-12-29 · Pantalla de Gestión para agregar y quitar líderes
Lista de líderes, botón para generar código y botón Quitar. No se puede quitar al último.

## 2026-12-29 · `perfiles.tag` sin `unique`
- **Por qué:** un miembro que pierde su sesión anónima, o que usa dos teléfonos, tiene que poder volver a marcar su tag.
- **Costo aceptado:** cualquiera puede marcar cualquier tag. Solo recibiría los avisos de ese tag; no da permisos.

## 2026-12-29 · Migraciones idempotentes
Todo script de `supabase/` se puede correr varias veces: `if not exists`, `create or replace` y `drop policy if exists`. Los cambios de columnas van siempre en una migración nueva.

## 2026-12-29 · Nombres de migración con la versión real
Al aplicar por MCP, Supabase usa la hora real como versión. El archivo se renombra con esa versión para que la CLI (`supabase db push`) no intente reaplicarlo.

## 2026-12-29 · Arreglar los WARN de rendimiento de RLS
`(select auth.uid())` y `(select es_lider())`, y una sola política permisiva por acción. Los permisos no cambiaron.

## 2026-12-29 · Cambio de teléfono con código de traspaso
- **Decisión:** el teléfono viejo genera un código de 10 minutos (texto y QR). El nuevo lo canjea y recibe perfil, metas, preferencias, lugar de líder y autoría de anuncios.
- **Por qué:** el código no es la cuenta. Sirve una vez y por poco tiempo, y un líder puede cambiar de teléfono sin pedir otra invitación.
- **Descartado:** pasar el *refresh token* en un QR. Ese QR sería la cuenta misma, y la rotación de tokens de Supabase puede cerrar la sesión en los dos teléfonos.
- **Abierto:** qué hacer si el teléfono viejo se pierde (ver [pendientes.md](pendientes.md)).
