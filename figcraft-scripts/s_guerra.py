import sys
from common import *
fc.cmd("page.select", id=3)
STEP = W + 80
Y = 0
ONLY = sys.argv[1:] 
def want(k): return not ONLY or k in ONLY

def lado(nombre, est, destr, crest_ic, align="min"):
    return Col("lado " + nombre, [crest(44, crest_ic), T(nombre, "smallM", name="clan", textAlign="center" if align == "center" else "left"),
                                  T(est, "hero", name="estrellas", tnum=True), T(destr, "small", "texto-suave", name="destrucción", tnum=True)],
               gap=4, crossAlign=align, sizingH="fill")

def marcador(estado_tipo, estado_txt, tiempo, a, b, barras=True):
    kids = [Row("estado", [etiqueta(estado_tipo, estado_txt), T(tiempo, "smallM", "texto-suave", name="tiempo", tnum=True)], sizingH="fill", mainAlign="spaceBetween"),
            Row("lados", [lado(*a, "shield-star-duo"), T("vs", "h3", "texto-suave", name="vs"), lado(*b, "shield-duo", align="max")], sizingH="fill", gap=8, crossAlign="center")]
    if barras:
        kids += [Col("ataques", [Row("t", [T("Ataques usados", "cap", "texto-suave"), T("24 / 30  ·  21 / 30", "cap", "texto-suave", tnum=True)], sizingH="fill", mainAlign="spaceBetween"),
                                 progress("Normal")], gap=6, sizingH="fill")]
    return card("marcador", kids, gap=14, pad=18)

def faltan_card():
    return card("faltan por atacar", [
        Row("t", [Ic("hourglass-medium", color="aviso", size=22), Col("tt", [T("Faltan 6 por atacar", "bodyM", "aviso", name="titulo"),
              T("Tormenta, Kraken, Nube, Rayo, Chispa y Lobo", "small", "texto", name="nombres")], gap=2, sizingH="fill")], gap=10, sizingH="fill", crossAlign="min"),
        Row("acciones", [btn("Copiar para el chat", "Primario", "copy", fill=True), iconbtn("whatsapp-logo", color="sobre-oro-suave", fill="oro-suave", size=48)], gap=8, sizingH="fill"),
    ], fill="aviso-suave")

ALINEACION = [("Completo", "Pulga", 15, 1, "2/2 ataques", "100 %", 3), ("Completo", "Mamba", 15, 2, "2/2 ataques", "92 %", 2),
              ("Pendiente", "Tormenta", 14, 3, "1/2 · le queda 1", "88 %", 2), ("Completo", "Toro Loco", 14, 4, "2/2 ataques", "100 %", 3),
              ("Sin atacar", "Kraken", 14, 5, "0/2 · sin atacar", "—", 0), ("Completo", "ElChino", 13, 6, "2/2 ataques", "76 %", 2)]

def tabla_th(rows):
    head = Row("cabecera", [T("TH", "over", "texto-suave", sizingH="fill"), T("NOSOTROS", "over", "texto-suave", width=90, sizingH="fixed", textAlign="right"),
                            T("RIVAL", "over", "texto-suave", width=90, sizingH="fixed", textAlign="right")], sizingH="fill")
    kids = [head]
    for t, a, b in rows:
        ca = "victoria" if a > b else ("derrota" if a < b else "texto")
        kids += [divider(), Row(f"th {t}", [Row("x", [th(t)], sizingH="fill"), T(str(a), "num", ca, width=90, sizingH="fixed", textAlign="right", tnum=True),
                                         T(str(b), "num", width=90, sizingH="fixed", textAlign="right", tnum=True)], sizingH="fill")]
    return card("enfrentamiento por TH", [Row("t", [T("Enfrentamiento por TH", "bodyM"), Ic("info", color="texto-suave", size=18)], sizingH="fill", mainAlign="spaceBetween")] + kids, gap=10)

TH_ROWS = [(15, 4, 3), (14, 9, 8), (13, 8, 10), (12, 5, 5), (11, 4, 4)]

# 1. Guerra en curso
if want("g1"):
    place("Guerra · En curso", 0 * STEP, Y, [
        header("Guerra", "vs Los Vikingos del Norte · 30 vs 30"),
        body([
            seg(["Actual", "Historial"], "Actual"),
            marcador("En curso", "En curso", "Quedan 5 h 12 min", ("Pollos Hermanos", "71", "84,2 %"), ("Los Vikingos", "63", "76,5 %")),
            faltan_card(),
            section("Alineación", "Ver los 30"),
            chips(["Todos", "Faltan (6)", "Completos"], "Todos"),
            lista("alineación", [fila_j(*r) for r in ALINEACION]),
            tabla_th(TH_ROWS),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Guerra", height=1640)

# 2. Preparación
if want("g2"):
    plan = [("1", "Pulga", "TH15", "#1", "TH15"), ("2", "Mamba", "TH15", "#2", "TH15"), ("3", "Tormenta", "TH14", "#4", "TH14"), ("4", "Toro Loco", "TH14", "#3", "TH14"), ("5", "Kraken", "TH14", "#6", "TH13")]
    filas = []
    for i, (p, n, t, o, ot) in enumerate(plan):
        if i: filas.append(divider())
        filas.append(Row(f"plan {n}", [avatar(p, 32), Col("q", [T(n, "bodyM"), T(t, "cap", "texto-suave")], gap=0, sizingH="fill"), Ic("arrow-right", color="texto-suave", size=18),
                                       Col("o", [T(o, "num", tnum=True, textAlign="right"), T(ot, "cap", "texto-suave", textAlign="right")], gap=0, crossAlign="max", width=56, sizingH="fixed")], gap=10, sizingH="fill"))
    place("Guerra · Preparación", 1 * STEP, Y, [
        header("Guerra", "vs Clan Fénix · 30 vs 30"),
        body([
            seg(["Actual", "Historial"], "Actual"),
            marcador("Preparación", "Preparación", "Empieza en 14 h 30 min", ("Pollos Hermanos", "0", "—"), ("Clan Fénix", "0", "—"), barras=False),
            card("plan de ataque", [Row("t", [Col("tt", [T("Plan de ataque sugerido", "bodyM"), T("Cada uno ataca a su espejo o al más cercano de su TH", "small", "texto-suave")], gap=2, sizingH="fill"), Ic("target-duo", color="oro", size=28)], gap=10, sizingH="fill", crossAlign="min")] + filas +
                 [Row("acciones", [btn("Copiar plan", "Tonal", "copy", fill=True), btn("Ver los 30", "Texto")], gap=8, sizingH="fill")]),
            tabla_th(TH_ROWS),
            card("ir a bases", [Row("r", [Ic("map-trifold", color="oro", size=24), Col("t", [T("Bases de guerra para tu TH", "bodyM"), T("39 bases recomendadas · TH6 a TH18", "small", "texto-suave")], gap=2, sizingH="fill"), Ic("caret-right", color="texto-suave", size=20)], gap=12, sizingH="fill")]),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Guerra", height=1420)

# 3. Historial
if want("g3"):
    res = [("Victoria", "Los Vikingos del Norte", "Normal · 12 dic", "78 ★ 71", 3), ("Victoria", "Clan Fénix", "Normal · 9 dic", "84 ★ 80", 3),
           ("Derrota", "Guerreros MX", "Normal · 6 dic", "66 ★ 74", 1), ("Victoria", "Ronda 7 · Titanes", "Liga · 8 dic", "41 ★ 35", 3),
           ("Empate", "Ronda 6 · Lobos Grises", "Liga · 7 dic", "39 ★ 39", 2), ("Victoria", "Los Halcones", "Normal · 3 dic", "88 ★ 61", 3)]
    filas = []
    for i, (r, n, d, s, _) in enumerate(res):
        if i: filas.append(divider())
        filas.append(Row(f"guerra {n}", [Col("t", [T(n, "bodyM"), T(d, "small", "texto-suave")], gap=2, sizingH="fill"),
                                          Col("d", [etiqueta(r), T(s, "num", tnum=True, textAlign="right")], gap=4, crossAlign="max"), Ic("caret-right", color="texto-suave", size=18)], gap=10, sizingH="fill", padding=[12, 16, 12, 16]))
    place("Guerra · Historial", 2 * STEP, Y, [
        header("Guerra", "Historial de guerras normales y de liga"),
        body([
            seg(["Actual", "Historial"], "Historial"),
            Row("métricas", [metric("23-6", "victorias-derrotas"), metric("4", "racha actual"), metric("91 %", "ataques usados")], gap=8, sizingH="fill"),
            card("gráfico", [Row("t", [T("Ataques usados por guerra", "bodyM"), T("últimas 12", "cap", "texto-suave")], sizingH="fill", mainAlign="spaceBetween"),
                             Row("barras", [Col(f"b{i}", [R("barra", 18, h, "oro" if h > 60 else "aviso", cornerRadius=[4, 4, 0, 0])], height=90, sizingV="fixed", mainAlign="max") for i, h in enumerate([80, 86, 72, 90, 64, 88, 52, 84, 90, 78, 86, 82])], gap=9, sizingH="fill", crossAlign="max"),
                             Row("leyenda", [T("oct", "cap", "texto-suave"), T("dic", "cap", "texto-suave")], sizingH="fill", mainAlign="spaceBetween")]),
            Row("filtros", [chips(["Todas", "Normales", "Liga"], "Todas"), Row("mes", [T("Dic 2026", "smallM"), Ic("caret-down", size=16)], gap=4)], sizingH="fill", mainAlign="spaceBetween"),
            Col("lista", filas, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Guerra", height=1300)

# 4. Detalle de guerra
if want("g4"):
    det = [("Pulga", 15, 1, ["#1 TH15 ★★★ 100 %", "#3 TH14 ★★★ 100 %"], "Defendió: 1 vez · ★★ 81 %"),
           ("Mamba", 15, 2, ["#2 TH15 ★★ 92 %", "#5 TH14 ★★★ 100 %"], "Defendió: 2 veces · ★★★ 100 %"),
           ("Tormenta", 14, 3, ["#4 TH14 ★★ 88 %", "—  no usó su 2.º ataque"], "Defendió: 1 vez · ★ 54 %")]
    cards = []
    for n, t, p, ats, dfn in det:
        cards.append(card(f"jugador {n}", [Row("c", [avatar(str(p), 32), T(n, "bodyM"), th(t)], gap=8)] +
                          [Row("a", [Ic("sword", color="texto-suave", size=16), T(a, "small", "derrota" if a.startswith("—") else "texto", tnum=True)], gap=8) for a in ats] +
                          [Row("d", [Ic("shield", color="texto-suave", size=16), T(dfn, "small", "texto-suave", tnum=True)], gap=8)], gap=8))
    place("Guerra · Detalle", 3 * STEP, Y, [
        topbar("vs Guerreros MX", "Guerra normal · 6 dic · 30 vs 30", ["share-network"]),
        body([
            card("resultado", [Row("r", [etiqueta("Derrota"), T("66 ★ 74", "h2", tnum=True)], sizingH="fill", mainAlign="spaceBetween"),
                               Row("m", [metric("81,3 %", "destrucción"), metric("52/60", "ataques"), metric("8", "sin atacar")], gap=8, sizingH="fill")]),
            seg(["Ataques", "Defensa", "Perdidos"], "Ataques"),
        ] + cards),
    ], height=1100)

# 5. Bases
if want("g5"):
    def base_card(nombre, nota, tipo):
        return card(f"base {nombre}", [
            F("imagen", [Row("ph", [Ic("map-trifold", color="texto-suave", size=32), T("Vista previa de la base", "small", "texto-suave")], gap=8, x=90, y=58)], width=321, height=150, sizingH="fill", cornerRadius=12, fill=v("superficie-presionada")),
            Row("t", [Col("tt", [T(nombre, "bodyM"), T(nota, "small", "texto-suave")], gap=2, sizingH="fill"), etiqueta("Preparación", tipo)], gap=8, sizingH="fill"),
            Row("acciones", [btn("Abrir en el juego", "Primario", "arrow-square-out", fill=True), iconbtn("copy", color="sobre-oro-suave", fill="oro-suave", size=48)], gap=8, sizingH="fill"),
        ])
    place("Bases", 4 * STEP, Y, [
        topbar("Bases", "Recomendadas por los líderes", ["magnifying-glass"]),
        body([
            chips(["TH13", "TH14", "TH15", "TH16"], "TH14", "ths"),
            seg(["Guerra", "Clasificatorias", "Farmeo"], "Guerra"),
            base_card("Base de guerra 1", "Contra catapulta explosiva", "Guerra"),
            base_card("Base de guerra 2", "Contra catapulta explosiva", "Guerra"),
            base_card("Base de guerra 3", "Contra cazahéroes", "Guerra"),
        ]),
    ], height=1260)
save()
print("listo guerra")
