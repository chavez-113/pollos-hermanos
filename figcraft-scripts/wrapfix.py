import fc, sys
from ui import W
pages = [int(p) for p in sys.argv[1:]] or [3, 5]
fixed = 0
for page in pages:
    fc.cmd("page.select", id=page)
    doc = fc.tool("inspect_document", depth=1, fields=["name", "type"])
    frames = [c["id"] for c in next(p for p in doc["pages"] if p["id"] == page).get("children", []) if c["type"] == "FRAME"]
    for fid in frames:
        tree = fc.tool("get_node", id=fid, depth=30, fields=["name", "type", "x", "width", "sizing", "layout"])
        todo_text, todo_par = [], []
        def walk(n, ax, chain):
            for c in n.get("children", []) or []:
                cx = ax + c.get("x", 0)
                if c["type"] == "INSTANCE": continue
                if c["type"] == "TEXT":
                    if cx + c.get("width", 0) > W - 16 + 0.5:
                        todo_text.append(c["id"])
                        for anc in reversed(chain):
                            if (anc.get("sizing") or {}).get("horizontal") == "hug" and (anc.get("layout") or {}).get("mode") in ("horizontal", "vertical"):
                                todo_par.append(anc["id"])
                            else: break
                else:
                    walk(c, cx, chain + [c])
        walk(tree, 0, [])
        if todo_par: fc.tool("set_properties", ids=list(set(todo_par)), props={"sizingH": "fill"}, fields=[])
        if todo_text:
            fc.tool("set_properties", ids=todo_text, props={"sizingH": "fill", "textAutoResize": "height"}, fields=[])
            fixed += len(todo_text)
            print(tree["name"], len(todo_text))
fc.tool("save_file"); print("total", fixed)
