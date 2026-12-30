import http.client, json, os, time, urllib.request
CFG = json.load(open(os.path.expanduser("~/samoucenie/config.json"))); HOST, PORT = "127.0.0.1", 18093
MOTORY = {18092, 8081, 18096}
class Prerusene(Exception): pass
def kluc(): return open(os.path.expanduser(CFG["kluc_subor"])).readline().strip()
def aktivne():
    try:
        with urllib.request.urlopen("http://%s:%d/stav" % (HOST, PORT), timeout=10) as f: p = json.load(f)["prepinac"]
        return p.get("pripojeny"), p.get("pripaja")
    except Exception: return None, None
def spojenia():
    """Pocet otvorenych spojeni na motory modelov: rozhovor pouzivatela ho zvysi aj pocas nasho vlastneho vypoctu."""
    n = 0
    for s in ("/proc/net/tcp", "/proc/net/tcp6"):
        for l in open(s).readlines()[1:]:
            x = l.split()
            if x[3] == "01" and int(x[1].rsplit(":", 1)[1], 16) in MOTORY: n += 1
    return n
def spytaj(model, otazka, stop, max_tokens=900):
    """Prudova odpoved; ked stop() povie, ze karta je potrebna inde, spojenie sa hned zavrie."""
    c = http.client.HTTPConnection(HOST, PORT, timeout=240); o = ""; zle = 0; kon = None
    try:
        zak = spojenia()
        c.request("POST", "/v1/chat/completions", json.dumps({"model": model, "messages": [{"role": "user", "content": otazka}], "max_tokens": max_tokens, "temperature": 0.2, "stream": True}),
                  {"Content-Type": "application/json", "Authorization": "Bearer " + kluc()})
        r = c.getresponse(); t = 0
        if r.status != 200: raise RuntimeError("HTTP %d" % r.status)
        for l in r:
            if time.time() - t > 0.4:
                t = time.time(); zle = zle + 1 if stop(zak + 1) else 0
                if zle >= 2: raise Prerusene()
            if not l.startswith(b"data:") or b"[DONE]" in l: continue
            ch = (json.loads(l[5:]).get("choices") or [{}])[0]; o += (ch.get("delta") or {}).get("content") or ""; kon = ch.get("finish_reason") or kon
        if kon != "stop": raise RuntimeError("nedokoncena odpoved (%s)" % kon)
        return o.strip()
    finally: c.close()
