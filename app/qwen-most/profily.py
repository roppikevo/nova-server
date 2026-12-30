"""Profil pouzivatela pre most a ukazovatel: kto pise v Open WebUI -> ake projekty, zapisky, terminal, siet a historia.
Spravca (rola admin) a volanie bez hlaviciek = povodne nastavenie. Kazdy iny ucet ma vlastny priecinok. Priradenia: ~/qwen-most/pouzivatelia.json"""
import json, os, re, threading
H = os.path.expanduser("~"); D = os.environ.get("MOST_DIR") or H + "/qwen-most"; POUZ = D + "/pouzivatelia.json"
_z = threading.Lock()
def _citaj():
    try: return json.load(open(POUZ))
    except Exception: return {}
def _zapis(d):
    t = POUZ + ".n"; json.dump(d, open(t, "w"), ensure_ascii=False, indent=1); os.replace(t, POUZ)
def spravca():
    return {"meno": "spravca", "conf": D + "/projekty.conf", "nove": H + "/qwen-projekty", "zap": D + "/zapisky", "term": D + "/terminal.log", "siet": D + "/SIET", "hist": "", "zakaz_bez": []}
def _prof(meno):
    return {"meno": meno, "conf": D + "/projekty-%s.conf" % meno, "nove": H + "/qwen-pouzivatelia/" + meno, "zap": D + "/zapisky/u-" + meno,
            "term": D + "/terminal-%s.log" % meno, "siet": D + "/SIET-" + meno, "hist": meno + "__", "zakaz_bez": []}
def profil(uid="", rola="", meno="", email=""):
    if not uid or rola == "admin": return spravca()
    with _z:
        d = _citaj(); p = d.get(uid)
        if not isinstance(p, str):
            p = "u-" + (re.sub(r"[^a-z0-9]", "", uid.lower())[:12] or "x")
            d[uid] = p; d.setdefault("_mena", {})[uid] = (meno or email or "")[:80]; _zapis(d)
    return _prof(p)
