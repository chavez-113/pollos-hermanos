import sys
from common import *
fc.cmd("page.select", id=5)
STEP = W + 80
ONLY = sys.argv[1:]
def want(k): return not ONLY or k in ONLY
Y1, Y2, Y3 = 0, 1900, 3600

def stamp(): return Row("sello", [sello()], width=W, sizingH="fixed", padding=[0, PAD, 0, PAD])

if want("p1"):
    cands = [("PU", "Pulga", 15, "Líder"), ("PE", "Pulgón", 12, "Miembro"), ("PA", "Paloma", 13, "Veterano")]
    rows = []
    for i, (a, n, t, r) in enumerate(cands):
        if i: rows.append(divider())
        sel = i == 0
        rows.append(Row(f"c {n}", [avatar(a, 40), Col("t", [Row("n", [T(n, "bodyM"), th(t)], gap=6), T(r, "small", "texto-suave")], gap=2, sizingH="fill"),
                                   Row("radio", [E("punto", 10, 10, "oro")] if sel else [], width=22, height=22, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=PILL, stroke=v("oro" if sel else "texto-suave"), strokeWeight=2, strokeAlign="inside")],
                        gap=12, sizingH="fill", padding=[10, 16, 10, 16], **({"fill": v("oro-suave")} if sel else {})))
    place("Este soy yo", 0 * STEP, Y1, [stamp(),
        Col("contenido", [crest(72, "user-circle"), T("¿Cuál es tu cuenta?", "h1", textAlign="center"), T("Así la app te avisa a ti y te muestra tu guerra, tus metas y tu progreso.", "body", "texto-suave", textAlign="center", width=320, sizingH="fixed")],
            width=W, sizingH="fixed", gap=10, crossAlign="center", padding=[24, PAD, 8, PAD]),
        body([I("Búsqueda|Estado=Vacía", name="búsqueda", props={"Texto": "pul"}, sizingH="fill"), Col("candidatos", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
              T("Para confirmar, escribe el código de 4 letras que pondremos en tu descripción del juego… o pide a un líder que te verifique.", "small", "texto-suave"),
              btn("Este soy yo", "Primario", "check", fill=True), btn("Ahora no", "Texto", fill=True)]),
    ], height=H)

if want("p2"):
    place("Login de líderes", 1 * STEP, Y1, [stamp(), topbar("Zona de líderes"),
        Col("contenido", [Row("x", [Ic("shield-star-duo", color="sobre-oro-suave", size=36)], width=80, height=80, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=PILL, fill=v("oro-suave")),
                          T("Entra con tu cuenta", "h2", textAlign="center"), T("Solo los correos que agreguen los líderes pueden entrar.", "small", "texto-suave", textAlign="center")], width=W, sizingH="fixed", gap=10, crossAlign="center", padding=[24, PAD, 16, PAD]),
        body([btn("Continuar con Google", "Secundario", "google-logo", fill=True), Row("o", [divider(), T("o", "small", "texto-suave"), divider()], gap=10, sizingH="fill"),
              Col("campo", [T("Correo", "smallM"), Row("caja", [Ic("envelope-simple", color="texto-suave", size=20), T("tucorreo@ejemplo.com", "body", "texto-suave")], gap=10, sizingH="fill", height=52, sizingV="fixed", padding=[0, 16, 0, 16], cornerRadius=14, fill=v("superficie-alta"), stroke=v("oro"), strokeWeight=2, strokeAlign="inside")], gap=6, sizingH="fill"),
              btn("Enviarme un enlace", "Primario", "envelope-simple", fill=True), T("Te llega un enlace mágico: sin contraseñas.", "small", "texto-suave")]),
    ], height=H)

if want("p3"):
    metas = [("Reina Arquera al 95", "93 / 95 · ~4 días de mejora", "Normal"), ("Gran Centinela al 70", "66 / 70", "Normal"), ("Luchadora Real al 45", "38 / 45", "Aviso")]
    place("Mi perfil y metas", 2 * STEP, Y1, [stamp(),
        header("Hola, Pulga", "TH15 · Líder · Liga Titán 26", ("bell", "gear-six")),
        body([
            card("mi guerra", [Row("t", [T("TU GUERRA DE HOY", "over", "oro"), etiqueta("En curso")], sizingH="fill", mainAlign="spaceBetween"),
                               Row("obj", [Col("a", [T("Tu objetivo", "small", "texto-suave"), T("#3 · TH14", "h1", tnum=True)], gap=0, sizingH="fill"), Col("b", [T("Ataques", "small", "texto-suave", textAlign="right"), T("1 / 2", "h1", tnum=True, textAlign="right")], gap=0, crossAlign="max")], sizingH="fill"),
                               Row("acc", [btn("Ver mi guerra", "Primario", "crosshair", fill=True)], sizingH="fill")], fill="oro-suave", pad=18),
            section("Mis metas", "Editar"),
            card("metas", [Col(f"meta {n}", [Row("t", [T(n, "bodyM"), Ic("target", color="oro", size=18)], sizingH="fill", mainAlign="spaceBetween"), T(d, "small", "texto-suave", tnum=True), progress(e)], gap=6, sizingH="fill") for n, d, e in metas], gap=16),
            section("Tú contra el clan"),
            card("vs clan", [Col(f"c {n}", [Row("t", [T(n, "small"), T(f"{a} · clan {b}", "smallM", tnum=True)], sizingH="fill", mainAlign="spaceBetween"),
                                            F("pista", [R("tú", round(313 * pa), 8, "oro", cornerRadius=4), R("clan", 3, 14, "texto", x=round(313 * pb), y=-3)], height=8, sizingH="fill", cornerRadius=4, fill=v("borde"))], gap=6, sizingH="fill")
                             for n, a, b, pa, pb in [("Estrellas por ataque", "2,6", "2,2", .87, .73), ("Ataques usados", "98 %", "89 %", .98, .89), ("Donaciones del mes", "3.120", "1.840", .9, .53)]], gap=16),
            card("racha", [Row("t", [Ic("fire-duo", color="aviso", size=32), Col("tt", [T("Racha de 14 guerras sin fallar un ataque", "bodyM"), T("Tu mejor marca: 21", "small", "texto-suave")], gap=2, sizingH="fill")], gap=12, sizingH="fill")]),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Miembros", height=1480)

if want("p4"):
    plan = [("1", "Pulga", 15, "#1 TH15", "Hecho", "victoria"), ("2", "Mamba", 16, "#2 TH15", "Reservado", "aviso"), ("3", "Tormenta", 14, "#4 TH14", "Asignado", "info"), ("4", "Toro Loco", 14, "#3 TH14", "Asignado", "info"), ("5", "Kraken", 14, "Sin asignar", "", "derrota")]
    rows = []
    for i, (p, n, t, o, e, c) in enumerate(plan):
        if i: rows.append(divider())
        tgt = Row("objetivo", [Ic("crosshair", color="sobre-oro-suave" if o != "Sin asignar" else "texto-suave", size=16), T(o, "smallM", "sobre-oro-suave" if o != "Sin asignar" else "texto-suave", tnum=True)], gap=4, height=32, sizingV="fixed", padding=[0, 10, 0, 8], cornerRadius=PILL,
                  **({"fill": v("oro-suave")} if o != "Sin asignar" else {"stroke": v("borde"), "strokeWeight": 1.5, "strokeAlign": "inside", "dashes": [4, 3]}))
        rows.append(Row(f"p {n}", [Ic("dots-three", color="texto-suave", size=18), avatar(p, 32), Col("t", [Row("n", [T(n, "bodyM"), th(t)], gap=6), T(e or "Toca para asignar", "cap", c)], gap=2, sizingH="fill"), tgt], gap=10, sizingH="fill", padding=[10, 12, 10, 12]))
    rival = Row("rival", [Col(f"r{i}", [T(f"#{i}", "cap", "texto-suave", textAlign="center"), Row("b", [T(f"{t}", "smallM", textAlign="center")], width=40, height=40, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=10, fill=v("victoria-suave" if i == 1 else ("aviso-suave" if i == 2 else "superficie")), stroke=v("borde"), strokeWeight=1, strokeAlign="inside")], gap=2, crossAlign="center") for i, t in enumerate(["15", "15", "14", "14", "14", "13", "13"], 1)], gap=6)
    place("Plan de guerra · Líder", 0 * STEP, Y2, [stamp(),
        topbar("Plan de guerra", "vs Clan Fénix · preparación", ["shuffle"]),
        body([
            card("rival", [Row("t", [T("Alineación rival", "bodyM"), T("Desliza →", "cap", "texto-suave")], sizingH="fill", mainAlign="spaceBetween"), rival, T("Verde: ya cayó con 3 ★ · Ámbar: reservada", "cap", "texto-suave")]),
            Row("estado", [chips(["Todos", "Sin asignar (4)", "Hechos"], "Todos")], sizingH="fill"),
            Col("asignaciones", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
            Row("acc", [btn("Asignar espejos", "Tonal", "shuffle", fill=True), btn("Publicar", "Primario", "broadcast", fill=True)], gap=8, sizingH="fill"),
            T("Al publicar, cada uno recibe un push con su objetivo. Los cambios se ven en vivo.", "small", "texto-suave"),
        ]),
    ], height=1100)

if want("p5"):
    otros = [fila_l("Valor", "Mamba reservó #2", "hace 10 min", "push-pin", valor="TH15"), fila_l("Valor", "Pulga hizo #1", "★★★ 100 % · hace 1 h", "check-circle", valor="TH15")]
    place("Mi guerra · Miembro", 1 * STEP, Y2, [stamp(),
        topbar("Mi guerra", "vs Clan Fénix · quedan 18 h"),
        body([
            card("objetivo", [T("TU OBJETIVO", "over", "oro"), Row("o", [Row("base", [T("14", "h1", "sobre-oro-suave")], width=72, height=72, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=18, fill=v("oro-suave")),
                                                                         Col("t", [T("#3 · El Bárbaro", "h2"), T("TH14 · héroes 85/85/60/38", "small", "texto-suave", tnum=True), T("Asignado por Mamba", "cap", "texto-suave")], gap=2, sizingH="fill")], gap=14, sizingH="fill"),
                              Row("acc", [btn("Reservar", "Tonal", "push-pin", fill=True), btn("Ya ataqué", "Primario", "check", fill=True)], gap=8, sizingH="fill")], pad=18),
            card("segundo", [Row("t", [Ic("lightbulb" if "lightbulb" in ICON else "sparkle", color="info", size=22), Col("tt", [T("Segundo ataque: limpieza", "bodyM"), T("Cuando uses el primero te sugerimos una base pendiente de tu nivel.", "small", "texto-suave")], gap=2, sizingH="fill")], gap=10, sizingH="fill", crossAlign="min")], fill="info-suave"),
            section("Lo que hacen los demás"),
            lista("otros", otros),
        ]),
    ], height=H)

if want("p6"):
    posts = [("Pulga", "Líder", "Fijado", "Liga de enero: inscríbanse antes del 1. Los que fallen ataques en guerra normal no entran.", "Visto por 38 · hace 1 d", True),
             ("Mamba", "Colíder", None, "Guerra ganada vs Los Vikingos 💪 ¡Gracias a todos! Mañana guerra de nuevo.", "Visto por 29 · hace 3 h", False)]
    cards = []
    for n, r, tag, txt, meta, pin in posts:
        cards.append(card(f"anuncio {n}", [Row("a", [avatar(n[:2].upper(), 40), Col("t", [T(n, "bodyM"), T(r, "cap", "texto-suave")], gap=0, sizingH="fill")] + ([etiqueta("Empate", "Fijado")] if pin else []), gap=10, sizingH="fill"),
                                          T(txt, "body", sizingH="fill"), Row("m", [Row("x", [Ic("eye", color="texto-suave", size=16), T(meta, "cap", "texto-suave")], gap=6), Row("r", [Ic("heart", color="derrota", size=16), T("12", "cap", "texto-suave")], gap=4)], sizingH="fill", mainAlign="spaceBetween")], gap=12))
    fab = Row("fab", [Ic("pencil-simple", color="sobre-oro", size=22), T("Nuevo anuncio", "bodyM", "sobre-oro")], height=56, sizingV="fixed", padding=[0, 20, 0, 16], gap=8, cornerRadius=18, fill=v("oro"),
              effects=[{"type": "dropShadow", "color": "#00000033", "offset": [0, 6], "radius": 16}], x=W - 20 - 180, y=H - 80 - 72)
    place("Anuncios", 2 * STEP, Y2, [stamp(), header("Anuncios", "De los líderes para el clan", ("bell",)), body(cards, pad=(4, PAD, 160, PAD))], nav="Clan", height=H, extra=[fab])

if want("p7"):
    rows = [fila_l("Interruptor", "Me falta atacar", "Te avisamos a las 6 h, 2 h y 1 h del final", "sword"), fila_l("Interruptor", "Mi objetivo del plan", "Cuando un líder publique el plan", "crosshair"),
            fila_l("Interruptor", "Resultado de la guerra", "Al terminar cada guerra y ronda", "trophy"), fila_l("Interruptor", "Capital", "Viernes al abrir y domingo si te faltan ataques", "castle-turret"),
            fila_l("Interruptor", "Anuncios", "Cuando los líderes publiquen", "megaphone")]
    place("Avisos", 0 * STEP, Y3, [stamp(), topbar("Avisos"),
        body([lista("avisos", rows), section("Cuándo avisarme"), card("horas", [T("Antes del final de la guerra", "bodyM"), chips(["6 h", "2 h", "1 h", "30 min"], "2 h")]),
              section("No molestar"), card("silencio", [Row("t", [Col("tt", [T("De 23:00 a 7:00", "bodyM"), T("Excepto si te falta atacar y queda menos de 1 h", "small", "texto-suave")], gap=2, sizingH="fill"), I("Interruptor|Estado=Encendido", name="interruptor")], gap=10, sizingH="fill")])]),
    ], height=1080)

if want("p8"):
    def notif(t, b, w):
        return Row("notificación", [crest(38, "shield-star-duo"), Col("t", [Row("h", [T("POLLOS HERMANOS", "over", "texto-suave"), T(w, "cap", "texto-suave")], sizingH="fill", mainAlign="spaceBetween"), T(t, "bodyM"), T(b, "small", "texto-suave")], gap=2, sizingH="fill")],
                   gap=12, sizingH="fill", padding=14, cornerRadius=22, fill=v("superficie"), crossAlign="min")
    place("Push · Pantalla bloqueada", 1 * STEP, Y3, [stamp(),
        Col("reloj", [T("martes 24 de diciembre", "bodyM", "texto-suave", textAlign="center"), T("19:42", "hero", textAlign="center", fontSize=80, lineHeight=88, tnum=True)], width=W, sizingH="fixed", crossAlign="center", padding=[40, 0, 40, 0], gap=0),
        body([notif("⚔️ Te falta 1 ataque · quedan 2 h", "Guerra vs Los Vikingos. Tu objetivo: #3 TH14", "ahora"),
              notif("🎯 Ya está el plan de guerra", "Mamba te asignó el #3 (TH14) vs Clan Fénix", "hace 1 h"),
              notif("🏆 ¡Victoria 78★ a 71★!", "Usaste tus 2 ataques: 5 estrellas para el clan", "ayer")], gap=10),
    ], height=H, fill="superficie-presionada")

if want("p9"):
    small = Col("widget pequeño", [Row("t", [crest(24, "shield-star-duo"), T("En curso", "cap", "aviso")], sizingH="fill", mainAlign="spaceBetween"), T("71 – 63", "h1", tnum=True), T("Quedan 5 h · faltan 6", "cap", "texto-suave")],
                width=165, height=165, sizingH="fixed", sizingV="fixed", padding=16, gap=6, cornerRadius=24, fill=v("superficie"), mainAlign="spaceBetween")
    medium = Col("widget mediano", [Row("t", [Row("c", [crest(24, "shield-star-duo"), T("Guerra vs Los Vikingos", "smallM")], gap=8), T("5 h 12 min", "smallM", "aviso", tnum=True)], sizingH="fill", mainAlign="spaceBetween"),
                                    Row("s", [T("71", "h1", tnum=True), T("–", "h2", "texto-suave"), T("63", "h1", "texto-suave", tnum=True), Col("f", [T("Faltan 6", "smallM", "aviso"), T("Tormenta, Kraken, Nube…", "cap", "texto-suave")], gap=0, sizingH="fill", padding=[0, 0, 0, 12])], gap=6, sizingH="fill"),
                                    progress("Normal")], width=345, height=165, sizingH="fixed", sizingV="fixed", padding=16, gap=10, cornerRadius=24, fill=v("superficie"), mainAlign="spaceBetween")
    apps = Row("apps", [Col(f"app{i}", [R("ic", 60, 60, "borde", cornerRadius=16), T("App", "cap", "texto-suave")], gap=4, crossAlign="center") for i in range(4)], gap=22)
    place("Widgets", 2 * STEP, Y3, [stamp(),
        Col("inicio", [Row("w1", [small, Col("apps2", [Row("a", [R("ic", 60, 60, "borde", cornerRadius=16), R("ic", 60, 60, "borde", cornerRadius=16)], gap=22), Row("b", [R("ic", 60, 60, "borde", cornerRadius=16), R("ic", 60, 60, "borde", cornerRadius=16)], gap=22)], gap=24)], gap=16), medium, apps],
            width=W, sizingH="fixed", gap=24, padding=[24, 24, 0, 24]),
    ], height=H, fill="superficie-presionada")
save(); print("listo fase 2")
