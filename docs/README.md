# Documentación · Pollos Hermanos

App del clan **Pollos Hermanos** de Clash of Clans: hoy funciona con un Google Apps Script (fase 1) y se está migrando a Supabase (fase 2), con una app Flutter para los miembros y la zona de líderes.

| Archivo | Qué tiene |
|---|---|
| [arquitectura.md](arquitectura.md) | Panorama: piezas del sistema, fases y flujo de datos. |
| [app.md](app.md) | La app Flutter: estructura, pantallas, configuración, cómo compilar y probar. |
| [supabase.md](supabase.md) | Base de datos de la fase 2: tablas, permisos, funciones, migraciones y cómo aplicarlas. |
| [decisiones.md](decisiones.md) | Decisiones tomadas, con su porqué y lo que se descartó. |
| [notas.md](notas.md) | Anotaciones y aprendizajes: cosas no obvias que conviene recordar. |
| [pendientes.md](pendientes.md) | Lo que falta hacer, por prioridad. |
| [bugs.md](bugs.md) | Errores y problemas conocidos, con su estado. |

Contexto para una sesión nueva de Claude: [`../HANDOFF.md`](../HANDOFF.md).

## Reglas
- **Producción prohibida por defecto:** la hoja de Google, el Apps Script desplegado (`/exec`), la API de Clash of Clans con la key real y el proyecto de Supabase. Antes de cualquier acción contra ellos se muestra exactamente qué se va a ejecutar y se espera el OK explícito.
- **Sin secretos en el repo** (es público): nada de URLs `/exec`, keys ni el ref del proyecto de Supabase. Las reales van en `app/config/*.json` e `ignores/`, que están en `.gitignore`.

## Cómo mantener esta carpeta
- Cada decisión nueva va en `decisiones.md` con fecha.
- Lo que se descubre y no se arregla en el momento va en `pendientes.md` o `bugs.md`.
- Al cerrar un pendiente o bug, se marca como hecho con la fecha y el commit, no se borra.
