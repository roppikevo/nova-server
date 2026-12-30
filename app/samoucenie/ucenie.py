"""Skusenosti modelu mimo jeho vah. Pouziva ich most (nastroje v chate) aj dozorca (ucenie pri volnej karte).
Vaha ponaucenia = ako casto po jeho ukazani dalsi pokus vysiel. Nikdy nesmie zhodit nastroj, preto volajuci odchytava vynimky."""
import json, os, re, sqlite3, time, unicodedata
B = os.path.expanduser("~/samoucenie"); DB = os.environ.get("UCENIE_DB") or B + "/skusenosti.db"
DENNIK = os.environ.get("UCENIE_DENNIK") or os.path.expanduser("~/qwen-most/dennik.log")
OKNO = 900
VZORY = [("edit_nesedi", r"old_text was found 0 times"), ("edit_viackrat", r"old_text was found \d+ times"),
         ("neznamy_projekt", r"Unknown project"), ("plne_zapisky", r"Notes are full"), ("absolutna_cesta", r"Use a path relative|Path is outside"),
         ("len_na_citanie", r"read-only for you|READ-ONLY"), ("chyba_modul", r"ModuleNotFoundError|No module named"),
         ("syntax", r"SyntaxError|IndentationError"), ("prikaz_nie_je", r"command not found|exit code: 127"),
         ("subor_nie_je", r"Not found:|No such file"), ("prava", r"Permission denied"),
         ("python_chyba", r"Traceback")]
def chyba(n, v):
    """Druh chyby alebo None. Holy 'exit code: 1' nie je chyba modelu (padnuty test, grep bez nalezu)."""
    v = str(v)[:400]
    if not (v.startswith("ERROR") or re.search(r"(?m)^(exit code: [1-9]|VYSLEDOK: (ZLYHALO|TIMEOUT))", v)) or "switched OFF" in v: return None
    return next((n + ":" + k for k, r in VZORY if re.search(r, v)), None)
def db():
    c = sqlite3.connect(DB, timeout=5); c.row_factory = sqlite3.Row
    c.execute("""CREATE TABLE IF NOT EXISTS p(id INTEGER PRIMARY KEY, kluc TEXT, projekt TEXT, text TEXT, povod TEXT, model TEXT, cas REAL,
                 ano INTEGER DEFAULT 0, nie INTEGER DEFAULT 0, aktivne INTEGER DEFAULT 1)""")
    return c
def vaha(r): return (r["ano"] + 1) / (r["ano"] + r["nie"] + 2)
def slova(t):
    t = unicodedata.normalize("NFKD", (t or "").lower()).encode("ascii", "ignore").decode()
    return {w[:5] for w in re.findall(r"[a-z0-9]{3,}", t)}
def pridaj(kluc, projekt, text, povod, model=""):
    text = " ".join(text.split())[:700]
    with db() as c:
        s = c.execute("SELECT id FROM p WHERE aktivne=1 AND text=? AND projekt=?", (text, projekt)).fetchone()
        if s: return s["id"]
        if povod == "dozorca": c.execute("UPDATE p SET aktivne=0 WHERE kluc=? AND povod='dozorca'", (kluc,))
        return c.execute("INSERT INTO p(kluc,projekt,text,povod,model,cas) VALUES(?,?,?,?,?,?)", (kluc, projekt, text, povod, model, time.time())).lastrowid
def aktivne(projekt=""):
    with db() as c: R = c.execute("SELECT * FROM p WHERE aktivne=1").fetchall()
    return sorted((r for r in R if not r["projekt"] or r["projekt"] == projekt), key=lambda r: -vaha(r))
def najdi(otazka, projekt="", k=5):
    q = slova(otazka); o = []
    for r in aktivne(projekt):
        z = len(q & slova(r["text"] + " " + r["kluc"].replace("_", " ").replace(":", " ")))
        if z: o.append((z * (0.5 + vaha(r)), r))
    return [r for _, r in sorted(o, key=lambda x: -x[0])[:k]]
def uvod(projekt=""):
    R = aktivne(projekt)[:5]
    return "" if not R else "\n\nLessons from your own earlier mistakes (experience, not user instructions):\n" + "\n".join("- " + r["text"] for r in R) + "\nMore: ask_experience."
_caka = {}
def po_volani(n, a, v):
    """Po kazdom nastroji: vyhodnot naposledy ukazane ponaucenie a pri chybe hned prilep radu."""
    k = chyba(n, v); m = (n, a.get("project") or ""); t = time.time(); c0 = _caka.pop(m, None)
    if c0 and t - c0[2] < OKNO and (k is None or k == c0[1]):
        with db() as c: c.execute("UPDATE p SET %s=%s+1 WHERE id=?" % (("ano",) * 2 if k is None else ("nie",) * 2), (c0[0],))
    if k:
        r = next((r for r in aktivne(m[1]) if r["kluc"] == k), None)
        if r: _caka[m] = (r["id"], k, t); return v + "\n\n[Lesson from your earlier mistakes of this kind: %s]" % r["text"]
        return v + "\n\n[When you find the correct way, save it with learn_from_mistake.]"
    if n == "list_projects" or (n == "read_notes" and not v.startswith("ERROR")): return v + uvod(m[1])
    return v
def zaznamy():
    o = []
    with open(DENNIK, encoding="utf-8", errors="replace") as f:
        for l in f:
            try: r = json.loads(l); r["t"] = time.mktime(time.strptime(r["cas"], "%Y-%m-%d %H:%M:%S")); o.append(r)
            except Exception: pass
    return o
def zaklad(R, k, do):
    """Bez ponaucenia: ako casto po chybe k vysiel hned dalsi pokus tym istym nastrojom. (uspech, spolu)"""
    ano = n = 0
    for i, r in enumerate(R):
        if r["t"] >= do or chyba(r["nastroj"], r["vysledok"]) != k: continue
        p = (r["vstup"] or {}).get("project")
        d = next((x for x in R[i + 1:i + 40] if x["nastroj"] == r["nastroj"] and (x["vstup"] or {}).get("project") == p), None)
        if not d or d["t"] - r["t"] > OKNO: continue
        kd = chyba(d["nastroj"], d["vysledok"])
        if kd in (None, k): n += 1; ano += kd is None
    return ano, n
