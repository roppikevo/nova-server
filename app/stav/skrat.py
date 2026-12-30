"""Skracovanie dlhych rozhovorov, v ktorych Qwen4 pracuje na serveri (nastroje mosta). Ked sa rozhovor blizi k limitu modelu,
najstarsie vystupy nastrojov (precitane subory) sa v poziadavke nahradia kratkou poznamkou. Rozhovor v Open WebUI sa nemeni.
Prechadza spravy v poradi, preto pri dalsej sprave skrati to iste a motor nemusi citat vsetko odznova."""
import json
ZNAK = "[omitted to save space"
def nasa(d):
    """Len rozhovory s nastrojmi mosta; Hermes si kontext skracuje sam."""
    n = {t.get("function", {}).get("name") for t in d.get("tools") or [] if isinstance(t, dict)}
    for m in d.get("messages") or []: n |= {c.get("function", {}).get("name") for c in m.get("tool_calls") or []}
    return bool(n & {"undo_last_change", "list_projects"})
def velkost(m): return int(len(json.dumps([m.get("content"), m.get("tool_calls")], ensure_ascii=False)) / 2.9) + 8
def odhad(d): return int(len(json.dumps(d.get("tools") or [], ensure_ascii=False)) / 2.9) + sum(velkost(m) for m in d["messages"])
def suhrn(S):
    """Sprava namiesto vypustenych najstarsich krokov: posledny zapisok a upravene subory."""
    t = "[Older steps of this conversation were removed to save space: %d tool calls. They were already done, do not repeat them." % S["kroky"]
    if S["subory"]: t += " Files changed so far: " + ", ".join(S["subory"][-40:]) + "."
    t += " Use read_notes for your notes and read_file for current file contents.]"
    return {"role": "assistant", "content": t + ("\n\nMy last saved notes:\n" + S["zapisok"][:8000] if S["zapisok"] else "")}
def zapamataj(S, m):
    for c in m.get("tool_calls") or []:
        f = c.get("function") or {}; S["kroky"] += 1
        try: a = json.loads(f.get("arguments") or "{}")
        except ValueError: continue
        if not isinstance(a, dict): continue
        if f.get("name") == "save_note": S["zapisok"] = max((v for v in a.values() if isinstance(v, str)), key=len, default="") or S["zapisok"]
        if f.get("name") in ("write_file", "edit_file"):
            p = next((str(a[k]) for k in ("path", "file", "file_path") if a.get(k)), None)
            if p: S["subory"] = [x for x in S["subory"] if x != p] + [p]
def kratka(m):
    if m.get("role") == "tool":
        t = m.get("content")
        if isinstance(t, list): t = "\n".join(x.get("text", "") for x in t if isinstance(x, dict))
        if not isinstance(t, str) or len(t) < 700: return None
        return {**m, "content": t[:200] + "\n%s: %d characters of older tool output. Use read_notes for your notes, or run the tool again if you need it.]" % (ZNAK, len(t))}
    if m.get("role") == "assistant" and m.get("tool_calls"):
        z = False; T = []
        for c in m["tool_calls"]:
            f = c.get("function") or {}
            try: a = json.loads(f.get("arguments") or "{}")
            except ValueError: a = None
            if isinstance(a, dict) and len(f["arguments"] if f.get("arguments") else "") > 900:
                a = {k: "%s: %d characters, read the file for its current content]" % (ZNAK, len(v)) if isinstance(v, str) and len(v) > 400 else v for k, v in a.items()}
                c = {**c, "function": {**f, "arguments": json.dumps(a, ensure_ascii=False)}}; z = True
            T.append(c)
        return {**m, "tool_calls": T} if z else None
PRIPOMIENKA = "\n\n[Reminder: this conversation is getting long and older tool output will be removed. Call save_note now with the important facts so far, then continue with the task.]"
def mena(m): return [c.get("function", {}).get("name") for c in m.get("tool_calls") or []]
def orez(d, budget):
    """Univerzalna poistka pre KAZDY rozhovor (aj bez nastrojov): nechaj system spravy a najnovsie cele kola
    (od user spravy), aby sa vzdy zmestil do budgetu. Zachova parovanie tool_calls<->tool (rez len na user sprave).
    Ak ani posledne kolo nestaci, skrati najdlhsie obsahy, nakoniec nechá len system + poslednu user spravu."""
    M = d.get("messages") or []
    sysm = [m for m in M if m.get("role") == "system"]
    rest = [m for m in M if m.get("role") != "system"]
    base = int(len(json.dumps(d.get("tools") or [], ensure_ascii=False)) / 2.9) + sum(velkost(m) for m in sysm)
    us = [i for i, m in enumerate(rest) if m.get("role") == "user"]
    vyb = next((i for i in us if base + sum(velkost(m) for m in rest[i:]) <= budget), None)
    if vyb is None: vyb = us[-1] if us else len(rest)
    kept = rest[vyb:]
    while kept and kept[0].get("role") != "user": kept = kept[1:]
    spolu = lambda: base + sum(velkost(m) for m in kept)
    i = 0
    while spolu() > budget and i < len(kept):
        m = kept[i]
        if isinstance(m.get("content"), str) and len(m["content"]) > 500:
            kept[i] = {**m, "content": m["content"][:500] + " [...skratene...]"}
        i += 1
    if spolu() > budget:
        lu = next((m for m in reversed(kept) if m.get("role") == "user"), None)
        if lu is not None:
            t = lu.get("content"); t = t if isinstance(t, str) else str(t)
            kept = [{**lu, "content": t[:max(400, budget * 2)]}]
    return {**d, "messages": sysm + kept}, len(rest) - len(kept)

def uprav(d, hore=46000, dole=26000):
    """Vrati (poziadavka, pocet skratenych sprav)."""
    M = list(d["messages"]); spolu = int(len(json.dumps(d.get("tools") or [], ensure_ascii=False)) / 2.9); n = 0; davka = 0; hotove = set(); od = 0; idcka = set(); pripom = False
    S = {"kroky": 0, "subory": [], "zapisok": ""}; prec = set(); kam = None; tvrdo = int(hore * 1.1)
    ma = "save_note" in {t.get("function", {}).get("name") for t in d.get("tools") or [] if isinstance(t, dict)}
    for i, m in enumerate(M):
        spolu += velkost(m); od += velkost(m)
        if {"save_note", "read_notes"} & set(mena(m)):      # zapisky sa neskracuju
            hotove.add(i); idcka |= {c.get("id") for c in m["tool_calls"] if c.get("function", {}).get("name") in ("save_note", "read_notes")}
            if "save_note" in mena(m): od = 0
        if m.get("tool_call_id") in idcka: hotove.add(i)
        if m.get("role") != "tool": davka = i
        elif ma and od > 16000 and isinstance(m.get("content"), str) and i not in hotove: M[i] = {**m, "content": m["content"] + PRIPOMIENKA}; od = 0; pripom = True
        if spolu <= hore: continue
        for zac, po, ciel in ((0, davka, dole), (davka, i, hore)):      # najprv starsie kroky, az potom vystupy z toho isteho kroku
            for j in range(zac, po):
                if spolu <= ciel: break
                if j in hotove: continue
                hotove.add(j); k = kratka(M[j])
                if k: spolu -= velkost(M[j]) - velkost(k); M[j] = k; n += 1
        if spolu <= tvrdo or i - davka < 0: continue
        # ani to nestaci (vela malych krokov): najstarsie kroky s nastrojmi vypustit cele, volanie vzdy spolu s jeho vystupmi
        j = 0
        while j < davka and spolu > dole:
            if j in prec or not (M[j].get("role") == "assistant" and M[j].get("tool_calls")): j += 1; continue
            k = j + 1
            while k < len(M) and M[k].get("role") == "tool": k += 1
            if k > davka: break
            zapamataj(S, d["messages"][j])
            for x in range(j, k): prec.add(x); spolu -= velkost(M[x])
            n += k - j
            if kam is None: kam = j
            else: spolu -= velkost(M[kam])
            M[kam] = suhrn(S); spolu += velkost(M[kam]); j = k
    if prec: M = [m for x, m in enumerate(M) if x == kam or x not in prec]
    return ({**d, "messages": M}, n) if n or pripom else (d, 0)
