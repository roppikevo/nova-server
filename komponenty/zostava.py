#!/usr/bin/env python3
"""Tests this computer and picks the installation settings for it.
  zostava.py check               report + can it run here? (exit 1 = no); --json prints the profile
  zostava.py plan MODEL          asks the engine which settings fit this GPU and RAM, prints the arguments (exit 1 = nothing fits)
  zostava.py trial CONF          starts the model, asks it one question; lowers the settings and tries again if that fails"""
import json, os, re, subprocess, sys, time, urllib.request
H = os.path.expanduser("~"); KROKY = [262144, 131072, 65536, 32768, 16384, 8192]
ADA = re.compile(r"RTX (40[5-9]0|\d{4} Ada)|\bL4\b|\bL40S?\b|Ada Generation", re.I)

def sh(*a, t=30, env=None):
    try: p = subprocess.run(a, capture_output=True, text=True, timeout=t, env=env); return p.stdout.strip() if p.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired): return ""
def cislo(x):
    try: return int(float(x))
    except (TypeError, ValueError): return 0

def zisti():
    """Facts about the computer. NOVA_TEST_FACTS = file with facts for tests."""
    if os.environ.get("NOVA_TEST_FACTS"): return json.load(open(os.environ["NOVA_TEST_FACTS"]))
    pol = "index,uuid,name,memory.total,memory.free,driver_version"
    v = sh("nvidia-smi", "--query-gpu=" + pol + ",compute_cap", "--format=csv,noheader,nounits") or sh("nvidia-smi", "--query-gpu=" + pol, "--format=csv,noheader,nounits")
    karty = []
    for r in v.splitlines():
        c = [x.strip() for x in r.split(",")]
        if len(c) >= 6: karty.append({"index": cislo(c[0]), "uuid": c[1], "name": c[2], "total": cislo(c[3]), "free": cislo(c[4]), "driver": c[5], "cap": c[6] if len(c) > 6 else ""})
    mem = dict(re.findall(r"^(\w+):\s+(\d+)", open("/proc/meminfo").read(), re.M)); cpu = open("/proc/cpuinfo").read()
    rel = open("/proc/sys/kernel/osrelease").read().lower(); wsl = "microsoft" in rel
    os_r = dict(re.findall(r'^(\w+)="?([^"\n]*)', open("/etc/os-release").read(), re.M)) if os.path.exists("/etc/os-release") else {}
    zdroj = sh("findmnt", "-no", "SOURCE", "--target", "/opt").split("[")[0]
    disky = [r.split() for r in sh("lsblk", "-rsno", "ROTA,TYPE", zdroj).splitlines()] if zdroj.startswith("/dev/") else []
    st = os.statvfs("/opt" if os.path.isdir("/opt") else "/")
    return {"arch": os.uname().machine, "os": os_r.get("PRETTY_NAME", "?"), "apt": bool(sh("which", "apt-get")), "systemd": os.path.isdir("/run/systemd/system"), "wsl": wsl,
            "cpu": (re.search(r"model name\s*:\s*(.+)", cpu) or [0, "?"])[1], "avx2": " avx2" in cpu, "jadra": os.cpu_count() or 1,
            "ram": cislo(mem.get("MemTotal")) // 1024, "ram_free": cislo(mem.get("MemAvailable")) // 1024,
            "disk_gb": st.f_bavail * st.f_frsize // 2**30, "hdd": (not wsl) and any(d[0] == "1" and d[1] == "disk" for d in disky if len(d) > 1), "karty": karty}

def je_ada(k): return k["cap"] == "8.9" if k.get("cap") and k["cap"][0].isdigit() else bool(ADA.search(k["name"]))

def posud(f, model_je=False):
    """(errors, warnings, profile)"""
    E, W, P = [], [], {}
    if f["arch"] != "x86_64": E.append("a 64-bit Intel/AMD computer (x86_64) is required, this is " + f["arch"])
    if not f["apt"]: E.append("a system with apt is required (Ubuntu or Debian)")
    if not f["systemd"]: E.append("systemd is not running" + (" (WSL: add [boot] and systemd=true to /etc/wsl.conf, then 'wsl --shutdown')" if f["wsl"] else ""))
    if not f["avx2"]: E.append("the processor has no AVX2, the engine needs it")
    ada = [k for k in f["karty"] if je_ada(k)]
    if not f["karty"]: E.append("no NVIDIA GPU found (nvidia-smi). If you just installed the driver, reboot and run the installer again")
    elif not ada:
        n = ", ".join(k["name"] for k in f["karty"])
        E.append("the engine runs only on RTX 40 / Ada cards, found: " + n + (". For RTX 50 cards see the original project https://github.com/jesdga95/basalt" if re.search(r"RTX 50", n) else ""))
    else:
        k = max(ada, key=lambda x: x["total"]); P["gpu"] = k["name"]; P["vram"] = k["total"]
        if len(f["karty"]) > 1: P["uuid"] = k["uuid"]; W.append("several GPUs found, using " + k["name"])
        if cislo(k["driver"].split(".")[0]) < 580: E.append("NVIDIA driver 580 or newer is required, this is " + k["driver"] + ". Update it, reboot and run again")
        if k["total"] < 5900: E.append("the GPU has %d MiB of memory, at least 6 GB is required" % k["total"])
        elif k["total"] < 7900: W.append("the model is made for 8 GB cards; with %d MiB it may be slow or not fit" % k["total"])
        strop = 262144 if k["total"] >= 15500 else 131072 if k["total"] >= 11500 else 65536 if k["total"] >= 7900 else 32768
        P["kontexty"] = [x for x in KROKY if x <= strop]
    if f["ram"] < 15000: E.append("at least 16 GB of RAM is required, this computer has %.0f GB" % (f["ram"] / 1024))
    elif f["ram"] < 28000: W.append("tested with 30 GB of RAM; with %.0f GB close other programs and expect smaller settings" % (f["ram"] / 1024))
    P["ram_reserve"] = 4096 if f["ram"] >= 28000 else 2048
    P["ple"] = "direct"
    if f["hdd"]:
        if f["ram"] >= 44000: P["ple"] = "ram"; W.append("/opt is on a hard disk (HDD): part of the model will be kept in RAM instead")
        else: W.append("/opt is on a hard disk (HDD): the model will be very slow, an SSD is recommended")
    treba = 30 if model_je else 60
    if f["disk_gb"] < treba: E.append("%d GB of free space in /opt is required, there is %d GB" % (treba, f["disk_gb"]))
    return E, W, P

def argumenty(P, ctx, obraz="dynamic"):
    return "--max-running 1 --max-context %d --kv int8 --ple-io %s --drafter mtp --vram-reserve-mib 400 --ram-reserve-mib %d --reasoning-effort low%s" % (
        ctx, P["ple"], P["ram_reserve"], " --vision dynamic --media-cache" if obraz else "")

def moznosti(P): return [(c, True) for c in P["kontexty"]] + [(P["kontexty"][-1], False)]

def prostredie(P):
    e = dict(os.environ)
    if P.get("uuid"): e["CUDA_VISIBLE_DEVICES"] = P["uuid"]
    if e.get("NOVA_CUDA"): e["LD_LIBRARY_PATH"] = e["NOVA_CUDA"] + "/lib64"
    return e

def planuj(model, P):
    """First setting the engine accepts. None = the engine gave no answer."""
    dovod, odpoved = "", False
    for ctx, obraz in moznosti(P):
        a = argumenty(P, ctx, obraz)
        v = sh(H + "/basalt-rtx40/bin/basalt", "serve", model, "--port", "18099", *a.split(), "--gpu-plan", t=120, env=prostredie(P))
        try: m = json.loads(v[v.index("{"):])["memory"]; h = m.get("host") or {}
        except (ValueError, KeyError, TypeError): continue
        odpoved = True; treba, je = h.get("total") or 0, h.get("available") or 0
        if m["verdict"] == "no": dovod = m.get("why") or "it does not fit"; print("  context %d: no (%s)" % (ctx, dovod), file=sys.stderr); continue
        if treba and je and treba + P["ram_reserve"] * 2**20 > je: dovod = "needs %.1f GB of free RAM, there is %.1f GB" % ((treba / 2**30 + P["ram_reserve"] / 1024), je / 2**30); print("  context %d: no (%s)" % (ctx, dovod), file=sys.stderr); continue
        print("  context %d: yes (%s)" % (ctx, "whole model on the GPU" if m["verdict"] == "fits" else "GPU + RAM"), file=sys.stderr); return a
    if not odpoved: return None
    raise SystemExit("  The model does not fit this computer: " + dovod)

def zapis(conf, kluc, hod):
    s = open(conf).read(); r = "%s=%s" % (kluc, '"%s"' % hod if " " in hod else hod)
    s = re.sub(r"(?m)^%s=.*$" % kluc, lambda _: r, s) if re.search(r"(?m)^%s=" % kluc, s) else s.rstrip("\n") + "\n" + r + "\n"
    open(conf, "w").write(s)

def odpovie(limit):
    """Waits for the model and asks one question. Returns (ok, text)."""
    U = "http://127.0.0.1:18092"; k = open(H + "/basalt-rtx40/api.key").readline().strip(); t = time.time(); chyby = 0
    while time.time() - t < limit:
        try:
            z = json.load(urllib.request.urlopen(U + "/health", timeout=5)); chyby = 0
            if z.get("loaded"): break
        except Exception:
            chyby += 1
            if chyby > 5 and not sh("pgrep", "-u", str(os.getuid()), "-f", "--", "--port 18092 --alias qwen4"): return False, "the engine stopped"
        time.sleep(3)
    else: return False, "loading took too long"
    r = urllib.request.Request(U + "/v1/chat/completions", json.dumps({"model": "qwen4", "messages": [{"role": "user", "content": "Count from 1 to 40."}], "max_tokens": 300}).encode(), {"Content-Type": "application/json", "Authorization": "Bearer " + k})
    try: t = time.time(); d = json.load(urllib.request.urlopen(r, timeout=300)); n = (d.get("usage") or {}).get("completion_tokens", 0)
    except Exception as e: return False, "no answer: %s" % e
    return (True, "%.0f tokens per second" % (n / max(time.time() - t, .01))) if n else (False, "empty answer")

def skuska(conf, P):
    B = H + "/basalt-rtx40/"; teraz = re.search(r"--max-context (\d+)", open(conf).read()); teraz = int(teraz[1]) if teraz else P["kontexty"][0]
    for ctx, obraz in [m for m in moznosti(P) if m[0] <= teraz]:
        a = argumenty(P, ctx, obraz); zapis(conf, "NOVA_MODEL_ARGS", a); print("  trying context %d%s ..." % (ctx, "" if obraz else ", without images"), flush=True)
        subprocess.run([B + "vypni.sh"], capture_output=True); subprocess.run([B + "zapni.sh"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env={k: v for k, v in os.environ.items() if not k.startswith("NOVA_")})
        ok, co = odpovie(cislo(os.environ.get("NOVA_TRIAL_SECONDS")) or 900)
        if ok:
            print("  TEST PASSED: context %d, %s" % (ctx, co))
            if ctx < 32768: print("  NOTE: this is a small context; keep chats short and files small.")
            return 0
        print("  failed: " + co)
    print("  TEST FAILED. See ~/nova-agent/basalt40/server.log"); return 1

def main(a):
    f = zisti(); model = "/opt/ai/models/basalt-qwen4-35b-a3b/Qwen4-35B-A3B-orcarouter-abl-STQ-2.25bpw.basalt"; E, W, P = posud(f, os.path.exists(model)); co = a[0] if a else "check"
    if co == "check":
        if "--json" in a: print(json.dumps(P)); return 1 if E else 0
        print("  System:    %s%s" % (f["os"], ", Windows WSL2" if f["wsl"] else "")); print("  Processor: %s, %d threads, AVX2 %s" % (f["cpu"], f["jadra"], "yes" if f["avx2"] else "NO"))
        for k in f["karty"]: print("  GPU:       %s, %d MiB, driver %s" % (k["name"], k["total"], k["driver"]))
        print("  RAM:       %.0f GB (%.0f GB free)" % (f["ram"] / 1024, f["ram_free"] / 1024)); print("  Disk /opt: %d GB free, %s" % (f["disk_gb"], "HDD" if f["hdd"] else "WSL disk" if f["wsl"] else "SSD or unknown"))
        for w in W: print("  WARNING: " + w)
        for e in E: print("  ERROR: " + e)
        print("  RESULT: " + ("this computer cannot run nova-server" if E else "suitable. Starting point: context up to %d tokens; the engine confirms it after the download" % P["kontexty"][0]))
        return 1 if E else 0
    if E: print("  " + E[0], file=sys.stderr); return 1
    if co == "plan":
        v = planuj(a[1], P)
        if v is None: v = argumenty(P, min(P["kontexty"][0], 65536)); print("  The engine gave no plan, using a careful default.", file=sys.stderr)
        print(v); return 0
    if co == "write":
        zapis(a[1], "NOVA_MODEL_ARGS", a[2])
        if P.get("uuid"): zapis(a[1], "CUDA_VISIBLE_DEVICES", P["uuid"])
        return 0
    if co == "trial": return skuska(a[1], P)
    print(__doc__); return 2
if __name__ == "__main__": sys.exit(main(sys.argv[1:]))
