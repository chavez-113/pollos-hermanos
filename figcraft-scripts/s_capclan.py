import sys
from common import *
fc.cmd("page.select", id=3)
STEP = W + 80
ONLY = sys.argv[1:]
def want(k): return not ONLY or k in ONLY
YC, YK = 3600, 5400

def barras(vals, color="oro", h=100, labels=("sep", "dic"), name="barras"):
    mx = max(vals)
    return Col(name, [Row("b", [Col(f"b{i}", [R("barra", 16, max(4, round(h * x / mx)), color if i < len(vals) - 1 else "aviso", cornerRadius=[4, 4, 0, 0])], height=h, sizingV="fixed", mainAlign="max", sizingH="fill", crossAlign="center") for i, x in enumerate(vals)], gap=4, sizingH="fill", crossAlign="max"),
                      Row("l", [T(labels[0], "cap", "texto-suave"), T(labels[1], "cap", "texto-suave")], sizingH="fill", mainAlign="spaceBetween")], gap=6, sizingH="fill")

if want("c1"):
    part = [("Pulga", "6/6", "24.800", "Completo"), ("Mamba", "6/6", "23.150", "Completo"), ("Toro Loco", "5/6", "19.900", "Normal"), ("Kraken", "2/6", "7.400", "Aviso"), ("Nube", "0/6", "0", "Malo")]
    rows = []
    for i, (n, a, o, e) in enumerate(part):
        if i: rows.append(divider())
        rows.append(Col(f"p {n}", [Row("t", [avatar(n[:2].upper(), 32), Col("tt", [T(n, "bodyM"), T(f"{a} ataques", "small", "derrota" if a.startswith("0") else "texto-suave", tnum=True)], gap=0, sizingH="fill"),
                                             Row("o", [Ic("coins", color="oro", size=16), T(o, "num", tnum=True)], gap=4)], gap=10, sizingH="fill"), progress(e)], gap=8, sizingH="fill", padding=[10, 16, 10, 16]))
    place("Capital · Fin de semana", 0 * STEP, YC, [
        header("Capital", "Asaltos del fin de semana · 19 al 22 dic"),
        body([
            seg(["Actual", "Historial"], "Actual"),
            card("totales", [Row("e", [etiqueta("En curso", "En curso"), T("Termina en 1 d 6 h", "smallM", "texto-suave", tnum=True)], sizingH="fill", mainAlign="spaceBetween"),
                             Col("oro", [T("ORO SAQUEADO", "over", "texto-suave"), Row("v", [Ic("coins-duo", color="oro", size=32), T("412.300", "hero", tnum=True)], gap=8)], gap=4),
                             Row("m", [metric("118/150", "ataques"), metric("41", "distritos"), metric("6", "asaltos")], gap=8, sizingH="fill")], pad=18),
            card("faltan capital", [Row("t", [Ic("hourglass-medium", color="aviso", size=22), Col("tt", [T("12 no han atacado", "bodyM", "aviso"), T("Quedan 32 ataques por usar este fin de semana", "small")], gap=2, sizingH="fill")], gap=10, sizingH="fill"),
                                    btn("Copiar recordatorio", "Primario", "copy", fill=True)], fill="aviso-suave"),
            section("Participantes", "Ordenar: oro"),
            Col("participantes", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Capital", height=1340)

if want("c2"):
    weeks = [("12 dic", "389.200", "142/150", "1.040"), ("5 dic", "402.750", "147/150", "1.110"), ("28 nov", "355.100", "131/150", "980"), ("21 nov", "371.900", "139/150", "1.020")]
    rows = []
    for i, (d, o, a, m) in enumerate(weeks):
        if i: rows.append(divider())
        rows.append(Row(f"w {d}", [Col("t", [T(f"Fin de semana del {d}", "bodyM"), T(f"{a} ataques · {m} medallas", "small", "texto-suave", tnum=True)], gap=2, sizingH="fill"), Row("o", [Ic("coins", color="oro", size=16), T(o, "num", tnum=True)], gap=4), Ic("caret-right", color="texto-suave", size=18)], gap=10, sizingH="fill", padding=[12, 16, 12, 16]))
    place("Capital · Historial", 1 * STEP, YC, [
        header("Capital", "Los últimos 12 fines de semana"),
        body([
            seg(["Actual", "Historial"], "Historial"),
            card("gráfico oro", [Row("t", [T("Oro por fin de semana", "bodyM"), T("prom. 381 mil", "cap", "texto-suave")], sizingH="fill", mainAlign="spaceBetween"),
                                 barras([330, 352, 341, 369, 360, 372, 371, 355, 402, 389, 395, 412], labels=("29 sep", "19 dic"))]),
            Row("m", [metric("402 mil", "mejor fin de semana"), metric("24.800", "mayor botín")], gap=8, sizingH="fill"),
            Col("semanas", rows, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie")),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Capital", height=1100)

if want("k1"):
    nov = [("trend-up", "victoria", "Mamba subió a TH16", "hace 2 h"), ("crown", "oro", "Pulga llevó al Rey Bárbaro al nivel 95: ¡el máximo de TH15!", "hace 5 h"),
           ("trophy", "victoria", "Victoria vs Los Vikingos del Norte: 78★ a 71★ · 2 sin atacar", "ayer"), ("sign-in", "info", "Entró Chispa (TH12)", "ayer"), ("sign-out", "derrota", "Se fue Furia (TH11)", "hace 2 d")]
    nrows = []
    for i, (ic, c, t, w) in enumerate(nov):
        if i: nrows.append(divider())
        nrows.append(Row(f"n {i}", [Row("i", [Ic(ic, color=c, size=20)], width=36, height=36, sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=PILL, fill=v((c if c != "oro" else "oro") + "-suave")),
                                    Col("t", [T(t, "body"), T(w, "cap", "texto-suave")], gap=2, sizingH="fill")], gap=12, sizingH="fill", crossAlign="min"))
    mes = [("Guerras ganadas", "6", "4", True), ("Ataques usados", "93 %", "88 %", True), ("Donaciones", "41.2 mil", "45.9 mil", False), ("Oro de capital", "1,58 M", "1,49 M", True)]
    mrows = [Row("cab", [T("", "over", sizingH="fill"), T("DIC", "over", "texto-suave", width=64, sizingH="fixed", textAlign="right"), T("NOV", "over", "texto-suave", width=64, sizingH="fixed", textAlign="right"), T("", "over", width=20, sizingH="fixed")], sizingH="fill")]
    for n, a, b, up in mes:
        mrows += [divider(), Row(f"m {n}", [T(n, "body", sizingH="fill"), T(a, "num", width=64, sizingH="fixed", textAlign="right", tnum=True), T(b, "num", "texto-suave", width=64, sizingH="fixed", textAlign="right", tnum=True), Ic("trend-up" if up else "trend-down", color="victoria" if up else "derrota", size=18)], sizingH="fill")]
    place("Clan · Resumen", 0 * STEP, YK, [
        header("Clan", "Lo que pasa en Pollos Hermanos"),
        body([
            card("clan", [Row("c", [crest(64, "shield-star-duo"), Col("t", [T("Pollos Hermanos", "h2"), T("#2JCV9C9CC · Nivel 18", "small", "texto-suave", tnum=True), etiqueta("Empate", "Liga Cristal I")], gap=4, sizingH="fill")], gap=14, sizingH="fill"),
                          Row("m", [metric("47/50", "miembros"), metric("312", "victorias"), metric("4", "racha")], gap=8, sizingH="fill")], pad=18),
            section("Novedades", "Últimos 3 días"),
            card("novedades", nrows, gap=12),
            card("mvp", [Row("t", [Ic("medal-duo", color="oro", size=28), Col("tt", [T("MVP de diciembre", "over", "oro"), T("Pulga", "h2")], gap=2, sizingH="fill"), avatar("PU", 40)], gap=12, sizingH="fill"),
                         Row("m", [metric("48 ★", "en guerras"), metric("100 %", "ataques"), metric("3.120", "donadas")], gap=8, sizingH="fill")], fill="oro-suave"),
            card("mes vs mes", [T("Diciembre contra noviembre", "bodyM")] + mrows, gap=10),
            card("récords", [T("Récords del clan", "bodyM"),
                             fila_l("Valor", "Mejor ataque", "Pulga (TH15) a un TH16 · 100 %", "star"),
                             fila_l("Valor", "Racha más larga", "9 victorias seguidas · oct 2026", "fire"),
                             fila_l("Valor", "Mayor botín de capital", "Pulga · 26.400 · 14 nov", "coins")], gap=4, pad=[16, 0, 8, 0]),
        ], pad=(4, PAD, 104, PAD)),
    ], nav="Clan", height=1900)

if want("k2"):
    movs = [("Hoy", [("sign-in", "info", "Entró Chispa", "TH12 · 10:42")]), ("Ayer", [("sign-in", "victoria", "Volvió Nube", "TH14 · 18:05"), ("sign-out", "derrota", "Se fue Furia", "TH11 · estuvo 23 días")]),
            ("15 dic", [("sign-in", "info", "Entró Rayo", "TH13 · 09:12"), ("sign-out", "derrota", "Se fue Coyote", "TH12 · estuvo 4 meses")])]
    kids = [seg(["Novedades", "Altas y bajas"], "Altas y bajas"), Row("m", [metric("+9", "entraron"), metric("-6", "se fueron"), metric("47", "hoy")], gap=8, sizingH="fill")]
    for d, items in movs:
        kids.append(T(d.upper(), "over", "texto-suave"))
        kids.append(lista(f"día {d}", [Row(f"x {t}", [Ic(ic, color=c, size=22), Col("t", [T(t, "bodyM"), T(dd, "small", "texto-suave")], gap=2, sizingH="fill"), Ic("caret-right", color="texto-suave", size=18)], gap=12, sizingH="fill", padding=[12, 16, 12, 16]) for ic, c, t, dd in items]))
    place("Clan · Altas y bajas", 1 * STEP, YK, [topbar("Movimientos", "Registro permanente del clan"), body(kids, gap=12)], height=980)

if want("k3"):
    # estadísticas: ranked + ejército + defensa
    ligas = [("Leyenda", 3), ("Titán", 9), ("Campeón", 14), ("Maestro", 12), ("Cristal", 7), ("Otras", 2)]
    mx = 14
    lrows = [Row(f"l {n}", [T(n, "small", width=70, sizingH="fixed"), F("pista", [R("barra", round(220 * c / mx), 12, "graf/2", cornerRadius=4)], height=12, sizingH="fill", cornerRadius=4), T(str(c), "num", width=24, sizingH="fixed", textAlign="right", tnum=True)], gap=10, sizingH="fill") for n, c in ligas]
    place("Clan · Estadísticas", 2 * STEP, YK, [
        topbar("Estadísticas", "Ranked, defensa y ejército del clan"),
        body([
            card("ranked", [Row("t", [T("Ligas ranked del clan", "bodyM"), T("47 jugadores", "cap", "texto-suave")], sizingH="fill", mainAlign="spaceBetween")] + lrows, gap=10),
            card("defensa", [T("Defensa en guerra", "bodyM"), Row("m", [metric("1,7 ★", "recibidas por base"), metric("62 %", "destrucción media")], gap=8, sizingH="fill"),
                             T("Las bases con menos estrellas recibidas este mes: Mamba (0,8 ★), Toro Loco (1,1 ★)", "small", "texto-suave")]),
            card("héroes", [T("Héroes al máximo de su TH", "bodyM"), Row("x", [T("38 %", "h1", "oro", tnum=True), T("de los héroes del clan", "small", "texto-suave")], gap=8, crossAlign="baseline"), progress("Normal"),
                            T("Faltan 112 niveles para que todos lleguen al máximo de su TH", "small", "texto-suave")]),
        ]),
    ], height=1020)
save(); print("listo capital/clan")
