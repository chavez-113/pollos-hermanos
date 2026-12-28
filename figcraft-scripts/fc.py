# ponytail: tiny stdio MCP client to drive the open FigCraft window from scripts
import json, subprocess, os, itertools

R = os.path.expanduser("~/Documents/ArtCraft/Agents/FigCraft")
_p = subprocess.Popen(["figcraft-cli", "mcp", "--automation-read-root", R, "--automation-write-root", R],
                      stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)
_ids = itertools.count(1)


def _rpc(method, params=None, notify=False):
    msg = {"jsonrpc": "2.0", "method": method}
    if params is not None:
        msg["params"] = params
    if not notify:
        msg["id"] = next(_ids)
    _p.stdin.write(json.dumps(msg) + "\n")
    _p.stdin.flush()
    if notify:
        return None
    while True:
        line = _p.stdout.readline()
        if not line:
            raise RuntimeError("figcraft mcp closed")
        r = json.loads(line)
        if r.get("id") == msg["id"]:
            if "error" in r:
                raise RuntimeError(r["error"])
            return r["result"]


_rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "script", "version": "1"}})
_rpc("notifications/initialized", notify=True)


def tool(_tool, **args):
    res = _rpc("tools/call", {"name": _tool, "arguments": args})
    txt = "".join(c.get("text", "") for c in res.get("content", []) if c.get("type") == "text")
    if res.get("isError"):
        raise RuntimeError(f"{_tool}: {txt}")
    try:
        return json.loads(txt)
    except Exception:
        return txt


def cmd(command, **params):
    return tool("run_command", command=command, params=params)


def batch(commands, label="Batch", onError="abort"):
    return tool("batch", commands=commands, label=label, onError=onError)


def create(spec, parent=None):
    """spec: dict with type, name, props, children, text, x, y, width, height"""
    args = dict(spec)
    if parent is not None:
        args["parent"] = parent
    args["fields"] = []
    args["select"] = False
    return tool("create_node", **args)


def shot(path, **args):
    import base64
    res = _rpc("tools/call", {"name": "screenshot", "arguments": args})
    for c in res.get("content", []):
        if c.get("type") == "image":
            open(path, "wb").write(base64.b64decode(c["data"]))
        elif c.get("type") == "text":
            print(c["text"][:300])
    return path
