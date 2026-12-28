import fc, json, os

def v(n): return {"$var": n}

DISP, BODY = "Rubik", "Figtree"
TS = {
    "hero": dict(fontFamily=DISP, fontStyle="SemiBold", fontSize=44, lineHeight=48, letterSpacing=-0.8),
    "h1": dict(fontFamily=DISP, fontStyle="SemiBold", fontSize=28, lineHeight=34, letterSpacing=-0.3),
    "h2": dict(fontFamily=DISP, fontStyle="SemiBold", fontSize=22, lineHeight=28),
    "h3": dict(fontFamily=DISP, fontStyle="Medium", fontSize=18, lineHeight=24),
    "num": dict(fontFamily=DISP, fontStyle="Medium", fontSize=15, lineHeight=20),
    "numL": dict(fontFamily=DISP, fontStyle="SemiBold", fontSize=20, lineHeight=24),
    "body": dict(fontFamily=BODY, fontStyle="Regular", fontSize=15, lineHeight=21),
    "bodyM": dict(fontFamily=BODY, fontStyle="SemiBold", fontSize=15, lineHeight=21),
    "small": dict(fontFamily=BODY, fontStyle="Regular", fontSize=13, lineHeight=18),
    "smallM": dict(fontFamily=BODY, fontStyle="SemiBold", fontSize=13, lineHeight=18),
    "cap": dict(fontFamily=BODY, fontStyle="Medium", fontSize=12, lineHeight=16),
    "over": dict(fontFamily=BODY, fontStyle="Bold", fontSize=11, lineHeight=14, letterSpacing=0.8),
}
W, H = 393, 852
ICON = json.load(open(os.path.join(os.path.dirname(__file__), "icons.json")))
K = json.load(open(os.path.join(os.path.dirname(__file__), "comps.json"))) if os.path.exists(os.path.join(os.path.dirname(__file__), "comps.json")) else {}

def F(name, children=(), **p):
    p.setdefault("fills", [])
    return {"type": "frame", "name": name, "props": p, "children": list(children)}

def Row(name, children=(), **p):
    p.setdefault("layout", "horizontal"); p.setdefault("crossAlign", "center")
    p.setdefault("sizingH", "hug"); p.setdefault("sizingV", "hug")
    return F(name, children, **p)

def Col(name, children=(), **p):
    p.setdefault("layout", "vertical")
    p.setdefault("sizingH", "hug"); p.setdefault("sizingV", "hug")
    return F(name, children, **p)

def T(text, style="body", color="texto", name=None, tnum=False, **p):
    props = dict(TS[style]); props["fill"] = v(color); props.update(p)
    d = {"type": "text", "text": text, "name": name or text[:24], "props": props}
    if tnum: d["tnum"] = True
    return d

def R(name, w, h, color, **p):
    p["fill"] = v(color) if color else "none"
    return {"type": "rectangle", "name": name, "width": w, "height": h, "props": p}

def E(name, w, h, color, **p):
    p["fill"] = v(color) if color else "none"
    return {"type": "ellipse", "name": name, "width": w, "height": h, "props": p}

def I(comp, name=None, props=None, color=None, iconcolors=None, **p):
    """comp: component/set id or 'Set' or 'Set|Variant'. props: component properties. color: recolor all to var."""
    return {"inst": comp, "name": name, "cprops": props or {}, "color": color, "props": p}

def Ic(key, color="texto", size=24, name=None):
    p = {} if size == 24 else dict(width=size, height=size)
    return I(ICON[key], name=name or f"ic {key}", color=None if color == "texto" else color, **p)

def comp_id(c):
    if isinstance(c, int): return c
    global K
    if (c.split("|")[0]) not in K: K = json.load(open(os.path.join(os.path.dirname(__file__), "comps.json")))
    if "|" in c:
        s, var = c.split("|", 1); return K[s]["variants"][var]
    return K[c]["set"]

_tnum = []

def _has_inst(s): return "inst" in s or any(_has_inst(c) for c in s.get("children", []))

def _clean(s):
    d = {k: val for k, val in s.items() if k not in ("children", "tnum")}
    if s.get("children"): d["children"] = [_clean(c) for c in s["children"]]
    return d

def _collect(spec, res):
    if spec.get("tnum"): _tnum.append(res["id"])
    for cs, cr in zip(spec.get("children", []), res.get("children", []) or []): _collect(cs, cr)

def recolor(ids, var):
    cols = fc.cmd("selection.colors", ids=ids)["colors"]
    targets = [t for c in cols if c["paint"].get("type") == "solid" for t in c["targets"]]
    if targets: fc.cmd("selection.bindColorVariable", targets=targets, variable=var)

def _instance(s, parent):
    r = fc.cmd("instance.create", component=comp_id(s["inst"]), parent=parent)
    iid = r["id"]
    props = dict(s["props"])
    if s["name"]: props["name"] = s["name"]
    if props: fc.tool("set_properties", ids=[iid], props=props, fields=[])
    if s["cprops"]:
        cp = {k: (comp_id(val) if isinstance(val, str) and k.startswith("Ícono") and val in ICON.values() else val) for k, val in s["cprops"].items()}
        fc.cmd("instance.setProperties", ids=[iid], properties=cp)
    if s["color"]: recolor([iid], s["color"])
    if s.get("after"): _after(iid, s["after"])
    return iid

def _after(iid, a):
    tree = fc.tool("get_node", id=iid, depth=6, fields=["name", "type"])
    found = {}
    def walk(n):
        for c in n.get("children", []) or []:
            if c.get("type") == "INSTANCE" and c.get("name") not in found: found[c["name"]] = c["id"]
            walk(c)
    walk(tree)
    if a.get("posicion") and "posicion" in found:
        fc.cmd("instance.setProperties", ids=[found["posicion"]], properties={"Texto": a["posicion"]})
    if a.get("th") and "th" in found:
        fc.cmd("instance.setProperties", ids=[found["th"]], properties={"Texto": f"TH{a['th']}"})
    if a.get("stars") is not None and "estrellas" in found:
        fc.cmd("instance.setProperties", ids=[found["estrellas"]], properties={"Valor": str(a["stars"])})

def build(spec, parent=None):
    if "inst" in spec: return _instance(spec, parent)
    if not _has_inst(spec):
        args = _clean(spec)
        if parent is not None: args["parent"] = parent
        res = fc.tool("create_node", fields=[], select=False, **args)
        _collect(spec, res); return res["id"]
    args = {k: val for k, val in spec.items() if k not in ("children", "tnum")}
    if parent is not None: args["parent"] = parent
    res = fc.tool("create_node", fields=[], select=False, **args)
    nid = res["id"]
    if spec.get("tnum"): _tnum.append(nid)
    for c in spec["children"]: build(c, nid)
    return nid

def finish_tnum():
    if _tnum:
        fc.cmd("text.setFeatures", ids=list(_tnum), features={"tnum": True}); _tnum.clear()

def save():
    fc.tool("save_file")
