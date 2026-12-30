"""Stahovanie modelov na server: co bezi, kolko je hotove a kedy skonci (len citanie).
Zoznam je v stahovania.json: nazov, priecinok, subor, velkost (B), log. Stav sa cita z posledneho riadku CAKA / START / KONTROLA / HOTOVO / CHYBA v logu."""
import glob, json, os, re, threading, time
HERE = os.path.dirname(os.path.abspath(__file__)); ZOZNAM = os.environ.get("STAHOVANIA", HERE + "/stahovania.json")
ZNACKA = re.compile(r"(CAKA|START|KONTROLA|HOTOVO|CHYBA)\b[^\r\n]*?(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)?\s*$")
vzorky, zamok = {}, threading.Lock()

def z_logu(cesta):
    """(stav, cas posledneho stavu, cas zaciatku stahovania)"""
    stav = kedy = zac = None
    with open(cesta, "rb") as f:
        hlava = f.read(20000); f.seek(0, 2); f.seek(max(len(hlava), f.tell() - 20000)); t = (hlava + f.read()).decode("utf-8", "replace")
    for r in re.split(r"[\r\n]", t):
        m = ZNACKA.match(r)
        if not m: continue
        stav = m[1]; kedy = time.mktime(time.strptime(m[2], "%Y-%m-%d %H:%M:%S")) if m[2] else os.path.getmtime(cesta)
        if stav == "START": zac = kedy
    return stav, kedy, zac

def jedno(p, teraz):
    stav, kedy, zac = z_logu(os.path.expanduser(p["log"])); ciel = os.path.join(p["priecinok"], p["subor"])
    v = {"nazov": p["nazov"], "spolu": p["velkost"], "bytes": 0, "rychlost": None, "zostava": None, "od": None, "stav": {"CAKA": "caka", "START": "stahuje", "KONTROLA": "kontrola", "HOTOVO": "hotovo", "CHYBA": "chyba"}.get(stav, "caka")}
    if stav == "HOTOVO": v["od"] = round(teraz - kedy)
    if stav in ("KONTROLA", "HOTOVO"): v["bytes"] = p["velkost"]; return v
    casti = [ciel] if os.path.exists(ciel) else glob.glob(glob.escape(p["priecinok"]) + "/.cache/huggingface/download/**/*.incomplete", recursive=True)
    st = [os.stat(c) for c in casti]
    if st:
        s = max(st, key=lambda x: x.st_mtime); v["bytes"] = min(s.st_size, s.st_blocks * 512, p["velkost"])
        if os.path.exists(ciel) and v["bytes"] >= p["velkost"] * .999: v["bytes"] = p["velkost"]; v["stav"] = "kontrola" if stav == "START" else v["stav"]; return v
        if stav == "START" and teraz - max(s.st_mtime, zac or 0) > 600: v["stav"] = "stoji"; return v   # 10 minut nepribudlo nic
    if v["stav"] != "stahuje": return v
    with zamok:   # data sa zapisuju po vacsich kusoch, preto priemer za poslednych asi 5 minut
        h = vzorky.setdefault(ciel, [])
        if not h or teraz - h[-1][0] >= 5: h.append((teraz, v["bytes"]))
        while len(h) > 2 and teraz - h[1][0] > 300: h.pop(0)
        dt, db = teraz - h[0][0], v["bytes"] - h[0][1]
    if (dt < 90 or dt > 900 or db < 0) and zac: dt, db = teraz - zac, v["bytes"]
    if dt > 5 and db > 0: v["rychlost"] = round(db / dt); v["zostava"] = round((p["velkost"] - v["bytes"]) * dt / db)
    return v

def verejne():
    """Rozrobene, cakajuce a chybne stahovania, hotove este den po dokonceni."""
    try: z = json.load(open(ZOZNAM, encoding="utf-8"))
    except Exception: return []
    o, teraz = [], time.time()
    for p in z:
        try: v = jedno(p, teraz)
        except Exception: continue
        if v["stav"] != "hotovo" or v["od"] < 86400: o.append(v)
    return sorted(o, key=lambda v: ["stahuje", "kontrola", "stoji", "chyba", "caka", "hotovo"].index(v["stav"]))
