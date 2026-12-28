import json, fc, copy
from ui import *
fc.cmd("page.select", id=2)
import os
OUT = json.load(open("comps.json")) if os.path.exists("comps.json") else {}

def layers_named(root, lname, typ):
    tree = fc.tool("get_node", id=root, depth=12, fields=["name", "type"])
    out = []
    def walk(n, inside):
        for c in n.get("children", []) or []:
            if c.get("name") == lname and c.get("type") == typ and not inside: out.append(c["id"])
            walk(c, inside or c.get("type") == "INSTANCE")
    walk(tree, False); return out

def make_set(setname, variants, x, y, gap=24, vertical=False, props=()):
    if setname in OUT: print("ya", setname); return OUT[setname]["set"]
    """props: [(PropName, 'text'|'instanceSwap'|'boolean', layerName)]"""
    ids = []; cx, cy = x, y
    for vname, spec in variants:
        spec = copy.deepcopy(spec); spec["name"] = vname; spec["x"] = cx; spec["y"] = cy
        nid = build(spec); ids.append(nid)
        node = fc.tool("get_node", id=nid, depth=0, fields=["width", "height"])
        if vertical: cy += node["height"] + gap
        else: cx += node["width"] + gap
    comps = fc.cmd("component.createMultiple", ids=ids)["ids"]
    if len(comps) > 1:
        r = fc.cmd("component.combineVariants", ids=comps); sid = r.get("id") if isinstance(r, dict) else r
    else: sid = comps[0]
    fc.tool("set_properties", ids=[sid], props={"name": setname}, fields=[])
    OUT[setname] = {"set": sid, "variants": dict(zip([v for v, _ in variants], comps))}
    for pname, ptype, lname in props:
        typ = {"text": "TEXT", "instanceSwap": "INSTANCE", "boolean": None}[ptype]
        layers = []
        for c in comps:
            if typ: layers += layers_named(c, lname, typ)
            else:
                for t in ("FRAME", "INSTANCE", "TEXT"): layers += layers_named(c, lname, t)
        if not layers: print("sin capa", setname, pname); continue
        fc.cmd("component.addProperty", id=sid, name=pname, type=ptype, layer=layers[0])
        for l in layers[1:]:
            fc.cmd("component.bindProperty", layer=l, property=pname,
                   field={"text": "characters", "instanceSwap": "mainComponent", "boolean": "visible"}[ptype])
    json.dump(OUT, open("comps.json", "w"), indent=1)
    print("ok", setname, sid)
    return sid

PILL = 999
# ---------- Botón ----------
def boton(tipo, est):
    fills = {"Primario": "oro", "Tonal": "oro-suave", "Secundario": None, "Texto": None}[tipo]
    txt = {"Primario": "sobre-oro", "Tonal": "sobre-oro-suave", "Secundario": "oro", "Texto": "oro"}[tipo]
    if est == "Presionado":
        fills = {"Primario": "oro-presionado", "Tonal": "superficie-presionada", "Secundario": "superficie-presionada", "Texto": "superficie-presionada"}[tipo]
    if est == "Deshabilitado":
        fills = "borde" if tipo in ("Primario", "Tonal") else None; txt = "texto-suave"
    p = dict(height=48, sizingV="fixed", padding=[0, 20, 0, 16], gap=8, cornerRadius=PILL, mainAlign="center")
    if fills: p["fill"] = v(fills)
    if tipo == "Secundario":
        p.update(stroke=v("borde" if est == "Deshabilitado" else "oro"), strokeWeight=1.5, strokeAlign="inside")
    return Row("b", [Ic("share-network", color=txt, size=20, name="icono"), T("Compartir", "bodyM", txt, name="label")], **p)
vs = [(f"Tipo={t}, Estado={e}", boton(t, e)) for t in ("Primario", "Tonal", "Secundario", "Texto") for e in ("Default", "Presionado", "Deshabilitado")]
make_set("Botón", vs, 40, 240, props=[("Texto", "text", "label"), ("Ícono", "instanceSwap", "icono"), ("Con ícono", "boolean", "icono")])

# ---------- Chip ----------
chip_d = Row("c", [T("Todos", "smallM", name="label")], height=34, sizingV="fixed", padding=[0, 14, 0, 14], gap=6,
             cornerRadius=PILL, fill=v("superficie"), stroke=v("borde"), strokeWeight=1, strokeAlign="inside")
chip_s = Row("c", [Ic("check", size=16, color="sobre-oro-suave", name="check"), T("Todos", "smallM", "sobre-oro-suave", name="label")],
             height=34, sizingV="fixed", padding=[0, 14, 0, 10], gap=6, cornerRadius=PILL, fill=v("oro-suave"))
make_set("Chip", [("Estado=Default", chip_d), ("Estado=Seleccionado", chip_s)], 40, 330, props=[("Texto", "text", "label")])

# ---------- Segmento (para SegmentedButton) ----------
seg_on = Row("s", [T("Actual", "smallM", "sobre-oro-suave", name="label")], height=36, sizingV="fixed", width=120, sizingH="fixed",
             mainAlign="center", padding=[0, 12, 0, 12], cornerRadius=PILL, fill=v("oro-suave"))
seg_off = Row("s", [T("Historial", "smallM", "texto-suave", name="label")], height=36, sizingV="fixed", width=120, sizingH="fixed",
              mainAlign="center", padding=[0, 12, 0, 12], cornerRadius=PILL)
make_set("Segmento", [("Estado=Activo", seg_on), ("Estado=Inactivo", seg_off)], 300, 330, props=[("Texto", "text", "label")])

# ---------- Insignia TH ----------
th = Row("th", [T("TH15", "cap", "sobre-oro-suave", name="label", tnum=True)], height=20, sizingV="fixed", padding=[0, 7, 0, 7],
         cornerRadius=6, fill=v("oro-suave"))
make_set("Insignia TH", [("Tamaño=Normal", th)], 560, 330, props=[("Texto", "text", "label")])

# ---------- Estrellas ----------
def estrellas(n, size=16):
    return Row("e", [Ic("star-fill" if i < n else "star", color="oro" if i < n else "borde", size=size, name=f"estrella {i+1}") for i in range(3)], gap=1)
make_set("Estrellas", [(f"Valor={n}", estrellas(n)) for n in range(4)], 640, 330)

# ---------- Etiqueta estado ----------
ET = [("Victoria", "victoria", "trophy"), ("Derrota", "derrota", "skull"), ("Empate", "info", "handshake"), ("En curso", "aviso", "sword"),
      ("Preparación", "info", "hourglass-medium"), ("Perdido", "derrota", "x-circle"), ("Completo", "victoria", "check-circle"), ("Fase 2", "fase2", "rocket-launch")]
def etiqueta(txt, col, ic):
    return Row("et", [Ic(ic, color=col, size=14, name="icono"), T(txt, "cap", col, name="label")], height=24, sizingV="fixed",
               padding=[0, 9, 0, 7], gap=4, cornerRadius=PILL, fill=v(col + "-suave"))
make_set("Etiqueta", [(f"Tipo={t}", etiqueta(t, c, i)) for t, c, i in ET], 40, 400, props=[("Texto", "text", "label")])

# ---------- Avatar ----------
def avatar(size, txt):
    return Row("a", [T(txt, "smallM" if size < 40 else "bodyM", "sobre-oro-suave", name="label", textAlign="center")], width=size, height=size,
               sizingH="fixed", sizingV="fixed", mainAlign="center", cornerRadius=PILL, fill=v("oro-suave"))
make_set("Avatar", [("Tamaño=32", avatar(32, "7")), ("Tamaño=40", avatar(40, "DP")), ("Tamaño=64", avatar(64, "DP"))], 40, 460, props=[("Texto", "text", "label")])

# ---------- Fila jugador (alineación de guerra) ----------
def dots(usados, total, perdido=False):
    return Row("ataques", [E(f"ataque {i+1}", 8, 8, ("oro" if i < usados else ("derrota" if perdido else "borde"))) for i in range(total)], gap=4)
def fila_j(est):
    usados = {"Completo": 2, "Pendiente": 1, "Sin atacar": 0, "Perdido": 0}[est]
    right = Col("derecha", [I("Estrellas|Valor=3" if usados == 2 else ("Estrellas|Valor=2" if usados else "Estrellas|Valor=0"), name="estrellas"),
                            T("98 %" if usados else "—", "cap", "texto-suave", name="destruccion", tnum=True)], gap=4, crossAlign="max")
    return Row("f", [
        I("Avatar|Tamaño=32", name="posicion", props={"Texto": "7"}),
        Col("texto", [Row("linea", [T("Dark Shadow", "bodyM", name="nombre"), I("Insignia TH|Tamaño=Normal", name="th", props={"Texto": "TH14"})], gap=6),
                      Row("detalle", [dots(usados, 2, est == "Perdido"), T({"Completo": "2/2 ataques", "Pendiente": "1/2 · le queda 1", "Sin atacar": "0/2 · sin atacar", "Perdido": "0/2 · perdió sus ataques"}[est], "small", "derrota" if est == "Perdido" else "texto-suave", name="detalle")], gap=8)],
            gap=3, sizingH="fill"),
        right,
    ], width=353, sizingH="fixed", gap=12, padding=[10, 16, 10, 16], fill=v("superficie"))
make_set("Fila jugador", [(f"Estado={e}", fila_j(e)) for e in ("Completo", "Pendiente", "Sin atacar", "Perdido")], 900, 240, vertical=True, gap=12,
         props=[("Nombre", "text", "nombre"), ("Detalle", "text", "detalle"), ("Destrucción", "text", "destruccion")])

# ---------- Fila lista (ListTile) ----------
def fila_l(tipo):
    lead = Row("lead", [Ic("trophy", color="oro", size=22, name="icono")], width=40, height=40, sizingH="fixed", sizingV="fixed",
               mainAlign="center", cornerRadius=12, fill=v("oro-suave"))
    trail = {"Flecha": Ic("caret-right", color="texto-suave", size=20, name="final"),
             "Valor": T("1.240", "num", name="valor", tnum=True, textAlign="right"),
             "Interruptor": None}[tipo]
    kids = [lead, Col("texto", [T("Título de la fila", "bodyM", name="titulo"), T("Detalle secundario", "small", "texto-suave", name="detalle")], gap=2, sizingH="fill")]
    if trail: kids.append(trail)
    if tipo == "Interruptor":
        kids.append(Row("interruptor", [E("perilla", 22, 22, "sobre-oro")], width=48, height=28, sizingH="fixed", sizingV="fixed",
                        mainAlign="max", padding=[0, 3, 0, 3], cornerRadius=PILL, fill=v("oro")))
    return Row("l", kids, width=353, sizingH="fixed", gap=12, padding=[12, 16, 12, 16], fill=v("superficie"))
make_set("Fila lista", [(f"Final={t}", fila_l(t)) for t in ("Flecha", "Valor", "Interruptor")], 1300, 240, vertical=True, gap=12,
         props=[("Título", "text", "titulo"), ("Detalle", "text", "detalle"), ("Ícono", "instanceSwap", "icono")])

# ---------- Interruptor ----------
sw_on = Row("s", [E("perilla", 22, 22, "sobre-oro")], width=48, height=28, sizingH="fixed", sizingV="fixed", mainAlign="max", padding=[0, 3, 0, 3], cornerRadius=PILL, fill=v("oro"))
sw_off = Row("s", [E("perilla", 16, 16, "texto-suave")], width=48, height=28, sizingH="fixed", sizingV="fixed", mainAlign="min", padding=[0, 6, 0, 6], cornerRadius=PILL, fill=v("borde"))
make_set("Interruptor", [("Estado=Encendido", sw_on), ("Estado=Apagado", sw_off)], 560, 400)

# ---------- Métrica ----------
met = Col("m", [T("1.240", "numL", name="valor", tnum=True), T("estrellas", "cap", "texto-suave", name="etiqueta")], gap=2, padding=[12, 14, 12, 14],
          width=110, sizingH="fixed", cornerRadius=14, fill=v("superficie"))
make_set("Métrica", [("Tipo=Normal", met)], 700, 400, props=[("Valor", "text", "valor"), ("Etiqueta", "text", "etiqueta")])

# ---------- Barra de progreso ----------
def barra(col, pct):
    return F("p", [R("avance", round(320 * pct), 8, col, cornerRadius=4)], width=320, height=8, sizingH="fixed", fill=v("borde"), cornerRadius=4, clip=True)
make_set("Progreso", [("Estado=Normal", barra("oro", .62)), ("Estado=Aviso", barra("aviso", .35)), ("Estado=Completo", barra("victoria", 1)), ("Estado=Malo", barra("derrota", .2))], 40, 560, vertical=True, gap=12)

# ---------- Búsqueda ----------
bus = Row("b", [Ic("magnifying-glass", color="texto-suave", size=20), T("Buscar jugador o tag", "body", "texto-suave", name="label", sizingH="fill")],
          width=353, height=48, sizingH="fixed", sizingV="fixed", gap=10, padding=[0, 16, 0, 16], cornerRadius=PILL, fill=v("superficie-alta"),
          stroke=v("borde"), strokeWeight=1, strokeAlign="inside")
make_set("Búsqueda", [("Estado=Vacía", bus)], 400, 560, props=[("Texto", "text", "label")])

# ---------- Barra de estado ----------
sb = Row("sb", [T("9:41", "smallM", name="hora", tnum=True), Row("sistema", [Ic("cell-signal-full", size=16), Ic("wifi-high", size=16), Ic("battery-full", size=18)], gap=6)],
         width=W, height=44, sizingH="fixed", sizingV="fixed", padding=[0, 24, 0, 28], mainAlign="spaceBetween")
make_set("Barra de estado", [("Tipo=Normal", sb)], 40, 700)

# ---------- Barra de navegación ----------
NAV = [("Guerra", "sword"), ("Liga", "trophy"), ("Capital", "castle-turret"), ("Clan", "chart-line-up"), ("Miembros", "users-three")]
def nav(active):
    items = []
    for lbl, ic in NAV:
        on = lbl == active
        items.append(Col(f"item {lbl}", [
            Row("indicador", [Ic(ic + "-duo" if on and ic + "-duo" in ICON else ic, color="sobre-oro-suave" if on else "texto-suave")], width=56, height=32, sizingH="fixed", sizingV="fixed",
                mainAlign="center", cornerRadius=PILL, **({"fill": v("oro-suave")} if on else {})),
            T(lbl, "smallM" if on else "cap", "texto" if on else "texto-suave", name="label", fontSize=12),
        ], gap=4, crossAlign="center", sizingH="fill"))
    return Row("nav", items, width=W, height=80, sizingH="fixed", sizingV="fixed", padding=[10, 4, 16, 4], crossAlign="min",
               fill=v("superficie"), stroke=v("borde"), strokeWeight=1, strokeAlign="inside", strokeSides=[1, 0, 0, 0])
make_set("Navegación", [(f"Activo={a}", nav(a)) for a, _ in NAV], 500, 700, vertical=True, gap=16)

# ---------- Etiqueta Fase 2 (sello de pantalla) ----------
sello = Row("f2", [Ic("rocket-launch", color="sobre-oro", size=14), T("FASE 2 · Supabase", "over", "sobre-oro", name="label")], height=26, sizingV="fixed",
            padding=[0, 10, 0, 8], gap=6, cornerRadius=PILL, fill=v("fase2"))
make_set("Sello fase", [("Fase=2", sello)], 40, 780, props=[("Texto", "text", "label")])

finish_tnum()
fc.tool("save_file")
