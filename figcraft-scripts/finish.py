import sys
from common import *
from tokens import COL
STEP = W + 80
ROWS = {3: [("Guerra", 0), ("Liga", 1800), ("Capital", 3600), ("Clan", 5400), ("Miembros", 7400), ("Zona de líderes · fase 1 con PIN", 9300), ("Sistema", 11000)],
        5: [("Identidad y cuenta", 0), ("Plan de guerra, mi guerra y anuncios", 1900), ("Avisos, push y widgets", 3600)]}
steps = sys.argv[1:] or ["tidy", "fit", "labels", "guide", "dark"]

def tops(page):
    doc = fc.tool("inspect_document", depth=2, fields=["name", "type", "height", "y"])
    cur = next(p for p in doc["pages"] if p["id"] == page)
    return cur.get("children", [])

if "tidy" in steps:
    import json
    K = json.load(open("comps.json"))
    fc.cmd("page.select", id=2)
    order = ["Botón", "Chip", "Segmento", "Etiqueta", "Insignia TH", "Estrellas", "Avatar", "Interruptor", "Métrica", "Progreso", "Búsqueda", "Sello fase", "Barra de estado", "Fila jugador", "Fila lista", "Navegación"]
    x, y, colw = 40, 260, 0
    col_x = 40
    # columna 1: piezas pequeñas apiladas; columna 2: filas; columna 3: navegación
    cols = [order[:13], ["Fila jugador", "Fila lista"], ["Navegación"]]
    for group in cols:
        y = 260; maxw = 0
        for n in group:
            sid = K[n]["set"]
            fc.tool("set_properties", ids=[sid], props={"x": col_x, "y": y}, fields=[])
            nd = fc.tool("get_node", id=sid, depth=0, fields=["width", "height"])
            y += nd["height"] + 48; maxw = max(maxw, nd["width"])
        col_x += maxw + 120
    print("tidy")

if "fit" in steps:
    for page in (3, 5):
        fc.cmd("page.select", id=page)
        for f in tops(page):
            if f["type"] != "FRAME": continue
            kids = f.get("children", [])
            pila = next((k for k in kids if k["name"] == "pila"), None)
            if not pila: continue
            nav = next((k for k in kids if k["name"] == "navegación"), None)
            ph = fc.tool("get_node", id=pila["id"], depth=0, fields=["height"])["height"]
            h = max(H, round(ph))
            if h != round(f.get("height", 0)):
                fc.tool("set_properties", ids=[f["id"]], props={"height": h}, fields=[])
                if nav: fc.tool("set_properties", ids=[nav["id"]], props={"y": h - 80}, fields=[])
        print("fit", page)

if "labels" in steps:
    for page, rows in ROWS.items():
        fc.cmd("page.select", id=page)
        for t, y in rows:
            build(T(t.upper(), "over", "oro", name=f"rótulo {t}", fontSize=28, lineHeight=34, x=0, y=y - 70))
    print("labels")

if "guide" in steps:
    fc.cmd("page.select", id=1)
    md = open("/home/grupoplatinodev/Documents/ArtCraft/Agents/FigCraft/Pollos-Hermanos-DESIGN.md").read()
    fc.cmd("node.create", type="document", name="Guía de diseño", x=0, y=0, width=760, markdown=md, select=False)
    sw = []
    for n in COL:
        sw.append(Col(f"muestra {n}", [R("color", 120, 72, n, cornerRadius=12, stroke=v("borde"), strokeWeight=1), T(n, "smallM"), T(f"{COL[n][0]} · {COL[n][1]}", "cap", "texto-suave")], gap=6, width=120, sizingH="fixed"))
    filas = [Row(f"fila {i}", sw[i:i + 6], gap=16) for i in range(0, len(sw), 6)]
    claro = build(Col("Colores · Claro", [T("Colores", "h1")] + filas, x=900, y=0, padding=32, gap=20, fill=v("fondo"), cornerRadius=24))
    oscuro = build(Col("Colores · Oscuro", [T("Colores (modo oscuro)", "h1")] + filas, x=900, y=900, padding=32, gap=20, fill=v("fondo"), cornerRadius=24))
    fc.cmd("variable.setMode", ids=[oscuro], collection="Color", mode="Oscuro")
    tipo = [Row(f"estilo {k}", [T(k, "cap", "texto-suave", width=70, sizingH="fixed"), T({"hero": "71 ★ 63", "h1": "Guerra", "h2": "Pollos Hermanos", "h3": "Alineación", "num": "412.300", "numL": "1.240", "body": "Faltan 6 por atacar: Tormenta, Kraken…", "bodyM": "Copiar para el chat",
                                                                                         "small": "Activo hace 1 h · Veterano", "smallM": "Ver los 30", "cap": "estrellas", "over": "POLLOS HERMANOS"}[k], k, tnum=k in ("hero", "num", "numL"))], gap=16, crossAlign="baseline") for k in TS]
    tip = build(Col("Tipografía", [T("Tipografía", "h1"), T("Rubik para títulos y números (cifras tabulares) · Figtree para texto", "small", "texto-suave")] + tipo, x=1900, y=0, padding=32, gap=16, fill=v("superficie"), cornerRadius=24))
    finish_tnum()
    # estilos de texto reutilizables
    tree = fc.tool("get_node", id=tip, depth=3, fields=["name", "type"])
    for row in tree.get("children", []):
        if row.get("name", "").startswith("estilo "):
            k = row["name"][7:]
            txt = row["children"][1]["id"]
            try: fc.cmd("style.create", type="text", name=f"Pollos/{k}", **{"from": txt})
            except Exception as e: print("estilo", k, e)
    print("guide")

if "dark" in steps:
    pages = {p["id"]: p for p in fc.cmd("page.list")}
    for src, empty, name in ((3, 4, "Fase 1 · Oscuro"), (5, 6, "Fase 2 · Oscuro")):
        if empty in pages and pages[empty]["children"] == 0:
            fc.cmd("page.delete", id=empty)
        before = {p["id"] for p in fc.cmd("page.list")}
        fc.cmd("page.duplicate", id=src)
        new = [p for p in fc.cmd("page.list") if p["id"] not in before][0]["id"]
        fc.cmd("page.rename", id=new, name=name)
        fc.cmd("page.select", id=new)
        ids = [f["id"] for f in tops(new) if f["type"] == "FRAME"]
        fc.cmd("variable.setMode", ids=ids, collection="Color", mode="Oscuro")
        fc.cmd("page.setBackground", id=new, color="#0B0A08") if True else None
        print("dark", name, len(ids))
    order = ["Guía y tokens", "Componentes", "Fase 1 · Claro", "Fase 1 · Oscuro", "Fase 2 · Claro", "Fase 2 · Oscuro"]
    for i, n in enumerate(order):
        p = next(p for p in fc.cmd("page.list") if p["name"] == n)
        fc.cmd("page.move", id=p["id"], index=i)
    print(fc.cmd("page.list"))
save(); print("fin")
