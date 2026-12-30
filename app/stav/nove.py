"""Nove modely: sam najde stiahnute modely v /opt/ai/models, ktore nie su v models.ini, a spusti ich spravnym motorom.
.basalt = druhy Basalt (~/basalt-rtx40-viac, vsetky typy), .gguf = vlastny llama-server, video (Wan 2.2 TI2V 5B .gguf) = ComfyUI cez ~/video-wan/video.py. Bezi najviac jeden, na porte 18096, len pre tento server.
Volitelne nove.json: {"ignoruj": ["priecinok"], "volby": {"model": ["--max-context", "32768"]}}. Co sa nezmestilo na kartu, je v nejde.json (zmaz zaznam = skusi sa znova)."""
import glob, json, os, re, struct, subprocess, threading, time, urllib.request
HERE = os.path.dirname(os.path.abspath(__file__)); HOME = os.path.expanduser("~"); E = os.environ.get
MODELY, INI, PORT, JEDNOTKA = E("MODELY", "/opt/ai/models"), E("INI", "/etc/ai/models.ini"), int(E("NOVY_PORT", 18096)), E("NOVY_JEDNOTKA", "novy-model")
VIAC, LLAMA_BIN = E("VIAC", HOME + "/basalt-rtx40-viac"), E("LLAMA_BIN", "/opt/ai/llama.cpp/build/bin/llama-server")
CONF, NEJDE, LOG = E("NOVE_CONF", HERE + "/nove.json"), E("NEJDE", HERE + "/nejde.json"), E("NOVY_LOG", HOME + "/nova-agent/basalt40/novy.log")
ZAPNI, CUDA, URL = E("ZAPNI", HOME + "/basalt-rtx40/zapni.sh"), E("NOVA_CUDA", "/usr/local/cuda-13.5") + "/lib64", f"http://127.0.0.1:{PORT}"
ENV = {**os.environ, "XDG_RUNTIME_DIR": f"/run/user/{os.getuid()}"}
zamok = threading.Lock(); pamat = [0, {}]

VIDEO = E("VIDEO", HOME + "/video-wan/video.py")
KRESLIACE = {"wan", "flux", "flux2", "sd1", "sdxl", "sd3", "hyvid", "hunyuan_video", "ltxv", "ltxv2", "qwen_image", "aura", "hidream", "cosmos", "lumina2", "chroma", "z_image", "pig"}
def cisty(cesta, inak):
    try: return json.load(open(cesta, encoding="utf-8"))
    except Exception: return inak
def karta():
    try: return subprocess.run(["nvidia-smi", "--query-gpu=name,memory.total", "--format=csv,noheader"], capture_output=True, text=True, timeout=5).stdout.strip()
    except Exception: return ""
KARTA = karta(); CAKAJ = 40   # tolko sekund sa subor nesmie menit, aby sa nebral ako este kopirovany

def basalt_ok(c):
    """Typ modelu, ak je subor cely (velkost sedi s hlavickou, casti nie su kratsie)."""
    with open(c, "rb") as f:
        h = f.read(65536)
        if h[:8] != b"BASALTMF": return None
        n, velkost, cast, dalsie = *struct.unpack_from("<IQ", h, 12), h[24], h[25]
        if cast or os.path.getsize(c) < velkost: return None
        for i in range(dalsie):
            b = struct.unpack_from("<Q", h, 64 + 128 * n + 40 * i)[0]; p = re.sub(r"-01\.basalt$", f"-{i + 2:02d}.basalt", c)
            if p == c or os.path.getsize(p) < b: return None
        for i in range(n):
            meno, od, b = struct.unpack_from("<64sQQ", h, 64 + 128 * i)
            if meno.split(b"\0")[0] == b"meta":
                f.seek(od); m = re.search(rb'"general\.architecture"\s*:\s*"([^"]+)"', f.read(min(b, 64 << 20))); return m[1].decode() if m else "neznamy"
    return None

def gguf_cely(c):
    """Subor GGUF je cely: siaha az za zaciatok posledneho tenzora (rozkopirovany subor neprejde)."""
    V = {0: 1, 1: 1, 2: 2, 3: 2, 4: 4, 5: 4, 6: 4, 7: 1, 10: 8, 11: 8, 12: 8}
    with open(c, "rb") as f:
        def u(k): return struct.unpack("<" + k, f.read(struct.calcsize(k)))[0]
        def text(): return f.read(u("Q"))
        def hodnota(t):
            if t == 8: return text()
            if t == 9:
                t, n = u("I"), u("Q")
                if t in V: f.seek(V[t] * n, 1)
                else:
                    for _ in range(n): hodnota(t)
                return None
            b = f.read(V[t]); return struct.unpack("<I", b)[0] if t == 4 else None
        if f.read(4) != b"GGUF": return False
        u("I"); tenzory, kv = u("Q"), u("Q"); zarov, posl, typ = 32, 0, "neznamy"
        for _ in range(kv):
            k = text(); h = hodnota(u("I"))
            if k == b"general.alignment" and h: zarov = h
            if k == b"general.architecture" and h: typ = h.decode("utf-8", "replace")
        for _ in range(tenzory):
            text(); f.seek(8 * u("I"), 1); u("I"); posl = max(posl, u("Q"))
        return typ if os.path.getsize(c) > -(-f.tell() // zarov) * zarov + (posl if tenzory else -1) else ""
overene = {}
def cely(c):
    st = os.stat(c); k = (c, st.st_size, st.st_mtime)
    if k not in overene:
        try: overene[k] = gguf_cely(c)
        except (struct.error, KeyError, MemoryError, OverflowError): overene[k] = False
    return overene[k]
def gguf_ok(c):
    m = re.search(r"-(\d{5})-of-(\d{5})\.gguf$", c)
    casti = [c] if not m else [c[:m.start()] + f"-{i:05d}-of-{m[2]}.gguf" for i in range(1, int(m[2]) + 1)]
    return cely(casti[0]) if (not m or m[1] == "00001") and all(time.time() - os.path.getmtime(x) > CAKAJ and cely(x) for x in casti) else ""

def rozrobene():
    """Priecinky, do ktorych sa este stahuje alebo sa kontroluju."""
    import stahovania
    r = set()
    for p in cisty(stahovania.ZOZNAM, []):
        try:
            if stahovania.z_logu(os.path.expanduser(p["log"]))[0] != "HOTOVO": r.add(os.path.realpath(p["priecinok"]))
        except Exception: pass
    return r

def hladaj():
    zname = set(); ign = {os.path.realpath(os.path.join(MODELY, x)) for x in cisty(CONF, {}).get("ignoruj", [])}
    try: zname |= {os.path.realpath(x) for x in re.findall(r"^\s*model\s*=\s*(\S.*?)\s*$", open(INI, encoding="utf-8").read(), re.M)}
    except OSError: return {}      # bez zoznamu znamych radsej nic
    if E("NOVA_MODEL"): zname.add(os.path.realpath(E("NOVA_MODEL")))   # hlavny model neponukaj druhy raz
    try: zname |= {os.path.realpath(x) for x in re.findall(r"(/\S+\.basalt)", open(ZAPNI).read())}
    except OSError: pass
    ign |= rozrobene(); o, subory, ine, wan14 = {}, [], {}, {}
    try: obsadene = set(re.findall(r"^\s*\[([^\]]+)\]", open(INI, encoding="utf-8").read(), re.M)) | {"Qwen4-35B-A3B", "qwen4"}
    except OSError: obsadene = set()
    for d, pod, fs in os.walk(MODELY, followlinks=True):
        pod[:] = sorted(p for p in pod if not p.startswith(".")) if d[len(MODELY):].count("/") < 4 else []
        if os.path.realpath(d) in ign: pod[:] = []; continue
        subory += [os.path.join(d, f) for f in sorted(fs) if f.endswith((".basalt", ".gguf")) and not f.startswith(".")]
        if d != MODELY and any(f.endswith((".safetensors", ".bin", ".pth")) for f in fs) and "config.json" in fs: ine[os.path.basename(d)] = "The switcher cannot run this format (safetensors). A .gguf or .basalt version is needed."
    for c in subory:
        r = os.path.realpath(c); s = c.rsplit(".", 1)[-1]
        if r in zname or r in ign or "mmproj" in os.path.basename(c).lower(): continue
        try:
            st = os.stat(c)
            if st.st_size < 1 << 20 or time.time() - st.st_mtime < CAKAJ or glob.glob(glob.escape(os.path.dirname(c)) + "/.cache/huggingface/download/**/*.incomplete", recursive=True): continue
            typ = basalt_ok(c) if s == "basalt" else gguf_ok(c)
        except (OSError, struct.error): continue
        if not typ: continue
        motor = s
        if typ in KRESLIACE and s == "gguf":
            motor = "video"; b14 = typ == "wan" and re.search(r"(t2v|i2v)-?A14B.*(high|low).?noise", os.path.basename(c), re.I)
            if b14 and os.path.exists(VIDEO): wan14.setdefault(b14[1].lower(), {}).setdefault(b14[2].lower(), c); continue
            if not (typ == "wan" and re.search(r"ti2v.?5b|5b.?ti2v", os.path.basename(c), re.I) and os.path.exists(VIDEO)):
                ine[os.path.basename(c)[:-5]] = "Image or video model (%s). Only Wan 2.2 T2V and I2V 14B and TI2V-5B are supported so far, this type cannot be started." % typ; continue
        elif s == "gguf" and typ in ("t5", "t5encoder", "clip"): continue      # pomocne subory
        m = re.sub(r"(-00001-of-\d{5}|-01)?\.(basalt|gguf)$", "", os.path.basename(c))
        if m in o or m in obsadene: m += "-" + os.path.basename(os.path.dirname(c))
        if m in o or m in obsadene: continue
        o[m] = {"cesta": c, "motor": motor, "typ": typ, "znak": [st.st_size, int(st.st_mtime), KARTA]}
    cele = {k: [v["high"], v["low"]] for k, v in wan14.items() if len(v) == 2}      # 14B = dvojica suborov, v zozname jeden model
    if cele: o["Wan2.2-14B-Video"] = {"cesta": cele, "motor": "video", "typ": "wan14", "znak": [KARTA, *sorted(x for v in cele.values() for x in v)]}
    for k, v in wan14.items():
        if k not in cele: ine[f"Wan2.2-{k.upper()}-14B"] = "The second file is missing, both HighNoise and LowNoise are needed."
    global nepodporovane; nepodporovane = ine
    return o
nepodporovane = {}

def vsetky():
    with zamok:
        if time.time() - pamat[0] > 15:
            try: pamat[1] = hladaj()
            except Exception as e: print("nove:", e, flush=True)
            pamat[0] = time.time()
        return dict(pamat[1])
def nezmestia_sa():
    z = cisty(NEJDE, {}); return {m: z[m]["dovod"] for m, v in vsetky().items() if m in z and z[m]["znak"] == v["znak"]}
def neidu(): n = nezmestia_sa(); return {**nepodporovane, **n}
def pouzitelne(): n = nezmestia_sa(); return {m: v for m, v in vsetky().items() if m not in n}

def je_video(m): return vsetky().get(m, {}).get("motor") == "video"
def bezi(): return subprocess.run(["systemctl", "--user", "is-active", "-q", JEDNOTKA], env=ENV).returncode == 0
def stav():
    """(model, loaded / loading) alebo (None, unloaded)"""
    try:
        with urllib.request.urlopen(URL + "/v1/models", timeout=4) as f: m = json.load(f)["data"][0]
        v = (m.get("status") or {}).get("value", "loaded"); return m["id"], "loaded" if v == "loaded" else "loading"
    except Exception: return (cisty(LOG + ".json", None), "loading") if bezi() else (None, "unloaded")
def vypni():
    if not bezi(): return
    subprocess.run(["systemctl", "--user", "stop", JEDNOTKA], env=ENV, capture_output=True, timeout=60); time.sleep(1)

def prikazy(m, v):
    """Postupne pokusy: najprv plne nastavenie, potom usporne."""
    navyse = cisty(CONF, {}).get("volby", {}).get(m, [])
    if v["motor"] == "video": yield [os.path.dirname(VIDEO) + "/venv/bin/python", VIDEO, *(["--model", v["cesta"]] if isinstance(v["cesta"], str) else [y for k, d in v["cesta"].items() for y in ("--" + k, *d)]), "--alias", m, "--port", str(PORT), *navyse]
    elif v["motor"] == "gguf":
        for ctx in ("16384", "4096"): yield [LLAMA_BIN, "-m", v["cesta"], "--alias", m, "--host", "127.0.0.1", "--port", str(PORT), "-c", ctx, "--parallel", "1", "--threads", "8", "--flash-attn", "on", "--cache-type-k", "q8_0", "--cache-type-v", "q8_0", "--fit-target", "512", "--jinja", *navyse]
    else:
        for x in (["--max-context", "16384"], ["--max-context", "4096", "--spec", "0"]): yield [VIAC + "/bin/basalt", "serve", v["cesta"], "--alias", m, "--host", "127.0.0.1", "--port", str(PORT), "--max-running", "1", "--vram-reserve-mib", "400", "--ram-reserve-mib", "5120", *x, *navyse]
def spusti(m, prikaz):
    os.makedirs(os.path.dirname(LOG), exist_ok=True); open(LOG, "w").close(); json.dump(m, open(LOG + ".json", "w"))
    r = subprocess.run(["systemd-run", "--user", "--collect", "--unit=" + JEDNOTKA, "-p", "MemoryMax=" + ("24G" if VIDEO in prikaz else "22G"), "-p", "MemorySwapMax=" + ("4G" if VIDEO in prikaz else "0"), "-p", "OOMPolicy=kill", "-p", "TimeoutStopSec=20", "--setenv=LD_LIBRARY_PATH=" + CUDA, "-p", "StandardOutput=append:" + LOG, "-p", "StandardError=append:" + LOG, "--working-directory=" + (VIAC if "/bin/basalt" in prikaz[0] else HOME), *prikaz], env=ENV, capture_output=True, text=True, timeout=30)
    if r.returncode: raise RuntimeError(r.stderr.strip()[-200:])
def dovod():
    """(text chyby z logu, je to nedostatok pamate)"""
    try: t = open(LOG, encoding="utf-8", errors="replace").read()[-20000:]
    except OSError: t = ""
    r = [x for x in t.splitlines() if re.search(r"error|failed|refus|did not load", x, re.I)]
    x = next((y for y in r if "did not load" in y), r[0] if r else "")
    return (x.split("did not load: ")[-1] if "did not load: " in x else re.sub(r"^.*?error:? ", "", x)).strip()[:220], bool(re.search(r"out of (device )?memory|does not fit|do not fit|failed to allocate|unable to allocate|not enough|need[s]? .*(GiB|MiB)", x, re.I))
def nezmesti_sa(m, v, preco):
    z = cisty(NEJDE, {}); z[m] = {"znak": v["znak"], "dovod": preco}; json.dump(z, open(NEJDE, "w"), ensure_ascii=False, indent=1)
