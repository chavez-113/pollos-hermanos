from ui import *
PILL = 999
PAD = 20
CW = W - 2 * PAD  # 353

def card(name, kids, pad=16, gap=12, fill="superficie", **p):
    return Col(name, kids, sizingH="fill", padding=pad, gap=gap, cornerRadius=16, fill=v(fill), **p)

def section(title, action=None, top=8):
    kids = [T(title, "h3", name="seccion")]
    if action: kids.append(T(action, "smallM", "oro", name="accion"))
    return Row(f"sección {title}", kids, sizingH="fill", mainAlign="spaceBetween", padding=[top, 0, 0, 0])

def iconbtn(key, color="texto", fill=None, name=None, size=40):
    p = {"fill": v(fill)} if fill else {}
    return Row(name or f"btn {key}", [Ic(key, color=color, size=22)], width=size, height=size, sizingH="fixed", sizingV="fixed",
               mainAlign="center", cornerRadius=PILL, **p)

def crest(size=40, ic="shield-star-duo"):
    return Row("escudo", [Ic(ic, color="sobre-oro-suave", size=round(size * .55))], width=size, height=size, sizingH="fixed", sizingV="fixed",
               mainAlign="center", cornerRadius=round(size * .32), fill=v("oro-suave"))

def header(title, sub=None, actions=("arrows-clockwise", "shield-star")):
    left = Col("titulos", [T("POLLOS HERMANOS", "over", "oro", name="clan")] + [T(title, "h1", name="titulo")] +
               ([T(sub, "small", "texto-suave", name="sub")] if sub else []), gap=2, sizingH="fill")
    return Row("encabezado", [left] + [iconbtn(a, fill="superficie") for a in actions], width=W, sizingH="fixed",
               padding=[8, PAD, 12, PAD], gap=8, crossAlign="min")

def topbar(title, sub=None, actions=()):
    mid = Col("titulo", [T(title, "h3", name="titulo")] + ([T(sub, "small", "texto-suave", name="sub")] if sub else []), sizingH="fill", gap=0)
    return Row("barra superior", [iconbtn("caret-left")] + [mid] + [iconbtn(a) for a in actions], width=W, height=60, sizingH="fixed",
               sizingV="fixed", padding=[0, 12, 0, 8], gap=6)

def seg(options, active):
    kids = [I("Segmento|Estado=" + ("Activo" if o == active else "Inactivo"), name=f"seg {o}", props={"Texto": o}, sizingH="fill") for o in options]
    return Row("segmentado", kids, sizingH="fill", padding=4, gap=4, cornerRadius=PILL, fill=v("superficie"),
               stroke=v("borde"), strokeWeight=1, strokeAlign="inside")

def chips(options, active, name="chips"):
    return Row(name, [I("Chip|Estado=" + ("Seleccionado" if o == active else "Default"), name=f"chip {o}", props={"Texto": o}) for o in options], gap=8)

def btn(text, tipo="Primario", icon=None, fill=False, name=None):
    p = {"Texto": text, "Con ícono": bool(icon)}
    if icon: p["Ícono"] = ICON[icon]
    kw = {"sizingH": "fill"} if fill else {}
    return I(f"Botón|Tipo={tipo}, Estado=Default", name=name or f"botón {text}", props=p, **kw)

def etiqueta(tipo, texto=None):
    return I(f"Etiqueta|Tipo={tipo}", name=f"etiqueta {tipo}", props={"Texto": texto or tipo})

def th(n): return I("Insignia TH|Tamaño=Normal", name="th", props={"Texto": f"TH{n}"})
def stars(n): return I(f"Estrellas|Valor={n}", name="estrellas")
def avatar(txt, size=40): return I(f"Avatar|Tamaño={size}", name="avatar", props={"Texto": txt})
def metric(val, lbl): return I("Métrica|Tipo=Normal", name=f"métrica {lbl}", props={"Valor": val, "Etiqueta": lbl}, sizingH="fill")
def progress(est="Normal", w=None): return I(f"Progreso|Estado={est}", name="progreso", sizingH="fill")
def divider(): return R("divisor", CW, 1, "borde", sizingH="fill")
def sello(t="FASE 2 · Supabase"): return I("Sello fase|Fase=2", name="sello fase 2", props={"Texto": t})

def fila_j(est, nombre, thn, pos, detalle=None, destr=None, nstars=None):
    p = {"Nombre": nombre}
    if detalle: p["Detalle"] = detalle
    if destr: p["Destrucción"] = destr
    spec = I(f"Fila jugador|Estado={est}", name=f"jugador {nombre}", props=p, sizingH="fill")
    spec["after"] = {"posicion": str(pos), "th": thn, "stars": nstars}
    return spec

def fila_l(final, titulo, detalle, icon=None, name=None, valor=None):
    p = {"Título": titulo, "Detalle": detalle}
    if valor is not None: p["Valor"] = valor
    if icon: p["Ícono"] = ICON[icon]
    return I(f"Fila lista|Final={final}", name=name or f"fila {titulo}", props=p, sizingH="fill")

def lista(name, rows, divide=True):
    kids = []
    for i, r in enumerate(rows):
        if i and divide: kids.append(R("divisor", CW, 1, "borde", sizingH="fill"))
        kids.append(r)
    return Col(name, kids, sizingH="fill", cornerRadius=16, clip=True, fill=v("superficie"))

def body(kids, gap=16, pad=(4, PAD, 24, PAD)):
    return Col("contenido", kids, width=W, sizingH="fixed", padding=list(pad), gap=gap)

def nested_text(iid, lname, value, typ="TEXT"):
    tree = fc.tool("get_node", id=iid, depth=10, fields=["name", "type"])
    out = []
    def walk(n):
        for c in n.get("children", []) or []:
            if c.get("name") == lname: out.append(c)
            walk(c)
    walk(tree)
    return out

def place(name, x, y, kids, nav=None, height=H, page=3, fill="fondo", extra=(), status=True):
    sc = build({"type": "frame", "name": name, "x": x, "y": y, "width": W, "height": height,
                "props": {"fill": v(fill), "clip": True}, "children": []})
    pila = build(Col("pila", ([I("Barra de estado|Tipo=Normal", name="barra de estado")] if status else []) + list(kids), width=W, sizingH="fixed"), sc)
    if nav:
        n = build(I(f"Navegación|Activo={nav}", name="navegación"), sc)
        fc.tool("set_properties", ids=[n], props={"x": 0, "y": height - 80}, fields=[])
    for e in extra:
        build(e, sc)
    finish_tnum()
    return sc
