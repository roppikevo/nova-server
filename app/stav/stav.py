#!/usr/bin/env python3
"""Stav modelov a udaje pre API (Basalt + llama-server) pre stranku Open WebUI. Zaroven prepinac modelov (prepinac.py): /v1/* a /prepni.
Kluc API vrati iba prihlasenemu spravcovi Open WebUI (overi jeho prihlasenie v Open WebUI)."""
import hmac, json, os, re, signal, subprocess, sys, time, urllib.request
from http.cookies import SimpleCookie
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit
HERE = os.path.dirname(os.path.abspath(__file__))
import nove, ovladanie, prepinac, stahovania
from prepinac import key
BASALT, LLAMA, WEBUI = (os.environ.get(k, d) for k, d in (("BASALT", "http://127.0.0.1:18092"), ("LLAMA", "http://127.0.0.1:8081"), ("WEBUI", "http://127.0.0.1:8080")))
PORT = int(os.environ.get("PORT", 18093))
def adresy():
    """Adresy a mena, pod ktorymi sa server otvara v prehliadaci: NOVA_HOSTS (ciarkou) + to, co zisti sam."""
    o = [x.strip() for x in os.environ.get("NOVA_HOSTS", "").split(",") if x.strip()]
    try: o += subprocess.run(["hostname", "-I"], capture_output=True, text=True, timeout=4).stdout.split()
    except Exception: pass
    return list(dict.fromkeys(x for x in o if ":" not in x))
ADRESY = adresy()
HOSTS = set(ADRESY) | {os.uname().nodename, "localhost", "127.0.0.1", "host.docker.internal"}

VIDEO_MENO = r"[0-9]{8}-[0-9]{6}-[0-9a-f]{16}\.mp4"
def get(url, token=None, t=4):
    r = urllib.request.Request(url, headers={"Authorization": "Bearer " + token} if token else {})
    with urllib.request.urlopen(r, timeout=t) as f: return json.load(f)

def urls(port):
    return [{"kde": "Network", "url": f"http://{h}:{port}/v1"} for h in ADRESY] or [{"kde": "This computer", "url": f"http://127.0.0.1:{port}/v1"}]

def stav():
    b = {"id": "basalt", "motor": "Basalt", "model": "qwen4", "nazov": "Qwen4-35B-A3B", "stav": "vypnuty", "kontext": None, "urls": urls(18092), "kluc_treba": True}
    try:
        m = get(BASALT + "/v1/models", key())["data"][0]
        b["stav"] = {"loaded": "bezi", "loading": "nacitava"}.get(m.get("status", {}).get("value"), "pripraveny")
        b["kontext"] = m.get("meta", {}).get("n_ctx")
    except Exception: pass
    l = {"id": "llama", "motor": "llama-server", "model": None, "nazov": None, "stav": "vypnuty", "modely": [], "urls": urls(8081), "kluc_treba": False}
    try:
        ms = get(LLAMA + "/v1/models")["data"]
        l["modely"] = [m["id"] for m in ms]; l["stav"] = "pripraveny"
        for m in ms:
            v = m.get("status", {}).get("value")
            if v in ("loaded", "loading"): l.update(model=m["id"], nazov=m["id"], stav="bezi" if v == "loaded" else "nacitava")
    except Exception: pass
    g = None
    try:
        u, c = subprocess.run(["nvidia-smi", "--query-gpu=memory.used,memory.total", "--format=csv,noheader,nounits"], capture_output=True, text=True, timeout=4).stdout.strip().split(",")
        g = {"pouzite": int(u), "spolu": int(c)}
    except Exception: pass
    P = PREP; nm, ns = nove.stav(); nn = nove.neidu()
    akt = prepinac.Q if b["stav"] == "bezi" else l["model"] if l["stav"] == "bezi" else nm if ns == "loaded" else None
    ciel = P.ciel if P.meni and not P.ziada else P.ziada or P.ciel or (prepinac.Q if b["stav"] == "nacitava" else l["model"] if l["stav"] == "nacitava" else nm if ns == "loading" else None)
    return {**ovladanie.verejne(), "stahovania": stahovania.verejne(), "motory": [b, l], "karta": g, "prepinac": {"pripojeny": None if ciel else akt, "pripaja": ciel, "sekund": round(time.time() - P.zaciatok) if P.meni and P.ciel == ciel else 0, "odhad": prepinac.CASY.get(ciel, 60), "casy": prepinac.CASY, "chyba": P.chyba, "modely": [prepinac.Q] + sorted(l["modely"]) + sorted(set(nove.vsetky()) - set(l["modely"]) - {prepinac.Q}), "neidu": nn, "urls": urls(PORT)}}

class H(BaseHTTPRequestHandler):
    server_version = "stav"
    def log_message(self, *a): pass
    def log_request(self, code="-", size="-"):
        p = urlsplit(self.path).path
        if p != "/stav": print(time.strftime("%F %T"), self.client_address[0], self.command, p, int(code), file=sys.stderr, flush=True)
    def token(self): return (self.headers.get("Authorization", "").removeprefix("Bearer ") or self.headers.get("x-api-key", "")).strip()
    def s_klucom(self): k = key(); return bool(k) and hmac.compare_digest(self.token().encode(), k.encode())
    def zo_stranky(self): p = urlsplit(self.headers.get("Origin", "")); return p.hostname in HOSTS and p.port == urlsplit(WEBUI).port
    def pouzivatel(self):
        """Prihlaseny pouzivatel Open WebUI (id, role, meno, e-mail) alebo None."""
        t = self.token()
        if not t and self.zo_stranky():   # Open WebUI 0.12+ drzi prihlasenie v cookie; prijme sa len zo stranky Open WebUI
            try: t = SimpleCookie(self.headers.get("Cookie", ""))["token"].value
            except Exception: t = ""
        if not t: return None
        try: u = get(WEBUI + "/api/v1/auths/", t); return u if isinstance(u, dict) and u.get("id") else None
        except Exception: return None
    def spravca(self): u = self.pouzivatel(); return bool(u) and u.get("role") == "admin"
    def host_ok(self): return urlsplit("//" + self.headers.get("Host", "")).hostname in HOSTS
    def out(self, code, body, ct="application/json; charset=utf-8"):
        body = body if isinstance(body, bytes) else json.dumps(body, ensure_ascii=False).encode()
        self.send_response(code); self.send_header("Content-Type", ct); self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store"); self.send_header("Vary", "Origin")
        if self.zo_stranky():
            self.send_header("Access-Control-Allow-Origin", self.headers["Origin"]); self.send_header("Access-Control-Allow-Credentials", "true"); self.send_header("Access-Control-Allow-Headers", "Authorization, Content-Type, X-Nazov")
        self.end_headers(); self.wfile.write(body)
    def zmaz_video(self, m, naozaj):
        """Stranka s potvrdenim (GET nic nemaze), samotne zmazanie az tlacidlom (POST)."""
        c = os.path.expanduser("~/video-wan/videa/") + m; ok = bool(re.fullmatch(VIDEO_MENO, m)); je = ok and os.path.isfile(c)
        if naozaj and je:
            try: os.unlink(c)
            except FileNotFoundError: pass
            except OSError: return self.out(500, "Could not delete the video.".encode(), "text/plain; charset=utf-8")
        if je and not naozaj: t = f'<h1>Delete this video?</h1><video controls playsinline src="/video/{m}"></video><p>It will be permanently deleted from the server. This cannot be undone.</p><form method="post"><button>Delete video</button></form>'
        else: t = "<h1>Video deleted</h1><p>Only an empty player stays in the chat. You can close this tab.</p>"
        h = f'<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="referrer" content="no-referrer"><title>Delete video</title><style>:root{{color-scheme:light dark}}body{{font:16px/1.5 system-ui,sans-serif;max-width:560px;margin:0 auto;padding:24px 16px}}h1{{font-size:22px}}video{{width:100%;max-height:60vh;border-radius:10px;background:#000}}button{{font:inherit;font-weight:600;padding:12px 20px;border:0;border-radius:8px;background:#b91c1c;color:#fff;cursor:pointer}}</style><body>{t}'
        self.out(200 if ok else 404, h.encode(), "text/html; charset=utf-8")
    def video(self, m):
        """Hotove video (nahodny nazov); prehliadac si pyta po castiach (Range)."""
        c = os.path.expanduser("~/video-wan/videa/") + m
        if not re.fullmatch(VIDEO_MENO, m) or not os.path.isfile(c): return self.out(404, {"chyba": "video not found"})
        n = os.path.getsize(c); od, po, kod = 0, n - 1, 200; r = re.fullmatch(r"bytes=(\d*)-(\d*)", self.headers.get("Range", ""))
        if r and (r[1] or r[2]):
            if r[1]: od, po = int(r[1]), min(int(r[2] or n - 1), n - 1)
            else: od = max(0, n - int(r[2]))
            if od > po: self.send_response(416); self.send_header("Content-Range", f"bytes */{n}"); self.send_header("Content-Length", "0"); return self.end_headers()
            kod = 206
        self.send_response(kod); self.send_header("Content-Type", "video/mp4"); self.send_header("Accept-Ranges", "bytes"); self.send_header("Content-Length", str(po - od + 1)); self.send_header("Cache-Control", "private, max-age=86400")
        if kod == 206: self.send_header("Content-Range", f"bytes {od}-{po}/{n}")
        self.end_headers()
        try:
            with open(c, "rb") as f:
                f.seek(od); z = po - od + 1
                while z > 0:
                    b = f.read(min(z, 1 << 18))
                    if not b: break
                    self.wfile.write(b); z -= len(b)
        except (BrokenPipeError, ConnectionResetError): pass
    def do_OPTIONS(self): self.out(200 if self.host_ok() else 403, {})
    def do_GET(self):
        if not self.host_ok(): return self.out(403, {"chyba": "host"})
        p = urlsplit(self.path).path
        if p == "/stav": return self.out(200, stav())
        if p == "/widget.js": return self.out(200, open(HERE + "/widget.js", "rb").read(), "text/javascript; charset=utf-8")
        if p == "/": return self.out(200, b'<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Models on the server</title><body><script src="/widget.js" data-stranka="1"></script>', "text/html; charset=utf-8")
        if p.startswith("/video/") and p.endswith("/zmazat"): return self.zmaz_video(p[7:-7], False)
        if p.startswith("/video/"): return self.video(p[7:])
        if p == "/kluc":
            return self.out(200, {"kluc": key()}) if self.spravca() else self.out(403, {"chyba": "Open WebUI administrators only"})
        if p.startswith(("/hermes/", "/rea/", "/server/")): return ovladanie.get(self, p)
        if p == "/v1/models":
            if not self.s_klucom(): return self.out(401, {"error": {"message": "API key missing or wrong"}})
            nz = nove.nezmestia_sa()
            return self.out(200, {"object": "list", "data": [{"id": m, "name": m + (" (does not fit on the GPU)" if m in nz else " (video generation)" if nove.je_video(m) else ""), "object": "model", "created": 0, "owned_by": "server"} for m in prepinac.zoznam()]})
        self.out(404, {})
    def do_POST(self):
        if not self.host_ok(): return self.out(403, {"chyba": "host"})
        p = urlsplit(self.path).path; n = int(self.headers.get("Content-Length") or 0)
        if p.startswith("/video/") and p.endswith("/zmazat"): return self.zmaz_video(p[7:-7], True)
        if p == "/rea/nahraj": return ovladanie.nahraj(self, n)
        if n > 64 << 20: return self.out(413, {})
        telo = self.rfile.read(n)
        if p.startswith("/v1/"):
            if not self.s_klucom(): return self.out(401, {"error": {"message": "API key missing or wrong"}})
            return prepinac.posli(self, PREP, telo)
        if p.startswith(("/hermes/", "/rea/", "/server/")): return ovladanie.post(self, p, telo)
        if p == "/prepni":
            if not (self.s_klucom() or (self.pouzivatel() or {}).get("role") in ("admin", "user")): return self.out(403, {"chyba": "signed-in users only"})
            try: m = prepinac.meno(json.loads(telo)["model"])
            except Exception: return self.out(400, {"chyba": "model"})
            if m not in prepinac.zoznam(): return self.out(404, {"chyba": "model is not on the server"})
            if m in nove.nezmestia_sa(): return self.out(409, {"chyba": nove.nezmestia_sa()[m]})
            PREP.vyber(m); return self.out(202, {"pripaja": m})
        self.out(404, {})
class S(ThreadingHTTPServer): daemon_threads = True; request_queue_size = 64
PREP = None
if __name__ == "__main__": signal.signal(signal.SIGTERM, ovladanie.r_koniec); PREP = prepinac.Prepinac(); S(("0.0.0.0", PORT), H).serve_forever()
