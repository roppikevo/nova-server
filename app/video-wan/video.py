#!/usr/bin/env python3
"""Video model ako rozhovor: OpenAI API (/v1/models, /v1/chat/completions) nad ComfyUI. Spusta ho prepinac (nove.py) cez ~/video-wan/venv.
video.py --alias MENO --port 18096 a bud --model SUBOR (TI2V 5B), alebo --t2v HIGH LOW --i2v HIGH LOW (14B, staci aj jedna dvojica)
Popis = posledna sprava, obrazok v sprave = prvy zaber. V texte: "5 s", "na vysku", "stvorec", "720p". Video sa ulozi do ~/video-wan/videa a zobrazi v rozhovore."""
import argparse, asyncio, base64, json, os, random, re, secrets, shutil, signal, sys, time, unicodedata, uuid
import aiohttp
from aiohttp import web
def _adresa():
    """Adresa sluzby stavu, z ktorej prehliadac nacita hotove video (prve meno z NOVA_HOSTS, inak meno pocitaca)."""
    try: h = re.search(r"^NOVA_HOSTS=([^,\s]+)", open(os.path.expanduser("~/.config/nova-server.env")).read(), re.M)[1]
    except Exception: h = os.uname().nodename
    return f"http://{h}:18093/video/"
Z = os.path.expanduser("~/video-wan"); CPORT = int(os.environ.get("COMFY_PORT", 18098)); C = f"127.0.0.1:{CPORT}"
VIDEA = Z + "/videa"; ADRESA = os.environ.get("VIDEO_ADRESA") or _adresa()
a = argparse.ArgumentParser(); a.add_argument("--model"); a.add_argument("--t2v", nargs=2); a.add_argument("--i2v", nargs=2); a.add_argument("--alias", required=True); a.add_argument("--port", type=int, default=18096); A = a.parse_args()
RYCHLY = bool(re.search("turbo|fast", A.alias, re.I)); KROKY, CFG = (4, 1.0) if RYCHLY else (20, 5.0)
NEG = "色调艳丽，过曝，静态，细节模糊不清，字幕，风格，作品，画作，画面，静止，整体发灰，最差质量，低质量，JPEG压缩残留，丑陋的，残缺的，多余的手指，画得不好的手部，画得不好的脸部，畸形的，毁容的，形态畸形的肢体，手指融合，静止不动的画面，杂乱的背景，三条腿，背景人很多，倒着走"
V14 = not A.model; FPS = 16 if V14 else 24
pripraveny, proces, zamok = False, None, asyncio.Lock()

def odkaz(typ, ciel, meno):
    d = f"{Z}/ComfyUI/models/{typ}"; os.makedirs(d, exist_ok=True); p = f"{d}/{meno}"
    if os.path.lexists(p): os.unlink(p)
    os.symlink(ciel, p)
def pomocny(d, pripona):
    for k, _, fs in os.walk(f"{Z}/pomocne/{d}"):
        for f in sorted(fs):
            if f.endswith(pripona) and ".cache" not in k: return os.path.join(k, f)
    raise SystemExit(f"error: missing helper file {d}")

def volby(t):
    """Z textu vytiahne dlzku a tvar."""
    n = "".join(c for c in unicodedata.normalize("NFD", t.lower()) if not unicodedata.combining(c))
    m = re.search(r"\b(\d{1,2})\s*(s|sek|sekund\w*|sec|seconds?)\b", n); s = min(5, max(1, int(m[1]))) if m else 3
    hd = not V14 and bool(re.search(r"\b(720p|hd)\b", n)); dl, kr = (1280, 704) if hd else (832, 480)
    if re.search(r"na vysku|vertikal|portrait|9:16|tiktok|reels", n): w, h = kr, dl
    elif re.search(r"stvorec|stvorcov|square|1:1", n): w = h = 960 if hd else 640
    else: w, h = dl, kr
    return w, h, s, bool(re.search(r"na vysku|vertikal|portrait|9:16|tiktok|reels|stvorec|stvorcov|square|1:1|na sirku|16:9", n))

def graf14(text, w, h, s, obr, semienko):
    k = "i2v" if obr else "t2v"; N = lambda t, **i: {"class_type": t, "inputs": i}; dl = 16 * s + 1
    g = {"clip": N("CLIPLoaderGGUF", clip_name="umt5.gguf", type="wan"), "vae": N("VAELoader", vae_name="wan21.safetensors"),
         "poz": N("CLIPTextEncode", clip=["clip", 0], text=text), "neg": N("CLIPTextEncode", clip=["clip", 0], text=NEG)}
    poz, neg = ["poz", 0], ["neg", 0]
    if obr:
        g["img"] = N("LoadImage", image=obr); g["zm"] = N("ImageScale", image=["img", 0], upscale_method="lanczos", width=w, height=h, crop="center")
        g["lat"] = N("WanImageToVideo", positive=poz, negative=neg, vae=["vae", 0], width=w, height=h, length=dl, batch_size=1, start_image=["zm", 0]); poz, neg, lat = ["lat", 0], ["lat", 1], ["lat", 2]
    else: g["lat"] = N("EmptyHunyuanLatentVideo", width=w, height=h, length=dl, batch_size=1); lat = ["lat", 0]
    for c, x, od, po in (("ks", "high", 0, 2), ("ks2", "low", 2, 4)):   # prve dva kroky model na pohyb, dalsie dva na detaily
        g["u" + x] = N("UnetLoaderGGUF", unet_name=f"{k}-{x}.gguf"); g["l" + x] = N("LoraLoaderModelOnly", model=["u" + x, 0], lora_name=f"{k}-{x}.safetensors", strength_model=1.0)
        g["s" + x] = N("ModelSamplingSD3", model=["l" + x, 0], shift=5.0)
        g[c] = N("KSamplerAdvanced", model=["s" + x, 0], add_noise="enable" if od == 0 else "disable", noise_seed=semienko, steps=4, cfg=1.0, sampler_name="euler", scheduler="simple", positive=poz, negative=neg, latent_image=lat, start_at_step=od, end_at_step=po, return_with_leftover_noise="enable" if od == 0 else "disable"); lat = [c, 0]
    g["dek"] = N("VAEDecodeTiled", samples=lat, vae=["vae", 0], tile_size=256, overlap=64, temporal_size=64, temporal_overlap=8)
    g["vid"] = N("CreateVideo", images=["dek", 0], fps=16.0); g["out"] = N("SaveVideo", video=["vid", 0], filename_prefix="wan", format="mp4", codec="h264")
    return g
def graf(text, w, h, s, obr, semienko):
    if V14: return graf14(text, w, h, s, obr, semienko)
    lat = {"vae": ["vae", 0], "width": w, "height": h, "length": FPS * s + 1, "batch_size": 1}
    g = {"unet": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "vybrany.gguf"}},
         "clip": {"class_type": "CLIPLoaderGGUF", "inputs": {"clip_name": "umt5.gguf", "type": "wan"}},
         "vae": {"class_type": "VAELoader", "inputs": {"vae_name": "wan22.safetensors"}},
         "sd3": {"class_type": "ModelSamplingSD3", "inputs": {"model": ["unet", 0], "shift": 8.0 if not RYCHLY else 5.0}},
         "poz": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["clip", 0], "text": text}},
         "neg": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["clip", 0], "text": NEG}},
         "lat": {"class_type": "Wan22ImageToVideoLatent", "inputs": lat},
         "ks": {"class_type": "KSampler", "inputs": {"model": ["sd3", 0], "positive": ["poz", 0], "negative": ["neg", 0], "latent_image": ["lat", 0], "seed": semienko, "steps": KROKY, "cfg": CFG, "sampler_name": "uni_pc", "scheduler": "simple", "denoise": 1.0}},
         "dek": {"class_type": "VAEDecodeTiled", "inputs": {"samples": ["ks", 0], "vae": ["vae", 0], "tile_size": 256, "overlap": 64, "temporal_size": 32, "temporal_overlap": 8}},
         "vid": {"class_type": "CreateVideo", "inputs": {"images": ["dek", 0], "fps": 24.0}},
         "out": {"class_type": "SaveVideo", "inputs": {"video": ["vid", 0], "filename_prefix": "wan", "format": "mp4", "codec": "h264"}}}
    if obr:
        g["img"] = {"class_type": "LoadImage", "inputs": {"image": obr}}
        g["zm"] = {"class_type": "ImageScale", "inputs": {"image": ["img", 0], "upscale_method": "lanczos", "width": w, "height": h, "crop": "center"}}
        lat["start_image"] = ["zm", 0]
    return g

def posledna(d):
    """(text, obrazok ako bajty) z poslednej spravy pouzivatela"""
    m = next((x for x in reversed(d.get("messages", [])) if x.get("role") == "user"), {}); c = m.get("content", ""); obr = None
    if isinstance(c, list):
        for x in c:
            u = (x.get("image_url") or {}).get("url", "") if x.get("type") == "image_url" else ""
            if u.startswith("data:image/") and "," in u: obr = base64.b64decode(u.split(",", 1)[1])
        c = "\n".join(x.get("text", "") for x in c if x.get("type") == "text")
    return c.strip(), obr

def rozmer_obr(b):
    import io
    from PIL import Image
    i = Image.open(io.BytesIO(b)); i.load(); return i

async def vyrob(text, obr, hlas):
    """Vyrobi video, priebeh hlasi cez hlas(text). Vrati (subor, w, h, s, trvanie)."""
    w, h, s, tvar = volby(text); meno = None
    if obr:
        i = rozmer_obr(obr).convert("RGB")
        if not tvar: w, h = (max(w, h), min(w, h)) if i.width > i.height * 1.15 else (min(w, h), max(w, h)) if i.height > i.width * 1.15 else (640, 640)
        meno = secrets.token_hex(8) + ".png"; os.makedirs(Z + "/ComfyUI/input", exist_ok=True); i.save(f"{Z}/ComfyUI/input/{meno}")
    if V14 and not (A.i2v if obr else A.t2v): raise RuntimeError("the server is missing the 14B version for " + ("image animation" if obr else "text to video"))
    t0 = time.time(); cid = uuid.uuid4().hex; pid = None
    try:
        async with aiohttp.ClientSession() as k, k.ws_connect(f"ws://{C}/ws?clientId={cid}", heartbeat=30, max_msg_size=0) as ws:
            async with k.post(f"http://{C}/prompt", json={"prompt": graf(text, w, h, s, meno, random.getrandbits(48)), "client_id": cid}) as o:
                j = await o.json()
                if o.status != 200: raise RuntimeError(json.dumps(j.get("node_errors") or j.get("error"), ensure_ascii=False)[:400])
                pid = j["prompt_id"]
            await hlas(f"Video {w}×{h}, {s} s. Preparing…\n"); NODY = {"poz": "Reading the description…\n", "ks": "Drawing motion…\n" if V14 else "Drawing frames…\n", "ks2": "Drawing details…\n", "dek": "Assembling the video…\n"}; posl = 0
            while True:
                try: m = await ws.receive(timeout=20)
                except asyncio.TimeoutError:
                    await hlas(""); 
                    if proces.returncode is not None: raise RuntimeError("the video program exited, probably out of memory")
                    continue
                if m.type != aiohttp.WSMsgType.TEXT:
                    if m.type in (aiohttp.WSMsgType.CLOSED, aiohttp.WSMsgType.ERROR, aiohttp.WSMsgType.CLOSE, aiohttp.WSMsgType.CLOSING): raise RuntimeError("the video program exited, probably out of memory")
                    continue
                e = json.loads(m.data); D = e.get("data", {})
                if D.get("prompt_id") not in (None, pid): continue
                if e["type"] == "executing":
                    if D.get("node") is None: break
                    if D["node"] in NODY: await hlas(NODY[D["node"]])
                elif e["type"] == "progress" and D.get("node") in ("ks", "ks2") and (D["node"], D["value"]) != posl:
                    posl = (D["node"], D["value"]); await hlas(f"Step {posl[1]} of {D['max']} ({round(time.time() - t0)} s)\n")
                elif e["type"] == "execution_success": break
                elif e["type"] == "execution_error": raise RuntimeError(D.get("exception_message", "chyba")[:300])
                elif e["type"] == "execution_interrupted": raise RuntimeError("stopped")
            for _ in range(60):      # zapis do historie pride o chvilu neskor nez sprava o dokonceni
                async with k.get(f"http://{C}/history/{pid}") as o: his = (await o.json()).get(pid)
                if his and his.get("outputs"): break
                await asyncio.sleep(0.5)
            else: raise RuntimeError("result not found")
        f = next(x for n in his["outputs"].values() for v in n.values() if isinstance(v, list) for x in v if isinstance(x, dict) and str(x.get("filename", "")).endswith(".mp4"))
        ciel = time.strftime("%Y%m%d-%H%M%S-") + secrets.token_hex(8) + ".mp4"; os.makedirs(VIDEA, exist_ok=True)
        shutil.move(os.path.join(Z, "ComfyUI/output", f.get("subfolder", ""), f["filename"]), f"{VIDEA}/{ciel}"); pid = None
        return ciel, w, h, s, time.time() - t0
    finally:
        if meno:
            try: os.unlink(f"{Z}/ComfyUI/input/{meno}")
            except OSError: pass
        if pid: await asyncio.shield(zastav(pid))
async def zastav(pid):
    try:
        async with aiohttp.ClientSession() as k:
            await k.post(f"http://{C}/queue", json={"delete": [pid]}); await k.post(f"http://{C}/interrupt", json={})
    except Exception: pass

async def modely(r): return web.json_response({"object": "list", "data": [{"id": A.alias, "object": "model", "owned_by": "video", "status": {"value": "loaded" if pripraveny else "loading"}}]})
async def chat(r):
    d = await r.json(); text, obr = posledna(d); id = "chatcmpl-" + uuid.uuid4().hex[:24]; prud = bool(d.get("stream"))
    zak = lambda **x: {"id": id, "object": "chat.completion.chunk" if prud else "chat.completion", "created": int(time.time()), "model": A.alias, **x}
    uloha = text.startswith("### Task:")
    if uloha: hotove = json.dumps({"title": "🎬 Video", "tags": ["Video"], "follow_ups": [], "queries": []}, ensure_ascii=False)
    elif not text: hotove = "Write what the video should show."
    else: hotove = None
    o = None
    if prud:
        o = web.StreamResponse(headers={"Content-Type": "text/event-stream", "Cache-Control": "no-store"}); await o.prepare(r)
    async def posli(delta, koniec=None):
        if prud: await o.write(("data: " + json.dumps(zak(choices=[{"index": 0, "delta": delta, "finish_reason": koniec}]), ensure_ascii=False) + "\n\n").encode())
    async def hlas(t):
        if prud: await (posli({"reasoning_content": t}) if t else o.write(b": cakaj\n\n"))
        elif r.transport is None or r.transport.is_closing(): raise ConnectionResetError
    if hotove is None:
        try:
            if zamok.locked(): await hlas("Waiting for the previous video to finish…\n")
            async with zamok: f, w, h, s, t = await vyrob(text, obr, hlas)
            u = ADRESA + f; tt = f"{t:.0f} s" if t < 90 else f"{t / 60:.1f} min".replace(".", ",")
            hotove = f"<video controls>{u}</video>\n\n[Download video]({u}) · [Delete video]({u}/zmazat) · {w}×{h}, {s} s, created in {tt}"
        except (ConnectionResetError, asyncio.CancelledError): raise
        except Exception as e: print("error:", repr(e), flush=True); hotove = f"The video could not be created: {e}"
    if prud:
        await posli({"role": "assistant", "content": hotove}); await posli({}, "stop"); await o.write(b"data: [DONE]\n\n"); await o.write_eof(); return o
    return web.json_response(zak(choices=[{"index": 0, "message": {"role": "assistant", "content": hotove}, "finish_reason": "stop"}], usage={"prompt_tokens": 0, "completion_tokens": 0, "total_tokens": 0}))

async def comfy(app):
    global proces
    odkaz("clip", pomocny("umt5", ".gguf"), "umt5.gguf")
    if V14:
        odkaz("vae", pomocny("vae21", ".safetensors"), "wan21.safetensors")
        for k, d in (("t2v", A.t2v), ("i2v", A.i2v)):
            for x, f in zip(("high", "low"), d or ()): odkaz("unet", os.path.realpath(f), f"{k}-{x}.gguf"); odkaz("loras", pomocny("lora", {"t2v": "t2v_lightx2v_4steps_lora_v1.1", "i2v": "i2v_lightx2v_4steps_lora_v1"}[k] + f"_{x}_noise.safetensors"), f"{k}-{x}.safetensors")
    else: odkaz("unet", os.path.realpath(A.model), "vybrany.gguf"); odkaz("vae", pomocny("vae22", ".safetensors"), "wan22.safetensors")
    proces = await asyncio.create_subprocess_exec(sys.executable, "main.py", "--listen", "127.0.0.1", "--port", str(CPORT), "--disable-auto-launch", "--offline", cwd=Z + "/ComfyUI")
    async def cakaj():
        global pripraveny
        async with aiohttp.ClientSession() as k:
            while proces.returncode is None:
                try:
                    async with k.get(f"http://{C}/system_stats", timeout=aiohttp.ClientTimeout(total=5)) as o:
                        if o.status == 200: pripraveny = True; print("pripraveny", flush=True); break
                except Exception: pass
                await asyncio.sleep(1)
        await proces.wait(); print("error: ComfyUI exited, code", proces.returncode, flush=True); os.kill(os.getpid(), signal.SIGTERM)
    app["cakaj"] = asyncio.create_task(cakaj()); yield
    if proces.returncode is None: proces.terminate()
app = web.Application(client_max_size=64 << 20); app.cleanup_ctx.append(comfy)
app.router.add_get("/v1/models", modely); app.router.add_post("/v1/chat/completions", chat)
if __name__ == "__main__": web.run_app(app, host="127.0.0.1", port=A.port, access_log=None, handler_cancellation=True)
