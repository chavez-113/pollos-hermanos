import sys
from common import *
fc.cmd("page.select", id=3)
STEP = W + 80
ONLY = sys.argv[1:]
def want(k): return not ONLY or k in ONLY
YM, YL, YS = 7400, 9300, 11000

def act_dot(c): return E("actividad", 8, 8, c)

if want("m1"):
    mem = [("PU", "Pulga", "Líder", 15, "activo hace 1 h", "victoria"), ("MA", "Mamba", "Colíder", 16, "activo hace 3 h", "victoria"),
           ("TO", "Tormenta", "Veterano", 14, "activo ayer", "victoria"), ("KR", "Kraken", "Veterano", 14, "4 días sin actividad", "aviso"),
           ("NU", "Nube", "Miembro", 14, "9 días sin actividad", "derrota"), ("CH", "Chispa", "Miembro", 12, "nuevo · entró hoy", "info"), ("RA", "Rayo", "Miembro", 13, "activo hace 20 min", "victoria")]
    rows = []
    for i, (a, n, r, t, act, c) in enumerate(mem):
        if i: rows.append(divider())
        rows.append(Row(f"m {n}", [avatar(a, 40), Col("t", [Row("n", [T(n, "bodyM"), th(t)], gap=6), Row("d", [act_dot(c), T(f"{r} · {act}", "small", c if c in ("aviso", "derrota") else "texto-suave")], gap=6)], gap=3, sizingH="fill"),
                                   Ic("caret-right", color="texto-suave", size=18)], gap=12, sizingH="fill", padding=[10, 16, 10, 16]))
    place("Miembros · Lista", 0 * STEP, YM, [
        header("Miembros", "47 en el clan · 3 inactivos", ("scales", "shield-star")),
        body([
            I("Búsqueda|Estado=Vacía", name="búsqueda", sizingH="fill"),
            chips(["Todos", "Inactivos", "Nuevos", "Colíderes"], "Todos"),
            Row("orden", [T("47 miembros", "smallM", "texto-suave"), Row("o", [Ic("sort-descending", color="oro", size=16), T("Más activos primero", "smallM", "oro")], gap=4)], sizingH="fill", mainAlign="spaceBetween"),
            Col("miembros", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Miembros", height=1080)

if want("m2"):
    heroes = [("Rey Bárbaro", "95 / 95", "Completo"), ("Reina Arquera", "93 / 95", "Normal"), ("Gran Centinela", "66 / 70", "Normal"), ("Luchadora Real", "38 / 45", "Aviso"), ("Príncipe Minero", "12 / 30", "Malo")]
    hrows = [Col(f"h {n}", [Row("t", [T(n, "body"), T(l, "num", tnum=True)], sizingH="fill", mainAlign="spaceBetween"), progress(e)], gap=6, sizingH="fill") for n, l, e in heroes]
    hist = [("Victoria", "vs Los Vikingos", "2/2 · ★★★ ★★"), ("Victoria", "Liga R7 · Titanes", "1/1 · ★★★"), ("Derrota", "vs Guerreros MX", "2/2 · ★★ ★★★"), ("Perdido", "vs Clan Fénix", "1/2 · no usó 1")]
    hr = []
    for i, (e, n, d) in enumerate(hist):
        if i: hr.append(divider())
        hr.append(Row(f"g {n}", [Col("t", [T(n, "bodyM"), T(d, "small", "derrota" if e == "Perdido" else "texto-suave")], gap=2, sizingH="fill"), etiqueta(e)], gap=10, sizingH="fill"))
    place("Miembros · Perfil", 1 * STEP, YM, [
        topbar("Perfil", None, ["scales", "arrow-square-out"]),
        body([
            Col("cabecera", [avatar("PU", 64), T("Pulga", "h1", textAlign="center"), Row("x", [th(15), T("Líder · #2RQJYL98Y", "small", "texto-suave", tnum=True)], gap=8),
                             Row("ranked", [Ic("shield-star", color="info", size=16), T("Liga Titán 26 · 5.312 trofeos", "smallM", "info", tnum=True)], gap=6, padding=[4, 10, 4, 10], cornerRadius=PILL, fill=v("info-suave"))], gap=8, crossAlign="center", sizingH="fill"),
            Row("métricas", [metric("212", "★ en el clan"), metric("3.120", "donadas"), metric("418", "días aquí")], gap=8, sizingH="fill"),
            card("actividad", [Row("t", [Ic("lightning", color="victoria", size=22), Col("tt", [T("Activo hace 1 h", "bodyM", "victoria"), T("Detectado por cambios en trofeos y donaciones", "small", "texto-suave")], gap=2, sizingH="fill")], gap=10, sizingH="fill", crossAlign="min")], fill="victoria-suave"),
            section("Héroes", "TH15 · máx. 95"),
            card("héroes", hrows, gap=14),
            section("Últimas guerras", "Ver todas"),
            card("historial", [Row("m", [metric("98 %", "ataques usados"), metric("2,6 ★", "por ataque")], gap=8, sizingH="fill")] + hr, gap=10),
            card("ejército", [Row("t", [T("Ejército", "bodyM"), T("62 de 78 al máximo", "small", "texto-suave")], sizingH="fill", mainAlign="spaceBetween"), progress("Normal"),
                              Row("chips", [chips(["Tropas", "Hechizos", "Asedio", "Mascotas"], "Tropas")], sizingH="fill")]),
        ]),
    ], height=1900)

if want("m3"):
    comp = [("TH", "15", "14", 0), ("Estrellas en el clan", "212", "164", 1), ("Ataques usados", "98 %", "84 %", 1), ("Estrellas por ataque", "2,6", "2,4", 1),
            ("Donadas", "3.120", "4.880", 2), ("Héroes al máximo", "1 / 5", "0 / 5", 1), ("Días en el clan", "418", "96", 1)]
    rows = [Row("cab", [Col("a", [avatar("PU", 40), T("Pulga", "bodyM")], gap=4, crossAlign="center", sizingH="fill"), T("vs", "h3", "texto-suave"), Col("b", [avatar("TO", 40), T("Tormenta", "bodyM")], gap=4, crossAlign="center", sizingH="fill")], sizingH="fill")]
    for n, a, b, w in comp:
        rows += [divider(), Row(f"c {n}", [T(a, "num", "victoria" if w == 1 else "texto", width=90, sizingH="fixed", tnum=True), T(n, "small", "texto-suave", sizingH="fill", textAlign="center"),
                                           T(b, "num", "victoria" if w == 2 else "texto", width=90, sizingH="fixed", tnum=True, textAlign="right")], sizingH="fill")]
    place("Miembros · Comparar", 2 * STEP, YM, [topbar("Comparar", "Elige dos jugadores", ["user-switch"]), body([card("comparación", rows, gap=12, pad=18)])], height=760)

# ---------------- Zona de líderes ----------------
if want("z1"):
    tecla = lambda t: Row(f"tecla {t}", [T(t, "h2", textAlign="center")], width=96, height=60, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=16)
    teclado = Col("teclado", [Row(f"fila {i}", [tecla(t) for t in r], gap=12) for i, r in enumerate([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "⌫"]])], gap=8, crossAlign="center")
    place("Líderes · PIN", 0 * STEP, YL, [
        topbar("Zona de líderes"),
        Col("contenido", [
            Row("candado", [Ic("lock-simple", color="sobre-oro-suave", size=36)], width=80, height=80, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=PILL, fill=v("oro-suave")),
            T("Escribe el PIN de líderes", "h2", textAlign="center"), T("Lo cambian los líderes en la hoja de cálculo. En la fase 2 se entra con tu cuenta.", "small", "texto-suave", textAlign="center", width=280, sizingH="fixed"),
            Row("puntos", [E(f"p{i}", 14, 14, "oro" if i < 2 else "borde") for i in range(4)], gap=16, padding=[16, 0, 24, 0]),
            teclado,
        ], width=W, sizingH="fixed", gap=12, crossAlign="center", padding=[32, PAD, 24, PAD]),
    ], height=H)

if want("z2"):
    place("Líderes · Gestión", 1 * STEP, YL, [
        header("Gestión", "Solo líderes y colíderes", ("lock-simple",)),
        body([
            Row("m", [metric("3", "listos para veterano"), metric("2", "a revisar"), metric("6", "sin WhatsApp")], gap=8, sizingH="fill"),
            section("Para ascender a Veterano"),
            lista("ascenso", [fila_l("Flecha", "Rayo · TH13", "30 días · 96 % ataques · 1.240 donadas", "trend-up"), fila_l("Flecha", "Toro Loco · TH14", "45 días · 100 % ataques", "trend-up")]),
            section("Revisar o bajar de rango"),
            lista("revisar", [fila_l("Flecha", "Nube · Veterano", "9 días sin actividad · 3 ataques perdidos", "warning"), fila_l("Flecha", "Kraken · Veterano", "Ya bajó una vez: si reincide, expulsión", "skull")]),
            section("Colíderes en prueba"),
            card("prueba", [Row("t", [avatar("MA", 32), Col("tt", [T("Mamba", "bodyM"), T("Día 12 de 30 · desde el 12 dic", "small", "texto-suave", tnum=True)], gap=0, sizingH="fill"), etiqueta("En curso", "En prueba")], gap=10, sizingH="fill"), progress("Normal")]),
            section("Grupo de WhatsApp", "6 faltan"),
            lista("whatsapp", [fila_l("Interruptor", "Chispa", "Entró hoy · TH12", "whatsapp-logo"), fila_l("Interruptor", "Rayo", "Miembro · TH13", "whatsapp-logo")]),
            card("nota hoja", [Row("t", [Ic("info", color="info", size=20), T("En la fase 1 las casillas y las multicuentas se editan en la hoja de Google; la app solo las muestra.", "small", "texto", sizingH="fill")], gap=10, sizingH="fill", crossAlign="min")], fill="info-suave"),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Miembros", height=1640)

if want("z3"):
    pares = [("Dark Shadow II", "Pulga"), ("Mini Mamba", "Mamba"), ("Tormentita", "Tormenta")]
    rows = []
    for i, (a, b) in enumerate(pares):
        if i: rows.append(divider())
        rows.append(Row(f"mc {a}", [Col("a", [T(a, "bodyM"), T("Cuenta secundaria", "cap", "texto-suave")], gap=0, sizingH="fill"), Ic("arrow-right", color="texto-suave", size=18),
                                    Col("b", [T(b, "bodyM", textAlign="right"), T("Principal", "cap", "texto-suave", textAlign="right")], gap=0, crossAlign="max", sizingH="fill")], gap=10, sizingH="fill", padding=[12, 16, 12, 16]))
    place("Líderes · Multicuentas", 2 * STEP, YL, [topbar("Multicuentas", "Cuentas de la misma persona", ["plus"]),
        body([card("explica", [T("Sirve para no contar dos veces a la misma persona en ascensos y en la liga.", "small", "texto-suave")]), Col("pares", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie"))])], height=700)

# ---------------- Sistema ----------------
if want("s1"):
    place("Inicio · Cargando", 0 * STEP, YS, [
        Col("centro", [crest(96, "shield-star-duo"), T("Pollos Hermanos", "h1", textAlign="center"), T("Clan de Clash of Clans", "small", "texto-suave"),
                       Row("carga", [E("p1", 8, 8, "oro"), E("p2", 8, 8, "oro-suave"), E("p3", 8, 8, "oro-suave")], gap=8, padding=[24, 0, 0, 0])],
            width=W, sizingH="fixed", gap=10, crossAlign="center", padding=[300, PAD, 0, PAD]),
    ], height=H)

if want("s2"):
    sk = lambda w, h: R("hueso", w, h, "superficie-presionada", cornerRadius=8)
    place("Sin conexión", 1 * STEP, YS, [
        header("Guerra", "vs Los Vikingos del Norte"),
        body([
            card("aviso offline", [Row("t", [Ic("wifi-high", color="aviso", size=22), Col("tt", [T("Sin conexión", "bodyM", "aviso"), T("Mostrando datos de hace 2 h. Se actualizan solos al volver.", "small")], gap=2, sizingH="fill")], gap=10, sizingH="fill", crossAlign="min"),
                                   btn("Reintentar", "Tonal", "arrows-clockwise")], fill="aviso-suave"),
            card("cargando", [sk(120, 14), sk(313, 44), sk(200, 14), sk(313, 8)], gap=12),
            card("cargando 2", [sk(160, 14), sk(313, 40), sk(313, 40), sk(313, 40)], gap=12),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Guerra", height=H)

if want("s3"):
    place("Ajustes", 2 * STEP, YS, [
        topbar("Ajustes"),
        body([
            section("Apariencia"),
            card("tema", [T("Tema", "bodyM"), seg(["Sistema", "Claro", "Oscuro"], "Sistema")]),
            section("Datos"),
            lista("datos", [fila_l("Valor", "Última actualización", "Cada 15 min (guerras) y cada hora (miembros)", "arrows-clockwise", valor="hace 4 min"), fila_l("Flecha", "Fuente de datos", "Hoja de Google · Apps Script", "link")]),
            section("Cuenta"),
            lista("cuenta", [fila_l("Flecha", "Zona de líderes", "Entrar con PIN", "lock-simple"), fila_l("Flecha", "Este soy yo", "Disponible en la fase 2", "user-circle"), fila_l("Flecha", "Avisos", "Disponible en la fase 2", "bell")]),
            section("Acerca de"),
            lista("acerca", [fila_l("Flecha", "Pollos Hermanos 1.0.0", "Contenido no oficial: no está afiliado a Supercell", "info")]),
        ]),
    ], height=1100)
save(); print("listo miembros/líderes/sistema")
