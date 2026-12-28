import sys
from common import *
fc.cmd("page.select", id=3)
STEP = W + 80
Y = 1800
ONLY = sys.argv[1:]
def want(k): return not ONLY or k in ONLY

def ronda_dot(n, est):
    col = {"V": "victoria", "D": "derrota", "E": "info", "C": "aviso", "P": "borde"}[est]
    txtc = "sobre-oro" if est in "VDE" else ("sobre-oro-suave" if est == "C" else "texto-suave")
    fillc = col if est in "VDE" else ("aviso-suave" if est == "C" else "superficie-presionada")
    return Col(f"ronda {n}", [Row("c", [T(est if est in "VDE" else ("•" if est == "C" else str(n)), "smallM", txtc, textAlign="center")], width=36, height=36,
                                  sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=PILL, fill=v(fillc)),
                              T(f"R{n}", "cap", "texto-suave")], gap=4, crossAlign="center", sizingH="fill")

GRUPO = [(1, "Titanes del Sur", "132", "1.802 %"), (2, "Pollos Hermanos", "127", "1.761 %"), (3, "Lobos Grises", "119", "1.690 %"),
         (4, "Los Halcones", "108", "1.611 %"), (5, "Clan Fénix", "97", "1.540 %"), (6, "Guerreros MX", "90", "1.498 %"),
         (7, "Reyes del Norte", "84", "1.430 %"), (8, "Furia Roja", "71", "1.302 %")]

def tabla_grupo():
    kids = [Row("cab", [T("#", "over", "texto-suave", width=22, sizingH="fixed"), T("CLAN", "over", "texto-suave", sizingH="fill"),
                        T("★", "over", "texto-suave", width=44, sizingH="fixed", textAlign="right"), T("DESTR.", "over", "texto-suave", width=70, sizingH="fixed", textAlign="right")], sizingH="fill", padding=[0, 16, 0, 16])]
    for p, n, s, d in GRUPO:
        ours = n == "Pollos Hermanos"
        kids.append(Row(f"pos {p}", [T(str(p), "num", "oro" if ours else "texto-suave", width=22, sizingH="fixed", tnum=True),
                                     Row("c", [crest(26, "shield-star-duo" if ours else "shield-duo"), T(n, "bodyM" if ours else "body")], gap=8, sizingH="fill"),
                                     T(s, "num", width=44, sizingH="fixed", textAlign="right", tnum=True), T(d, "small", "texto-suave", width=70, sizingH="fixed", textAlign="right", tnum=True)],
                        sizingH="fill", padding=[8, 16, 8, 16], **({"fill": v("oro-suave")} if ours else {})))
    return Col("tabla del grupo", kids, sizingH="fill", gap=2, padding=[14, 0, 10, 0], cornerRadius=16, clip=True, fill=v("superficie"))

if want("l1"):
    rank = [("Pulga", 15, "18 ★", "6/6 rondas"), ("Mamba", 15, "16 ★", "6/6 rondas"), ("Toro Loco", 14, "15 ★", "6/6 rondas"), ("Tormenta", 14, "13 ★", "5/6 · 1 perdida")]
    rk = []
    for i, (n, t, s, d) in enumerate(rank):
        if i: rk.append(divider())
        rk.append(Row(f"r {n}", [T(f"{i+1}", "numL", "oro" if i == 0 else "texto-suave", width=24, sizingH="fixed", tnum=True), Col("t", [Row("n", [T(n, "bodyM"), th(t)], gap=6), T(d, "small", "derrota" if "perdida" in d else "texto-suave")], gap=2, sizingH="fill"), T(s, "num", tnum=True)], gap=10, sizingH="fill"))
    place("Liga · Actual", 0 * STEP, Y, [
        header("Liga", "Temporada dic 2026 · Liga Cristal I"),
        body([
            seg(["Actual", "Historial", "Alineación"], "Actual"),
            card("posición", [Row("p", [Col("t", [T("VAMOS", "over", "texto-suave"), Row("pos", [T("2.º", "hero", "oro", tnum=True), T("de 8", "h3", "texto-suave")], gap=6, crossAlign="baseline"),
                                                   T("4 victorias · 1 empate · 1 derrota", "small", "texto-suave")], gap=2, sizingH="fill"), Ic("trophy-duo", color="oro", size=56)], sizingH="fill"),
                              Row("rondas", [ronda_dot(1, "V"), ronda_dot(2, "V"), ronda_dot(3, "D"), ronda_dot(4, "V"), ronda_dot(5, "E"), ronda_dot(6, "V"), ronda_dot(7, "C")], sizingH="fill", gap=4),
                              Row("nota", [Ic("sword", color="aviso", size=16), T("Ronda 7 en curso vs Furia Roja · quedan 9 h", "small", "aviso")], gap=6)], gap=16, pad=18),
            section("Tabla del grupo", "Así suma el juego"),
            tabla_grupo(),
            section("Ranking del clan", "Ver los 15"),
            card("ranking", rk, gap=10),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Liga", height=1500)

if want("l2"):
    ats = [("1", "Pulga", 15, "#1 TH15", 3, "100 %"), ("2", "Mamba", 15, "#2 TH15", 2, "94 %"), ("3", "Toro Loco", 14, "#3 TH15", 2, "81 %"),
           ("4", "Tormenta", 14, "—", 0, "pendiente"), ("5", "Kraken", 14, "#5 TH14", 3, "100 %"), ("6", "ElChino", 13, "#7 TH13", 3, "100 %")]
    rows = []
    for i, (p, n, t, o, s, d) in enumerate(ats):
        if i: rows.append(divider())
        rows.append(Row(f"a {n}", [avatar(p, 32), Col("t", [Row("n", [T(n, "bodyM"), th(t)], gap=6), T(("Atacó a " + o) if o != "—" else "Aún no ataca", "small", "texto-suave" if o != "—" else "aviso")], gap=2, sizingH="fill"),
                                   Col("d", [stars(s), T(d, "cap", "texto-suave", tnum=True)], gap=4, crossAlign="max")], gap=10, sizingH="fill", padding=[10, 16, 10, 16]))
    place("Liga · Ronda", 1 * STEP, Y, [
        topbar("Ronda 7 · vs Furia Roja", "15 vs 15 · 1 ataque cada uno", ["share-network"]),
        body([
            card("marcador ronda", [Row("e", [etiqueta("En curso"), T("Quedan 9 h 04 min", "smallM", "texto-suave", tnum=True)], sizingH="fill", mainAlign="spaceBetween"),
                                    Row("m", [Col("a", [T("Nosotros", "small", "texto-suave"), T("33 ★", "h1", tnum=True), T("88,1 %", "small", "texto-suave", tnum=True)], gap=0, sizingH="fill"),
                                              Col("b", [T("Furia Roja", "small", "texto-suave", textAlign="right"), T("27 ★", "h1", tnum=True, textAlign="right"), T("71,4 %", "small", "texto-suave", tnum=True, textAlign="right")], gap=0, crossAlign="max", sizingH="fill")], sizingH="fill"),
                                    Row("t", [T("Ataques 12/15", "cap", "texto-suave", tnum=True), T("Faltan 3", "cap", "aviso")], sizingH="fill", mainAlign="spaceBetween"), progress("Normal")]),
            Col("ataques", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
        ]),
    ], height=1060)

if want("l3"):
    elegidos = [("Pulga", 15, "18 ★ · 6/6", True), ("Mamba", 15, "16 ★ · 6/6", True), ("Toro Loco", 14, "15 ★ · 6/6", True), ("Kraken", 14, "Prefiere: dentro", True), ("Tormenta", 14, "1 ataque perdido", False)]
    rows = []
    for i, (n, t, d, ok) in enumerate(elegidos):
        if i: rows.append(divider())
        box = Row("casilla", [Ic("check", color="sobre-oro", size=16)] if ok else [], width=24, height=24, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=6,
                  **({"fill": v("oro")} if ok else {"stroke": v("texto-suave"), "strokeWeight": 2, "strokeAlign": "inside"}))
        rows.append(Row(f"e {n}", [box, Col("t", [Row("n", [T(n, "bodyM"), th(t)], gap=6), T(d, "small", "derrota" if "perdido" in d else "texto-suave")], gap=2, sizingH="fill")], gap=12, sizingH="fill", padding=[10, 16, 10, 16]))
    reemplazos = [fila_l("Flecha", "Nube · TH14", "Inscrito · 9 ★ la última liga · Dentro", "user-switch"), fila_l("Flecha", "Rayo · TH13", "Inscrito · activo hace 1 h", "user-switch")]
    place("Liga · Alineación", 2 * STEP, Y, [
        header("Liga", "Alineación sugerida para la próxima liga"),
        body([
            seg(["Actual", "Historial", "Alineación"], "Alineación"),
            card("próxima liga", [Row("t", [Ic("calendar-check", color="info", size=24), Col("tt", [T("Próxima liga: 1 de enero", "bodyM"), T("Inscripción abierta del 1 al 2 · 15 vs 15", "small", "texto-suave")], gap=2, sizingH="fill")], gap=12, sizingH="fill", crossAlign="min")], fill="info-suave"),
            Row("c", [T("15 elegidos de 22 inscritos", "smallM"), T("Ordenar: rendimiento", "smallM", "oro")], sizingH="fill", mainAlign="spaceBetween"),
            Col("elegidos", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
            section("Reemplazos recomendados"),
            lista("reemplazos", reemplazos),
            btn("Copiar alineación", "Primario", "copy", fill=True),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Liga", height=1240)

if want("l4"):
    temps = [("Nov 2026", "Cristal I", "1.º", "Ascenso", "victoria"), ("Oct 2026", "Cristal II", "2.º", "Ascenso", "victoria"), ("Sep 2026", "Cristal II", "4.º", "Se mantiene", "info"), ("Ago 2026", "Cristal II", "7.º", "Descenso", "derrota")]
    cards = []
    for t, l, p, r, c in temps:
        cards.append(card(f"temporada {t}", [Row("h", [Row("pos", [T(p, "h1", "oro", tnum=True)], width=56, sizingH="fixed"), Col("t", [T(t, "bodyM"), T(l, "small", "texto-suave")], gap=2, sizingH="fill"),
                                                       I(f"Etiqueta|Tipo={'Victoria' if c=='victoria' else ('Derrota' if c=='derrota' else 'Empate')}", props={"Texto": r})], gap=10, sizingH="fill"),
                                             Row("m", [metric("5-1-1", "V-E-D"), metric("131", "estrellas"), metric("96 %", "ataques")], gap=8, sizingH="fill")]))
    place("Liga · Historial", 3 * STEP, Y, [
        header("Liga", "Todas las temporadas registradas"),
        body([seg(["Actual", "Historial", "Alineación"], "Historial")] + cards, pad=(4, PAD, 104, PAD)),
    ], nav="Liga", height=1100)
save(); print("listo liga")
