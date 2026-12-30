// Ukazovatel modelu a udaje pre API v Open WebUI (zdroj: ~/basalt-rtx40/stav na serveri)
(() => {
  if (window.__modelStav) return; window.__modelStav = 1;
  const me = document.currentScript, base = new URL(me.src).origin, page = !!me.dataset.stranka;
  const host = document.createElement("div"), r = host.attachShadow({ mode: "open" });
  r.innerHTML = `<style>
  :host{all:initial;--bg:#fff;--fg:#171717;--mut:#5f5f5f;--ln:#dcdcdc;--box:#f4f4f4;font:14px/1.45 system-ui,sans-serif}
  :host(.d){--bg:#1e1e1e;--fg:#f0f0f0;--mut:#a8a8a8;--ln:#3a3a3a;--box:#2a2a2a}
  *{box-sizing:border-box}button{font:inherit;color:inherit;cursor:pointer}button:focus-visible{outline:2px solid #3b82f6;outline-offset:2px}
  #p{position:fixed;z-index:60;top:10px;left:50%;transform:translateX(-50%);display:flex;align-items:stretch;max-width:min(94vw,640px);border:1px solid var(--ln);border-radius:99px;background:var(--bg);color:var(--fg);font-size:13px;overflow:hidden}
  #p button{display:flex;gap:7px;align-items:center;background:none;border:0;padding:5px 11px;min-width:0;white-space:nowrap}#p button+button{border-left:1px solid var(--ln)}#p button:hover{background:var(--box)}#p button:focus-visible{outline-offset:-3px;border-radius:99px}#p button{flex:none}#p #a{flex:0 1 auto}
  #t{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.api{font-weight:600}
  .o{width:9px;height:9px;border-radius:50%;background:#9a9a9a;flex:none}.bezi{background:#16a34a}.nacitava{background:#eab308}.chyba{background:#dc2626}.zlta{background:#eab308}
  #m{position:fixed;z-index:9999;inset:0;background:#0008;display:none;justify-content:center;align-items:flex-start;padding:5vh 12px;overflow:auto}#m.x{display:flex}
  #c{width:100%;max-width:560px;background:var(--bg);color:var(--fg);border-radius:12px;padding:18px}
  h2{font-size:18px;margin:0;flex:1}h3{font-size:15px;margin:0;flex:1}.r{display:flex;gap:8px;align-items:center}
  section{border-top:1px solid var(--ln);margin-top:14px;padding-top:14px}.k{color:var(--mut);font-size:12.5px;margin:10px 0 3px}
  .v{display:flex;gap:6px;align-items:stretch}code{flex:1;min-width:0;font:13px/1.5 ui-monospace,monospace;background:var(--box);border-radius:6px;padding:6px 9px;overflow-wrap:anywhere;white-space:pre-wrap}
  .b{background:none;border:1px solid var(--ln);border-radius:6px;padding:4px 10px}.n{color:var(--mut);margin:8px 0 0}
  :host(.q) #a{display:none}.nacitava{animation:b 1s infinite alternate}@keyframes b{to{opacity:.3}}@media(prefers-reduced-motion:reduce){.nacitava{animation:none}}
  #w{position:fixed;z-index:61;top:84px;left:50%;transform:translateX(-50%);width:min(92vw,380px);padding:14px 16px;border:1px solid #d9a514;border-radius:12px;background:var(--bg);color:var(--fg);display:none;box-shadow:0 6px 24px #0004}#w.x{display:block}#w.h{border-color:#16a34a}
  #w b{display:block;font-size:16px}#w p{margin:4px 0 0;color:var(--mut)}#w i{display:block;height:6px;border-radius:3px;background:var(--box);margin-top:10px;overflow:hidden}#w i span{display:block;height:100%;width:0;background:#d9a514;transition:width 1s linear}#w.h i{display:none}:host(.s) #w{display:none}
  :host(.s) #p,:host(.s) #z{display:none}:host(.s) #m{display:flex;position:static;background:none}
  #nm{position:fixed;z-index:61;right:16px;bottom:16px;width:min(92vw,340px);padding:14px 16px;border:1px solid #16a34a;border-radius:12px;background:var(--bg);color:var(--fg);box-shadow:0 6px 24px #0004}#nm b{overflow-wrap:anywhere}#nm p{margin:4px 0 0;color:var(--mut)}:host(.s) #nm{display:none}
  .sl{border-top:1px solid var(--ln);margin-top:14px;padding-top:14px}.sl b{display:block;overflow-wrap:anywhere}.sl p{margin:4px 0 0;color:var(--mut)}.sl .er{color:#c02626}:host(.d) .sl .er{color:#ff9d95}.sl progress{display:block;width:100%;height:10px;margin-top:9px}#p button[hidden]{display:none}
  .sw{width:44px;height:26px;border-radius:99px;border:0;background:#8a8a8a;padding:3px;flex:none}.sw::after{content:"";display:block;width:20px;height:20px;border-radius:50%;background:#fff;transition:transform .15s}.sw[aria-checked=true]{background:#16a34a}.sw[aria-checked=true]::after{transform:translateX(18px)}button:disabled{opacity:.55;cursor:default}
  progress{flex:1;height:8px;accent-color:#16a34a}#pri.nad{outline:2px dashed #16a34a;outline-offset:4px;border-radius:6px}select,textarea,#li,#exu,#exk{width:100%;min-width:0;font:inherit;color:inherit;background:var(--box);border:1px solid var(--ln);border-radius:6px;padding:7px 9px}textarea{min-height:84px;resize:vertical}label{display:block}
  pre{margin:8px 0 0;max-height:42vh;overflow:auto;font:12px/1.5 ui-monospace,monospace;background:var(--box);border-radius:6px;padding:9px;white-space:pre-wrap;overflow-wrap:anywhere}pre .ad{color:#15803d}pre .de{color:#c02626}:host(.d) pre .ad{color:#6ee787}:host(.d) pre .de{color:#ff9d95}
  .b.hl{background:#16a34a;border-color:#16a34a;color:#fff;font-weight:600}#st{align-items:flex-start}#st .o{margin-top:6px}#st p{margin:0}.er{color:#c02626}:host(.d) .er{color:#ff9d95}.sir{max-width:760px!important}[hidden]{display:none!important}
  :host(.na) #p button{cursor:not-allowed}
  @media(max-width:900px){#p{top:44px}#p button{padding:3px 7px;gap:5px}}</style>
  <div id="p" role="group" aria-label="Model a nástroje"><button id="a" aria-haspopup="dialog"><span class="o"></span><span id="t">Zisťujem model…</span></button><button id="s" aria-haspopup="dialog"><span class="o"></span>Server</button><button id="h" aria-haspopup="dialog"><span class="o"></span>Hermes</button><button id="e" aria-haspopup="dialog"><span class="o"></span>REA</button><button id="f" aria-haspopup="dialog" hidden><span class="o"></span><span id="ft"></span></button><button id="tm" aria-haspopup="dialog" title="Terminál Qwen4 nad políčkom na správu"><span class="o"></span>Terminál</button><button id="i" class="api" aria-haspopup="dialog">API</button></div>
  <div id="w" role="status"><b></b><p></p><i><span></span></i></div>
  <div id="nm" role="status" hidden><b></b><p>Obnov zoznam a môžeš ho vybrať.</p><div class="r" style="margin-top:10px"><button class="b hl" id="nmo">Obnoviť zoznam</button><button class="b" id="nmz">Neskôr</button></div></div>
  <div id="m"><div id="c" role="dialog" aria-modal="true" aria-label="Modely a API"></div></div>`;
  const $ = s => r.querySelector(s), esc = s => String(s ?? "").replace(/[&<>"]/g, c => `&#${c.charCodeAt(0)};`);
  let d = null, kluc = null, vidno = false, sprava = "", treba = false, robi = false, overene = false, externe = null;
  const token = () => { try { return localStorage.token || ""; } catch { return ""; } };
  const riadok = (n, v, kopia = v) => `<div class="k">${esc(n)}</div><div class="v"><code>${esc(v)}</code><button class="b" data-k="${esc(kopia)}">Kopírovať</button></div>`;
  const hlavicka = `<div class="r"><h2>Modely a API</h2><button class="b" id="z">Zavrieť</button></div>`;
  function kresli() {
    const p = d?.prepinac, nic = !!d && !p.pripaja && !p.pripojeny && !p.chyba && !treba;
    $("#a .o").className = "o " + (!d ? "chyba" : treba ? "nacitava" : p.pripaja ? "nacitava" : p.pripojeny ? "bezi" : p.chyba ? "chyba" : "");
    $("#t").textContent = !d ? "Stav modelu nedostupný" : treba ? (robi ? "Zapínam…" : "Zapnúť prepínač modelov") : p.pripaja ? "Pripája sa: " + p.pripaja : p.pripojeny ? "Pripojený: " + p.pripojeny : p.chyba ? "Model sa nepripojil" : "";
    host.classList.toggle("q", nic); lampy(); lampaStah(); noveModely();
    if (!$("#m").classList.contains("x") && !page) return;
    if (okno === "stah") return kresliStah();
    if (okno !== "api") return kresliPanel();
    if (!d) { $("#c").innerHTML = hlavicka + `<p class="n">Server so stavom neodpovedá.</p>`; return; }
    const stav = m => m === p.pripaja ? ["nacitava", "pripája sa"] : m === p.pripojeny ? ["bezi", "pripojený"] : p.neidu?.[m] ? ["", "nezmestí sa na kartu"] : ["", ""];
    $("#c").innerHTML = hlavicka + (d.karta ? `<p class="n">Karta: ${(d.karta.pouzite / 1024).toFixed(1)} z ${(d.karta.spolu / 1024).toFixed(1)} GB obsadených</p>` : "") + (p.chyba ? `<p class="n" role="alert">${esc(p.chyba)}</p>` : "") + (sprava ? `<p class="n" role="status">${esc(sprava)}</p>` : "") +
      `<section><h3>Pripojenie na iný portál</h3><p class="n">Jedna adresa pre všetky modely, typ API: OpenAI. Model sa prepne podľa názvu v požiadavke.</p>` +
      p.urls.map(u => riadok("Adresa – " + u.kde, u.url)).join("") +
      (kluc ? `<div class="k">API kľúč</div><div class="v"><code>${vidno ? esc(kluc) : "••••••••••••••••"}</code><button class="b" id="u">${vidno ? "Skryť" : "Ukázať"}</button><button class="b" data-k="${esc(kluc)}">Kopírovať</button></div>` : `<p class="n">API kľúč sa zobrazí len správcovi prihlásenému v Open WebUI.</p>`) + `</section>` +
      `<section><h3>Názvy modelov</h3>` + p.modely.map(m => `<div class="v" style="margin-top:6px"><code><span class="o ${stav(m)[0]}" style="display:${stav(m)[0] ? "inline-block" : "none"}"></span> ${esc(m)}${stav(m)[1] ? " – " + stav(m)[1] : ""}</code><button class="b" data-k="${esc(m)}">Kopírovať</button></div>`).join("") + `<p class="n">Nový model stiahnutý na server sa tu objaví sám.</p></section>` + (Object.keys(p.neidu || {}).length ? `<section><h3>Nedajú sa spustiť</h3>` + Object.entries(p.neidu).map(([m, t]) => `<p class="n" style="overflow-wrap:anywhere"><b>${esc(m)}</b><br>${esc(t)}</p>`).join("") + `</section>` : "") + externeHtml() + `<p class="n">Adresy fungujú len v tvojej sieti, nie z internetu.</p>`;
    if (page && d.stahovania?.length) $("#c .r").insertAdjacentHTML("afterend", `<section><h3>Sťahovanie na server</h3>${stahovania()}</section>`);
  }
  // ---------------------------------------------------------------- stahovanie modelov na server
  const gb = n => (n / 1e9).toFixed(1).replace(".", ","), perc = s => s.stav === "stahuje" && s.bytes < s.spolu ? Math.min(99, Math.floor(100 * s.bytes / s.spolu)) : Math.round(100 * s.bytes / s.spolu);
  const dlzka = s => s < 90 ? "asi minútu" : s < 3600 ? `asi ${Math.round(s / 60)} min` : `asi ${Math.floor(Math.round(s / 60) / 60)} h ${Math.round(s / 60) % 60} min`;
  function stavStah(s) {
    const z = `${gb(s.bytes)} z ${gb(s.spolu)} GB (${perc(s)} %)`;
    if (s.stav === "stahuje") return [z + (s.rychlost ? `, ${(s.rychlost / 1e6).toFixed(1).replace(".", ",")} MB/s` : ""), s.zostava ? `Zostáva ${dlzka(s.zostava)}, hotovo ${new Date(Date.now() + s.zostava * 1000).toLocaleString("sk", { ...(s.zostava > 43200 ? { day: "numeric", month: "numeric" } : {}), hour: "2-digit", minute: "2-digit" })}` : "Zisťujem rýchlosť…"];
    if (s.stav === "kontrola") return ["Stiahnuté, kontrolujem, či je súbor celý", `${gb(s.spolu)} GB`];
    if (s.stav === "stoji") return [z, "Zastavilo sa, 10 minút nič nepribudlo"];
    if (s.stav === "chyba") return [z, "Sťahovanie skončilo chybou"];
    if (s.stav === "caka") return ["Čaká v poradí", `${gb(s.spolu)} GB`];
    return ["Stiahnuté a skontrolované", `${gb(s.spolu)} GB`];
  }
  const stahovania = () => (d?.stahovania || []).map(s => { const [a, b] = stavStah(s); return `<div class="sl"><b>${esc(s.nazov)}</b>${s.stav === "stahuje" || s.stav === "stoji" ? `<progress max="100" value="${perc(s)}" aria-label="${esc(s.nazov)}"></progress>` : ""}<p>${esc(a)}</p><p${s.stav === "chyba" || s.stav === "stoji" ? ' class="er"' : ""}>${esc(b)}</p></div>`; }).join("");
  let zname = null;   // modely, ktore stranka pozna od nacitania; novy model na serveri = ponuka obnovit zoznam
  function noveModely() {
    const l = d?.prepinac.modely; if (page || treba || !l) return; if (!zname) { zname = new Set(l); return; }
    const n = l.filter(m => !zname.has(m)); if (!n.length) return; n.forEach(m => zname.add(m));
    $("#nm b").textContent = (n.length > 1 ? "Nové modely: " : "Nový model: ") + n.join(", "); $("#nm p").textContent = "Obnov zoznam a môžeš ho vybrať."; $("#nmo").hidden = false; $("#nmz").textContent = "Neskôr"; $("#nm").hidden = false;
  }
  function lampaStah() {
    const z = d?.stahovania || [], b = z.find(s => s.stav === "stahuje"), k = z.find(s => s.stav === "kontrola"), e = z.find(s => s.stav === "chyba" || s.stav === "stoji"), c = z.find(s => s.stav === "caka");
    $("#f").hidden = !z.length; if (!z.length) return;
    $("#f .o").className = "o " + (e ? "chyba" : b || k ? "nacitava" : c ? "" : "bezi");
    const t = b ? `↓ ${perc(b)} %` : k ? "↓ kontrola" : e ? "↓ chyba" : c ? "↓ čaká" : "↓ hotovo", n = b || k || e || c || z[0], p = `Sťahovanie: ${n.nazov}, ${stavStah(n).join(", ")}`;
    if ($("#ft").textContent !== t) $("#ft").textContent = t; $("#f").title = p; $("#f").setAttribute("aria-label", p);
  }
  function kresliStah() {
    if (!$("#ss")) { $("#c").setAttribute("aria-label", "Sťahovanie na server"); $("#c").innerHTML = `<div class="r"><h2>Sťahovanie na server</h2><button class="b" id="z">Zavrieť</button></div><div id="ss"></div>`; }
    const h = !d ? `<p class="n">Server so stavom neodpovedá.</p>` : stahovania() || `<p class="n">Nič sa nesťahuje.</p>`;
    if ($("#ss").dataset.h !== h) { $("#ss").dataset.h = h; $("#ss").innerHTML = h; }
  }
  // ---------------------------------------------------------------- Hermes a REA
  const Q = "Qwen4-35B-A3B";
  const jeQ = m => m === Q || m === "qwen4-server" || String(m || "").startsWith("Qwen4-35B-A3B");
  let okno = "api", odkial = null, x = null, xchyba = "", robim = "", rozdiel = null, hlaska = "", zle = false;
  const cas = s => s < 60 ? `${Math.round(s)} s` : `${Math.floor(s / 60)} min ${Math.round(s % 60)} s`;
  function svetlo(k) {   // [farba, text] pre Hermes a REA
    const v = d?.[k], q = d?.prepinac.pripojeny === Q; if (!d) return ["chyba", "Server neodpovedá"]; if (!v) return ["", "Nedostupné"];
    if (k === "server") return !v.sluzba ? ["chyba", "Služba na serveri nebeží"] : !v.zapnuty ? ["", "Vypnutý, Qwen4 na server nemá prístup"] : v.pracuje ? ["nacitava", "Qwen4 práve pracuje na serveri"] : q ? ["bezi", "Zapnutý, Qwen4 smie pracovať v tvojich projektoch"] : ["chyba", "Zapnutý, ale nie je pripojený " + Q];
    if (k === "hermes") return v.pracuje ? ["nacitava", "Pracuje na úlohe"] : !v.zapnuty ? ["", "Vypnutý"] : q ? ["bezi", "Aktívny, pripojený na " + Q] : ["chyba", "Zapnutý, ale nie je pripojený " + Q];
    return !v.sluzba ? ["chyba", "Služba REA na serveri nebeží"] : !v.zapnuta ? ["", "Vypnutá, Qwen4 ju nepoužíva"] : !v.kluc ? ["chyba", "Chýba kľúč REA"] : v.pracuje ? ["nacitava", "Práve analyzuje"] : q ? ["bezi", "Aktívna, pripojená na " + Q] : ["chyba", "Zapnutá, ale nie je pripojený " + Q];
  }
  function lampy() { for (const [id, k, m] of [["#s", "server", "Server"], ["#h", "hermes", "Hermes"], ["#e", "rea", "REA"]]) { const [f, t] = svetlo(k); $(id + " .o").className = "o " + f; $(id).title = `${m}: ${t}`; $(id).setAttribute("aria-label", `${m}: ${t}`); } }
  async function volaj(p, telo) {
    const o = await fetch(base + p, { method: telo ? "POST" : "GET", headers: wh(), credentials: "include", ...(telo ? { body: JSON.stringify(telo) } : {}) }).catch(() => { throw Error("Server neodpovedá"); });
    const j = await o.json().catch(() => ({})); if (!o.ok) throw Error(j.chyba || "Chyba " + o.status); return j;
  }
  function kostra() {   // pevna cast panela, aby sa pri obnovovani nestratil rozpisany text
    const H = okno === "hermes", V = okno === "server", M = V ? "Server" : H ? "Hermes" : "REA";
    $("#c").setAttribute("aria-label", M);
    $("#c").innerHTML = `<div class="r"><h2>${M}</h2><button class="b" id="z">Zavrieť</button></div>
      <section class="r" id="st"><span class="o"></span><div style="flex:1"><p id="s1"></p><p class="n" id="s2" style="margin-top:2px"></p></div><button class="sw" id="sw" role="switch" aria-checked="false" aria-label="${M} zapnúť alebo vypnúť"></button></section><p id="hl" class="n" role="status" hidden></p>` + (V ? `
      <section><h3>Čo tým povolíš</h3><p class="n">Qwen4 smie v týchto projektoch čítať a meniť súbory a spúšťať príkazy. Platí to vo všetkých rozhovoroch, kým to nevypneš. Zmeny robí priamo v origináli, vrátiš ich vetou „vráť poslednú úpravu“.</p><pre id="sp"></pre><p class="n">K iným projektom, heslám a internetu sa nedostane. Aplikácie nenasadzuje.</p></section>
      <section><h3>Posledná činnosť</h3><pre id="sc" tabindex="0"></pre></section>` : H ? `
      <section id="nova"><label class="k" for="pr" style="margin-top:0">Projekt</label><select id="pr"></select><label class="k" for="ul">Čo má urobiť</label><textarea id="ul" maxlength="20000"></textarea><div class="r" style="margin-top:8px"><button class="b hl" id="go">Zadať úlohu</button><button class="b" id="zm">Ukázať zmeny</button></div><p class="n">Pracuje v kópii projektu. Originál sa zmení, až keď zmeny prijmeš.</p></section>
      <section id="roz" hidden><div class="r"><h3 id="rn"></h3></div><pre id="rt" tabindex="0"></pre><div class="r" style="margin-top:8px"><button class="b hl" id="ano">Prijať do originálu</button><button class="b" id="nie">Zahodiť zmeny</button></div></section>
      <section id="vy" hidden><div class="r"><h3 id="vn"></h3><button class="b" id="stp">Zastaviť</button></div><pre id="vt" tabindex="0"></pre></section>` : `
      <section><h3>Ako ju použiť</h3><p class="n">Vyber model ${Q} a napíš napríklad: „Pomocou REA zisti, čo je v súbore firmware.zip.“</p><p class="n">REA číta a rozoberá súbory. Vie rozbaliť firmvér a cez Ghidru prečítať programy, aj z routerov. Programy nespúšťa a zariadenia neovláda. Vypnutie platí len pre Qwen4, služba na serveri beží ďalej.</p></section>
      <section id="pri"><h3>Pridať súbor</h3><input type="file" id="fi" multiple hidden><div class="r" style="margin-top:8px"><button class="b hl" id="fb">Vybrať súbor</button><span class="n" style="margin:0">alebo ho sem pretiahni</span></div>
      <label class="k" for="li">Link, ktorý si server stiahne sám</label><div class="v"><input id="li" type="url" placeholder="https://" autocomplete="off"><button class="b" id="lb">Stiahnuť</button></div><div id="pp" hidden><p class="n" id="pt" role="status"></p><div class="r"><progress id="pg" max="100"></progress><button class="b" id="px">Zrušiť</button></div></div></section>
      <section><h3>Súbory na rozbor</h3><p class="n">Priečinok na serveri: ~/projekty/REA</p><pre id="sb"></pre></section>`);
  }
  const text = (s, t) => { const e = $(s); if (e && e.textContent !== t) e.textContent = t; };
  function kresliPanel() {
    if (!$("#sw")) kostra();
    const H = okno === "hermes", [f, t] = svetlo(okno), V = okno === "server", on = V ? d?.server?.zapnuty : H ? d?.hermes?.zapnuty : d?.rea?.zapnuta;
    $("#st .o").className = "o " + f; text("#s1", t); $("#sw").setAttribute("aria-checked", String(!!on)); $("#sw").disabled = !!robim || !x;
    text("#s2", xchyba || (H || V ? "" : x && !x.kluc ? "Najprv na serveri raz spusti: sudo bash ~/basalt-rtx40/stav/pripoj-rea.sh" : x?.posledny ? `Naposledy použitý nástroj: ${x.posledny.nastroj}` : "")); 
    $("#hl").hidden = !(robim || hlaska); $("#hl").className = "n" + (zle && !robim ? " er" : ""); text("#hl", robim || hlaska);
    if (!x) return;
    if (V) {
      text("#sp", x.projekty.map(p => p.nazov + (p.zapis ? "" : "  (len čítanie)")).join("\n") + "\n+ nové programy, ktoré vytvorí");
      return text("#sc", x.cinnost.length ? x.cinnost.map(c => `${new Date(c.cas.replace(" ", "T") + "Z").toLocaleString("sk", { day: "numeric", month: "numeric", hour: "2-digit", minute: "2-digit" })}  ${({ write_file: "zápis", edit_file: "úprava", run_command: "príkaz", undo_last_change: "vrátenie", read_file: "čítanie", search: "hľadanie", list_files: "zoznam súborov", list_projects: "zoznam projektov", create_project: "nový projekt", show_changes: "zoznam zmien", server_status: "stav servera", save_note: "zápisok", read_notes: "čítanie zápiskov" })[c.nastroj] || c.nastroj}  ${c.projekt}  ${c.co}${c.chyba ? "  (nepodarilo sa)" : ""}`).join("\n") : "Zatiaľ nič.");
    }
    if (!H) {
      const s = x.stahuje, bz = s?.stav === "bezi", mb = n => (n / 1e6).toFixed(1) + " MB", P = nahrava || (bz && { t: `Sťahujem ${s.nazov}: ${mb(s.bytes)}${s.spolu ? " z " + mb(s.spolu) : ""}`, v: s.spolu ? 100 * s.bytes / s.spolu : null });
      $("#pp").hidden = !P; $("#fb").disabled = !!nahrava; $("#lb").disabled = bz || !!robim;
      if (P) { text("#pt", P.t); P.v == null ? $("#pg").removeAttribute("value") : ($("#pg").value = P.v); }
      if (stahujem && s && !bz) { stahujem = false; zle = s.stav === "chyba"; hlaska = zle ? s.chyba : `Súbor ${s.nazov} je na serveri.` + (s.stranka ? " Link však viedol na webovú stránku, nie priamo na súbor." : ""); $("#hl").hidden = false; $("#hl").className = "n" + (zle ? " er" : ""); text("#hl", hlaska); }
      if (bz) stahujem = true;
      text("#sb", x.subory.length ? x.subory.map(s => `${s.path.replace("/opt/ai/rea/targets/", "")}  (${s.bytes > 1e6 ? (s.bytes / 1e6).toFixed(1) + " MB" : Math.ceil(s.bytes / 1e3) + " kB"})`).join("\n") + (x.rozbalene.length ? "\n\nRozbalené:\n" + x.rozbalene.map(s => s.replace("/opt/ai/rea/targets/", "") + "/").join("\n") : "") : "Priečinok je prázdny."); return; }
    const b = x.bezi, pr = $("#pr"), m = x.projekty.map(p => p.nazov).join("\n");
    if (pr.dataset.m !== m) { const v = pr.value; pr.innerHTML = x.projekty.map(p => `<option>${esc(p.nazov)}</option>`).join(""); pr.dataset.m = m; if (v) pr.value = v; else if (x.posledna) pr.value = x.posledna.projekt; if (!pr.value) pr.selectedIndex = 0; }
    $("#go").disabled = !!robim || !!b || !on; $("#zm").disabled = !!robim || !!b || !x.projekty.find(p => p.nazov === pr.value)?.kopia;
    $("#roz").hidden = !rozdiel; $("#c").classList.toggle("sir", !!rozdiel);
    if (rozdiel) { text("#rn", "Zmeny v projekte " + rozdiel.projekt); $("#ano").disabled = $("#nie").disabled = !!robim || !!b; $("#ano").hidden = rozdiel.skratene;
      if ($("#rt").dataset.z !== rozdiel.zmeny) { $("#rt").dataset.z = rozdiel.zmeny; $("#rt").innerHTML = rozdiel.text.split("\n").map(l => /^\+(?!\+\+)/.test(l) ? `<span class="ad">${esc(l)}</span>` : /^-(?!--)/.test(l) ? `<span class="de">${esc(l)}</span>` : esc(l)).join("\n") + (rozdiel.skratene ? "\n\nZmeny sú príliš dlhé, prijmi ich v termináli." : ""); } }
    const l = x.posledna; $("#vy").hidden = !(b || l || x.vystup); $("#stp").hidden = !b; $("#stp").disabled = !!robim;
    text("#vn", b ? `Pracuje: ${b.projekt}, ${cas(b.sekund)}` : l ? `Posledná úloha: ${l.projekt}, ` + (l.rc === 0 ? "hotová za " : l.rc === 143 ? "zastavená po " : "skončila chybou po ") + cas(l.trvalo) : "Výstup");
    const vt = $("#vt"), dole = vt.scrollTop + vt.clientHeight > vt.scrollHeight - 30, prazdne = !vt.textContent; text("#vt", x.vystup || "Zatiaľ bez výstupu"); if (dole || prazdne) vt.scrollTop = vt.scrollHeight;
  }
  async function obnovPanel() {
    const o = okno; if (o === "api") return; if (o === "stah") return nacitaj();
    try { const [a, b] = await Promise.all([fetch(base + "/stav", { signal: AbortSignal.timeout(12000) }).then(q => q.json()).catch(() => null), volaj(`/${o}/stav`)]); if (o !== okno) return; d = a; x = b; xchyba = ""; }
    catch (e) { if (o !== okno) return; xchyba = e.message === "len pre správcu" ? "Ovládať ho môže len správca prihlásený v Open WebUI." : e.message; }
    if ($("#m").classList.contains("x")) kresli();
  }
  async function sprav(popis, f) { if (robim) return; robim = popis; hlaska = ""; zle = false; kresli(); try { hlaska = (await f()) || ""; } catch (e) { hlaska = e.message; zle = true; } robim = ""; await obnovPanel(); }
  if (!page) {   // kym je Server zapnuty, Qwen4 dostane nastroje na pracu v projektoch v kazdom rozhovore
    const povodny = window.fetch;
    window.fetch = function (u, o) {
      try {
        if (d?.server?.zapnuty && typeof o?.body === "string" && String(u?.url ?? u).split("?")[0].endsWith("/api/chat/completions")) {
          const b = JSON.parse(o.body);
          if (jeQ(b.model) && !b.tool_ids?.includes("server:most")) o = { ...o, body: JSON.stringify({ ...b, tool_ids: [...(b.tool_ids || []), "server:most"], params: { ...(b.params || {}), function_calling: "native" } }) };
        }
      } catch {}
      return povodny.call(this, u, o);
    };
  }
  async function napojServer() {   // pripoji nastroje v Open WebUI, zaroven obnovi ich zoznam
    const j = async (p, t) => { const o = await fetch(p, { headers: wh(), ...(t ? { method: "POST", body: JSON.stringify(t) } : {}) }); if (!o.ok) throw Error("Open WebUI odmietlo nastavenie (" + o.status + ")"); return o.json(); };
    const k = await volaj("/server/kluc"), c = (await j("/api/v1/configs/tool_servers")).TOOL_SERVER_CONNECTIONS || [];
    await j("/api/v1/configs/tool_servers", { TOOL_SERVER_CONNECTIONS: [...c.filter(y => y.info?.id !== "most"), { url: k.url, path: "openapi.json", type: "openapi", auth_type: "bearer", headers: null, key: k.kluc, config: { enable: true, function_name_filter_list: "", access_grants: [{ principal_type: "user", principal_id: "*", permission: "read" }] }, info: { id: "most", name: "Server", description: "Práca v projektoch na serveri" } }] });
  }
  if (!page) {   // kym je REA zapnuta, prida sa jej nastroj ku kazdej sprave pre Qwen4
    const povodny = window.fetch;
    window.fetch = function (u, o) {
      try {
        if (d?.rea?.zapnuta && (!ja || ja.role === "admin") && typeof o?.body === "string" && String(u?.url ?? u).split("?")[0].endsWith("/api/chat/completions")) {
          const b = JSON.parse(o.body);
          if (jeQ(b.model) && !b.tool_ids?.includes("server:rea")) o = { ...o, body: JSON.stringify({ ...b, tool_ids: [...(b.tool_ids || []), "server:rea"], params: { ...(b.params || {}), function_calling: "native" } }) };
        }
      } catch {}
      return povodny.call(this, u, o);
    };
  }
  async function napojRea() {   // pripoji nastroj REA v Open WebUI
    const j = async (p, t) => { const o = await fetch(p, { headers: wh(), ...(t ? { method: "POST", body: JSON.stringify(t) } : {}) }); if (!o.ok) throw Error("Open WebUI odmietlo nastavenie (" + o.status + ")"); return o.json(); };
      await vezmiKluc(); if (!kluc) throw Error("Kľúč k serveru dostane len správca");
      const c = (await j("/api/v1/configs/tool_servers")).TOOL_SERVER_CONNECTIONS || [], n = { url: "http://127.0.0.1:18093/rea", path: "openapi.json", type: "openapi", auth_type: "bearer", headers: null, key: kluc, config: { enable: true, function_name_filter_list: "", access_grants: [] }, info: { id: "rea", name: "REA", description: "Rozbor súborov a programov na serveri" } };
      await j("/api/v1/configs/tool_servers", { TOOL_SERVER_CONNECTIONS: [...c.filter(y => y.info?.id !== "rea"), n] });
  }
  function prepniNastroj() {
    const o = okno, on = $("#sw").getAttribute("aria-checked") !== "true", m = o === "server" ? "prístup na server" : o === "hermes" ? "Hermesa" : "REA";
    if (o === "hermes" && !on && x?.bezi && !confirm("Hermes práve pracuje. Vypnutím sa úloha zastaví. Vypnúť?")) return;
    sprav((on ? "Zapínam " : "Vypínam ") + m + "…", async () => {
      if (o === "server") {
        if (on) await napojServer();
        await volaj("/server/prepni", { zapnut: on }); return on ? "Hotovo. Píš modelu " + Q + ", napríklad: „vytvor projekt test“" : "Qwen4 už na server nemá prístup.";
      }
      if (o === "hermes") { await volaj("/hermes/prepni", { zapnut: on }); return ""; }
      if (on) { await volaj("/rea/prepni", { zapnut: true }); try { await napojRea(); } catch (e) { await volaj("/rea/prepni", { zapnut: false }); throw e; } return "REA je zapnutá, môžeš písať modelu " + Q + "."; }
      await volaj("/rea/prepni", { zapnut: false }); return "REA je vypnutá.";
    });
  }
  function otvor(k, b) { okno = k; odkial = b; x = null; xchyba = hlaska = ""; zle = false; rozdiel = null; $("#c").classList.remove("sir"); $("#c").innerHTML = ""; $("#c").setAttribute("aria-label", "Modely a API"); $("#m").classList.add("x"); kresli(); k === "api" ? (vezmiKluc(), nacitajExterne().then(() => { if (okno === "api") kresli(); })) : obnovPanel(); $("#z")?.focus(); }
  let nahrava = null, stahujem = false, xhr = null;
  async function nahraj(subory) {
    if (nahrava || !subory.length) return; const hot = [], chy = [];
    for (const f of subory) {
      nahrava = { t: `Nahrávam ${f.name}`, v: 0 }; hlaska = ""; kresli();
      try {
        if (f.size > 4 * 2 ** 30) throw Error("je väčší ako 4 GB");
        hot.push(await new Promise((ok, nie) => {
          xhr = new XMLHttpRequest(); xhr.open("POST", base + "/rea/nahraj"); xhr.withCredentials = true; if (token()) xhr.setRequestHeader("Authorization", "Bearer " + token());
          xhr.setRequestHeader("Content-Type", "application/octet-stream"); xhr.setRequestHeader("X-Nazov", encodeURIComponent(f.name));
          xhr.upload.onprogress = e => { nahrava = { t: `Nahrávam ${f.name}: ${(e.loaded / 1e6).toFixed(1)} z ${(e.total / 1e6).toFixed(1)} MB`, v: 100 * e.loaded / e.total }; if (okno === "rea" && $("#m").classList.contains("x")) kresli(); };
          xhr.onload = () => { let j = {}; try { j = JSON.parse(xhr.responseText); } catch {} xhr.status === 200 ? ok(j.nazov) : nie(Error(j.chyba || "chyba " + xhr.status)); };
          xhr.onerror = () => nie(Error("prenos sa prerušil (priečinok sa nahrať nedá)")); xhr.onabort = () => nie(Error("nahrávanie je zrušené")); xhr.send(f);
        }));
      } catch (e) { chy.push(`${f.name}: ${e.message}`); if (e.message.includes("zrušené")) break; }
    }
    nahrava = xhr = null; zle = !!chy.length; hlaska = [hot.length ? "Na serveri: " + hot.join(", ") + "." : "", chy.length ? "Nepodarilo sa: " + chy.join("; ") + "." : ""].filter(Boolean).join(" "); await obnovPanel();
  }
  const ukazZmeny = n => sprav("Čítam zmeny…", async () => { const o = await volaj("/hermes/rozdiel", { projekt: n }); rozdiel = o.zmeny ? { ...o, projekt: n } : null; return o.zmeny ? "" : "V projekte " + n + " nie sú žiadne zmeny."; });
  const akcie = {
    fb: () => $("#fi").click(), px: () => xhr ? xhr.abort() : volaj("/rea/zrus", {}).catch(() => {}),
    lb: () => { const u = $("#li").value.trim(); if (!/^https?:\/\/./i.test(u)) { hlaska = "Zadaj celý link, ktorý sa začína http:// alebo https://"; zle = true; kresli(); return $("#li").focus(); } sprav("Otváram link…", async () => { await volaj("/rea/stiahni", { link: u }); stahujem = true; $("#li").value = ""; return ""; }); },
    sw: prepniNastroj, zm: () => ukazZmeny($("#pr").value),
    go: () => { const n = $("#pr").value, u = $("#ul").value.trim(); if (!u) { hlaska = "Napíš, čo má Hermes urobiť."; zle = true; kresli(); return $("#ul").focus(); } sprav("Zadávam úlohu…", async () => { await volaj("/hermes/uloha", { projekt: n, uloha: u }); rozdiel = null; $("#ul").value = ""; return "Hermes začal. Panel môžeš zavrieť, pracuje ďalej."; }); },
    stp: () => sprav("Zastavujem…", async () => { await volaj("/hermes/zastav", {}); return "Úloha je zastavená. Rozrobené zmeny ostali v kópii."; }),
    ano: () => sprav("Prenášam do originálu…", async () => { const o = await volaj("/hermes/prijmi", { projekt: rozdiel.projekt, zmeny: rozdiel.zmeny }); rozdiel = null; return o.sprava; }),
    nie: () => { if (confirm("Zahodiť zmeny v kópii projektu " + rozdiel.projekt + "?")) sprav("Zahadzujem…", async () => { const o = await volaj("/hermes/zahod", { projekt: rozdiel.projekt }); rozdiel = null; return o.sprava; }); },
  };
  // ---------------------------------------------------------------- kto je prihlaseny: na prihlasovacej stranke lista svieti, ale nic neotvori; bezny ucet nevidi spravcovske tlacidla
  let ja = null, cestaJa = "";
  const neprihlaseny = () => location.pathname.startsWith("/auth");
  function rolaUI() { const adm = true; for (const id of ["#s", "#h", "#e", "#i"]) { const e = $(id); if (e) e.hidden = !adm; } host.classList.toggle("na", !page && neprihlaseny()); }
  async function ktoSom() {
    if (page) return; cestaJa = location.pathname;
    if (neprihlaseny()) { ja = null; return rolaUI(); }
    try { const o = await fetch("/api/v1/auths/", { headers: wh(), credentials: "include" }); ja = o.ok ? await o.json() : null; } catch { ja = null; }
    rolaUI();
  }
  if (!page) { setInterval(() => { if (location.pathname !== cestaJa) ktoSom(); else rolaUI(); }, 1000); setInterval(ktoSom, 60000); }
  // ---------------------------------------------------------------- terminal Qwen4 pevne nad polickom na spravu
  const DOCK = { on: (() => { try { return localStorage.qwenTerminal === "1"; } catch { return false; } })(), el: null, sr: null, text: null, err: "", siet: null, min: false, admin: false, projekty: null };
  function lampaTm() { const o = $("#tm .o"); if (o) o.className = "o " + (DOCK.on ? (DOCK.siet?.zap ? "bezi" : "zlta") : ""); }
  function dockStav(on) { DOCK.on = on; try { localStorage.qwenTerminal = on ? "1" : "0"; } catch {} dockUmiestni(); if (on) dockObnov(); lampaTm(); }
  function dockVytvor() {
    const el = document.createElement("div"); el.id = "qwen-terminal-dock"; const sr = el.attachShadow({ mode: "open" });
    sr.innerHTML = `<style>
      :host{all:initial;display:block;font:13px/1.45 system-ui,sans-serif;--bg:#fff;--fg:#171717;--mut:#5f5f5f;--ln:#dcdcdc;--box:#f4f4f4;margin:0 0 6px}
      :host(.d){--bg:#1e1e1e;--fg:#f0f0f0;--mut:#a8a8a8;--ln:#3a3a3a;--box:#262626}
      .w{border:1px solid var(--ln);border-radius:14px;background:var(--bg);color:var(--fg);overflow:hidden}
      .h{display:flex;align-items:center;gap:8px;padding:5px 10px;border-bottom:1px solid var(--ln)}
      .h b{font-size:13px}.h .n{color:var(--mut);font-size:12px;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
      .o{width:9px;height:9px;border-radius:50%;background:#9a9a9a;flex:none}.bezi{background:#16a34a}.nacitava{background:#eab308}.chyba{background:#dc2626}.zlta{background:#eab308}
      button{font:inherit;color:inherit;cursor:pointer;background:none;border:1px solid var(--ln);border-radius:6px;padding:1px 8px}
      .sw{width:38px;height:22px;border-radius:99px;border:0;background:#8a8a8a;padding:3px;flex:none}.sw::after{content:"";display:block;width:16px;height:16px;border-radius:50%;background:#fff;transition:transform .15s}.sw[aria-checked=true]{background:#dc2626}.sw[aria-checked=true]::after{transform:translateX(16px)}.sw:disabled{opacity:.5;cursor:default}
      label{display:flex;align-items:center;gap:6px;font-size:12px;color:var(--mut)}
      pre{margin:0;height:170px;overflow:auto;font:12px/1.5 ui-monospace,monospace;background:var(--box);padding:8px 10px;white-space:pre-wrap;overflow-wrap:anywhere}
      .min pre{display:none}.min .h{border-bottom:0}.ci{display:flex;gap:6px;padding:6px 8px;border-top:1px solid var(--ln)}.ci select{font:12px ui-monospace,monospace;background:var(--box);color:inherit;border:1px solid var(--ln);border-radius:6px;padding:4px 6px;max-width:42%}.ci input{flex:1;min-width:0;font:12px ui-monospace,monospace;background:var(--box);border:1px solid var(--ln);border-radius:6px;padding:5px 8px;color:inherit}.ci button{padding:1px 10px}.min .ci{display:none}[hidden]{display:none}
    </style><div class="w"><div class="h"><span class="o"></span><b>Terminál Qwen4</b><span class="n" id="n"></span><label>Sieť<button class="sw" id="sw" role="switch" aria-checked="false" aria-label="Sieť pre príkazy zapnúť alebo vypnúť"></button></label><button id="mn" title="Zbaliť alebo rozbaliť">–</button><button id="x" title="Skryť terminál">✕</button></div><pre id="p" tabindex="0"></pre><div class="ci" id="cir"><select id="cp" hidden title="Projekt"></select><input id="ci" placeholder="napíš príkaz a stlač Enter" autocomplete="off" spellcheck="false"><button id="cg" title="Spustiť">▶</button></div></div>`;
    sr.addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; e.preventDefault(); e.stopPropagation();
      if (b.id === "x") dockStav(false);
      else if (b.id === "mn") { DOCK.min = !DOCK.min; dockKresli(); }
      else if (b.id === "sw") { const on = b.getAttribute("aria-checked") !== "true"; b.disabled = true; volaj("/server/mojasiet", { zapnut: on }).then(s => { DOCK.siet = s; }).catch(er => { DOCK.err = er.message; }).finally(() => { b.disabled = false; dockObnov(); }); } else if (b.id === "cg") dockPrikaz(); });
    sr.addEventListener("keydown", e => { if (e.target.id === "ci" && e.key === "Enter") { e.preventDefault(); dockPrikaz(); } });
    for (const t of ["keydown", "keyup", "keypress"]) el.addEventListener(t, e => e.stopPropagation());
    DOCK.el = el; DOCK.sr = sr;
  }
  function dockMiesto() {
    const c = document.getElementById("message-input-container");
    if (c && c.parentNode) return c;
    const fl = document.getElementById("floating-message-input");
    if (fl && fl.parentNode) return fl;
    const ta = document.getElementById("chat-input");
    if (ta) { const f = ta.closest("form") || ta.closest('[id*="message-input"]') || ta.parentElement; if (f && f.parentNode) return f; }
    return null;
  }
  function dockUmiestni() {
    if (page) return;
    if (!DOCK.on) { if (DOCK.el) DOCK.el.style.display = "none"; return; }
    if (!DOCK.el) dockVytvor();
    const d = DOCK.el;
    if (d.parentNode !== document.body) { d.style.position = "fixed"; d.style.zIndex = "50"; d.style.margin = "0"; document.body.appendChild(d); dockKresli(); }
    const ciel = dockMiesto(), r = ciel && ciel.getBoundingClientRect();
    if (!r || r.width < 80 || r.top < 36) { d.style.display = "none"; return; }
    d.style.display = "block";
    d.style.left = Math.round(r.left) + "px";
    d.style.width = Math.round(r.width) + "px";
    d.style.bottom = Math.round(window.innerHeight - r.top + 6) + "px";
    d.classList.toggle("d", document.documentElement.classList.contains("dark"));
  }
  async function dockPrikaz() {
    const i = DOCK.sr && DOCK.sr.getElementById("ci"); if (!i) return; const c = i.value.trim(); if (!c) return;
    const adm = !ja || ja.role === "admin"; let kam, telo;
    if (adm) { kam = "/server/prikaz"; telo = { command: c }; }
    else { const cp = DOCK.sr.getElementById("cp"); const pr = cp && cp.value; if (!pr) { DOCK.err = "Vyber projekt."; return dockKresli(); } kam = "/server/mojprikaz"; telo = { project: pr, command: c }; }
    i.value = ""; i.disabled = true;
    try { await volaj(kam, telo); if (!adm) DOCK.projekty = null; } catch (e) { DOCK.err = e.message; }
    i.disabled = false; i.focus(); dockObnov();
  }
  async function dockObnov() {
    if (!DOCK.on || !DOCK.el?.isConnected) return;
    try { const m = await volaj("/server/moj"); DOCK.siet = m.siet; DOCK.text = m.text; DOCK.admin = m.admin; DOCK.err = ""; if (!m.admin && DOCK.projekty == null) { try { DOCK.projekty = (await volaj("/server/mojeprojekty")).projekty || []; } catch {} } }
    catch (e) { DOCK.err = e.message === "len pre správcu" ? "Terminál vidí len správca prihlásený v Open WebUI." : e.message; }
    dockKresli(); lampaTm();
  }
  function dockKresli() {
    const sr = DOCK.sr; if (!sr) return; const z = DOCK.siet || { zap: false, zbyva: 0 }, q = s => sr.getElementById(s);
    sr.querySelector(".w").classList.toggle("min", DOCK.min); q("mn").textContent = DOCK.min ? "+" : "–";
    const adm = !ja || ja.role === "admin"; const cir = q("cir"); if (cir) cir.hidden = false;
    const cp = q("cp"); if (cp) { cp.hidden = adm; const L = DOCK.projekty || []; const key = L.join("|"); if (!adm && cp.dataset.k !== key) { cp.dataset.k = key; cp.innerHTML = L.length ? L.map(p => `<option>${p}</option>`).join("") : `<option value="">(žiadne projekty)</option>`; } }
    const ci = q("ci"); if (ci) ci.placeholder = adm ? "napíš príkaz a stlač Enter (celý server)" : "príkaz v projekte a stlač Enter";
    sr.querySelector(".o").className = "o " + (DOCK.err ? "chyba" : z.zap ? "bezi" : "zlta");
    q("n").textContent = DOCK.err || (z.zap ? `sieť ZAPNUTÁ, sama sa vypne o ${Math.max(1, Math.ceil(z.zbyva / 60))} min` : "príkazy v ohrade, bez internetu");
    const sw = q("sw"); sw.setAttribute("aria-checked", z.zap ? "true" : "false"); sw.disabled = !!DOCK.err;
    const p = q("p"), tx = DOCK.err ? "" : (DOCK.text || "Zatiaľ žiadne príkazy. Keď Qwen4 (" + Q + ") niečo spustí na serveri, uvidíš to tu.");
    if (p.dataset.t !== tx) { const dole = !p.dataset.v || p.scrollTop + p.clientHeight >= p.scrollHeight - 30; p.textContent = tx; p.dataset.t = tx; if (dole) { p.scrollTop = p.scrollHeight; p.dataset.v = 1; } }
  }
  if (!page) {
    setInterval(dockUmiestni, 300);
    setInterval(() => { if (!document.hidden) dockObnov(); }, 2000);
    addEventListener("resize", dockUmiestni, { passive: true });
    addEventListener("scroll", dockUmiestni, { passive: true, capture: true });
  }
  let cak = null, hotovo = 0;   // oznam pocas prepinania s odpoctom
  function oznam() {
    const p = d?.prepinac, e = $("#w"), t = Date.now();
    if (p?.pripaja) {
      const z = t - p.sekund * 1000;
      if (!cak || cak.m !== p.pripaja) cak = { m: p.pripaja, z, n: d }; else if (cak.n !== d) { cak.n = d; if (p.sekund) cak.z = z; }
      const s = (t - cak.z) / 1000, zost = Math.round(p.odhad - s);
      const txt = zost > 3 ? `Počkaj ešte asi ${zost} s` : "Už to bude, ešte chvíľu…";
      e.className = "x"; $("#w b").textContent = "Prepínam na " + p.pripaja; $("#w p").textContent = txt + ". Správu môžeš napísať, odpovie po pripojení."; $("#w span").style.width = Math.min(96, 100 * s / p.odhad) + "%"; hotovo = 0;
    } else if (cak) {
      if (p?.pripojeny || p?.chyba) { const ok = p.pripojeny === cak.m; e.className = ok ? "x h" : "x"; $("#w b").textContent = ok ? "Pripojený: " + cak.m : "Model sa nepripojil"; $("#w p").textContent = ok ? "Hotovo, môžeš písať." : p.chyba || "Skús ho vybrať znova."; $("#w span").style.width = "0"; hotovo = t + (ok ? 4000 : 12000); cak = null; }
    } else if (hotovo && t > hotovo) { e.className = ""; hotovo = 0; }
  }
  setInterval(oznam, 500);
  async function nacitaj() { try { d = await (await fetch(base + "/stav", { signal: AbortSignal.timeout(12000) })).json(); } catch { d = null; } kresli(); }
  async function vezmiKluc() { if (page || kluc) return; try { const o = await fetch(base + "/kluc", { headers: wh(), credentials: "include" }); if (o.ok) { kluc = (await o.json()).kluc; kresli(); } } catch {} }
  const R = "http://127.0.0.1:18093/v1", STARE = ["http://127.0.0.1:8081/v1", "http://127.0.0.1:18092/v1", R];
  async function nacitajExterne() {
    try { const c = await (await fetch("/openai/config", { headers: wh() })).json(); externe = (c.OPENAI_API_BASE_URLS || []).filter(u => !STARE.includes(String(u).replace(/\/$/, ""))); }
    catch { externe = []; }
  }
  function externeHtml() {
    const L = externe || [];
    return `<section><h3>Externé AI (OpenAI API)</h3><p class="n">Pripoj ďalší model cez OpenAI-kompatibilné API (napr. iné AI). Objaví sa v zozname modelov; pridaj koľko treba.</p>`
      + (L.length ? L.map(u => `<div class="v" style="margin-top:6px"><code>${esc(u)}</code><button class="b" data-exr="${esc(u)}">Odstrániť</button></div>`).join("") : `<p class="n">Zatiaľ žiadne externé pripojenie.</p>`)
      + `<label class="k" for="exs">Poskytovateľ</label><select id="exs"><option value="">Vlastné (zadám adresu)</option><option value="https://api.openai.com/v1">OpenAI</option><option value="https://openrouter.ai/api/v1">OpenRouter</option><option value="https://api.groq.com/openai/v1">Groq</option><option value="https://api.mistral.ai/v1">Mistral</option><option value="https://api.deepseek.com/v1">DeepSeek</option><option value="https://api.together.xyz/v1">Together AI</option><option value="https://generativelanguage.googleapis.com/v1beta/openai">Google Gemini</option></select>`
      + `<label class="k" for="exu">Adresa (Base URL)</label><div class="v"><input id="exu" type="url" placeholder="https://api.provider.com/v1" autocomplete="off"></div>`
      + `<label class="k" for="exk">API kľúč</label><div class="v"><input id="exk" type="password" placeholder="kľúč poskytovateľa" autocomplete="off"></div>`
      + `<div class="r" style="margin-top:8px"><button class="b hl" id="exg">Pridať externé AI</button></div></section>`;
  }
  async function pridajExterne() {
    const uu = $("#exu"), kk = $("#exk"); if (!uu) return; const u = uu.value.trim(), k = kk.value.trim();
    if (!/^https?:\/\/./i.test(u)) { sprava = "Zadaj platnú adresu, napr. https://api.provider.com/v1"; return kresli(); }
    if (robi) return; robi = true; sprava = "Pripájam…"; kresli();
    try {
      const c = await (await fetch("/openai/config", { headers: wh() })).json();
      const U = [...(c.OPENAI_API_BASE_URLS || [])], K = [...(c.OPENAI_API_KEYS || [])], C = { ...(c.OPENAI_API_CONFIGS || {}) };
      U.push(u); K.push(k); C[U.length - 1] = { enable: true };
      const o = await fetch("/openai/config/update", { method: "POST", headers: wh(), body: JSON.stringify({ ENABLE_OPENAI_API: true, OPENAI_API_BASE_URLS: U, OPENAI_API_KEYS: K, OPENAI_API_CONFIGS: C }) });
      if (!o.ok) throw Error("Open WebUI odmietlo nastavenie (" + o.status + ")");
      await nacitajExterne(); sprava = "Externé AI pripojené. V zozname modelov sa objaví po chvíli.";
    } catch (e) { sprava = e.message; }
    robi = false; kresli();
  }
  async function odstranExterne(url) {
    if (robi) return; robi = true; sprava = "Odstraňujem…"; kresli();
    try {
      const c = await (await fetch("/openai/config", { headers: wh() })).json();
      const oldU = c.OPENAI_API_BASE_URLS || [], oldK = c.OPENAI_API_KEYS || [], oldC = c.OPENAI_API_CONFIGS || {};
      const U = [], K = [], C = {};
      oldU.forEach((u, i) => { if (u === url) return; C[U.length] = oldC[i] ?? oldC[u] ?? { enable: true }; U.push(u); K.push(oldK[i] ?? ""); });
      const o = await fetch("/openai/config/update", { method: "POST", headers: wh(), body: JSON.stringify({ ENABLE_OPENAI_API: true, OPENAI_API_BASE_URLS: U, OPENAI_API_KEYS: K, OPENAI_API_CONFIGS: C }) });
      if (!o.ok) throw Error("Open WebUI odmietlo nastavenie (" + o.status + ")");
      await nacitajExterne(); sprava = "Odstránené.";
    } catch (e) { sprava = e.message; }
    robi = false; kresli();
  }
  const wh = () => ({ ...(token() ? { Authorization: "Bearer " + token() } : {}), "Content-Type": "application/json" });
  async function skontroluj() {   // je Open WebUI napojene na prepinac?
    if (page || overene || location.pathname.startsWith("/auth")) return;
    try { const g = await fetch("/openai/config", { headers: wh() }); if (g.ok) { overene = true; treba = !(await g.json()).OPENAI_API_BASE_URLS.includes(R); kresli();
      if (treba && !localStorage.prepinacZapnuty) { localStorage.prepinacZapnuty = "1"; await nacitaj(); zapniPrepinac(); } } } catch {}
  }
  async function opravPredvoleny() {   // stare polozky "ai_model_switcher.*" uz neexistuju
    const stary = x => typeof x === "string" && x.startsWith("ai_model_switcher."), novy = d?.prepinac.pripojeny || d?.prepinac.pripaja || "Qwen4-35B-A3B";
    try {
      const o = await fetch("/api/v1/users/user/settings", { headers: wh() }), n = (o.ok && (await o.json())) || {}, ui = n.ui || {};
      if (!ui.models?.length || ui.models.some(stary)) await fetch("/api/v1/users/user/settings/update", { method: "POST", headers: wh(), body: JSON.stringify({ ...n, ui: { ...ui, models: [novy] } }) });
    } catch {}
    try { if ((sessionStorage.selectedModels || "").includes("ai_model_switcher.")) sessionStorage.selectedModels = JSON.stringify([novy]); } catch {}
  }
  async function zapniPrepinac() {
    if (robi) return; robi = true; kresli();
    try {
      await vezmiKluc(); if (!kluc) throw 0;
      const g = await fetch("/openai/config", { headers: wh() }); if (!g.ok) throw 0; const c = await g.json(), U = [], K = [], C = {};
      c.OPENAI_API_BASE_URLS.forEach((u, i) => { if (STARE.includes(u.replace(/\/$/, ""))) return; C[U.length] = c.OPENAI_API_CONFIGS?.[i] ?? c.OPENAI_API_CONFIGS?.[u] ?? { enable: true }; U.push(u); K.push(c.OPENAI_API_KEYS?.[i] ?? ""); });
      C[U.length] = { enable: true, tags: [], prefix_id: "", model_ids: [], connection_type: "external", auth_type: "bearer" }; U.push(R); K.push(kluc);
      const o = await fetch("/openai/config/update", { method: "POST", headers: wh(), body: JSON.stringify({ ENABLE_OPENAI_API: true, OPENAI_API_BASE_URLS: U, OPENAI_API_KEYS: K, OPENAI_API_CONFIGS: C }) }); if (!o.ok) throw 0;
      const f = await fetch("/api/v1/functions/", { headers: wh() }); if (f.ok && (await f.json()).some(x => x.id === "ai_model_switcher" && x.is_active)) await fetch("/api/v1/functions/id/ai_model_switcher/toggle", { method: "POST", headers: wh() });
      await opravPredvoleny(); treba = false; location.reload();
    } catch { otvor("api", $("#a")); sprava = "Prepínač sa nepodarilo zapnúť. Skús obnoviť stránku a znova."; }
    robi = false; kresli();
  }
  document.addEventListener("click", e => {   // vyber modelu v roletke
    const m = e.target.closest?.("[data-arrow-selected][data-value]")?.dataset.value, nejde = m && d?.prepinac.neidu?.[m];
    if (nejde && !page) { $("#nm b").textContent = m + " sa nedá spustiť"; $("#nm p").textContent = nejde + " Vyber iný model."; $("#nmo").hidden = true; $("#nmz").textContent = "Rozumiem"; $("#nm").hidden = false; return; }
    if (!m || page || treba || !d?.prepinac.modely.includes(m) || m === d.prepinac.pripojeny) return;
    fetch(base + "/prepni", { method: "POST", headers: wh(), credentials: "include", body: JSON.stringify({ model: m }) }).then(o => { if (o.ok) { d.prepinac.pripaja = m; d.prepinac.pripojeny = null; d.prepinac.chyba = null; d.prepinac.sekund = 0; d.prepinac.odhad = d.prepinac.casy?.[m] ?? 60; kresli(); oznam(); } }).catch(() => {});
  }, true);
  const zavri = () => { $("#m").classList.remove("x"); vidno = false; (odkial || $("#i")).focus(); };
  async function kopiruj(b) {
    const t = b.dataset.k; let ok = false;
    try { await navigator.clipboard.writeText(t); ok = true; } catch { const a = document.createElement("textarea"); a.value = t; a.style.cssText = "position:fixed;opacity:0"; $("#c").append(a); a.select(); ok = document.execCommand("copy"); a.remove(); }
    b.textContent = ok ? "Skopírované" : "Nejde"; setTimeout(() => (b.textContent = "Kopírovať"), 1500);
  }
  r.addEventListener("click", e => { const b = e.target.closest("button");
    if (e.target.id === "m" && !page) return zavri(); if (!b) return; if (!page && neprihlaseny() && b.closest("#p")) return;
    if (b.id === "nmo") location.reload(); else if (b.id === "nmz") $("#nm").hidden = true; else if (b.id === "a" && treba) zapniPrepinac(); else if (b.id === "a" || b.id === "i") otvor("api", b); else if (b.id === "f") otvor("stah", b); else if (b.id === "tm") dockStav(!DOCK.on); else if (b.id === "s" || b.id === "h" || b.id === "e") otvor({ s: "server", h: "hermes", e: "rea" }[b.id], b); else if (akcie[b.id]) akcie[b.id](); else if (b.id === "z") zavri(); else if (b.id === "u") { vidno = !vidno; kresli(); } else if (b.id === "exg") pridajExterne(); else if (b.dataset.exr) odstranExterne(b.dataset.exr); else if (b.dataset.k) kopiruj(b); });
  r.addEventListener("keydown", e => { if (e.target.id === "li" && e.key === "Enter") akcie.lb(); });
  for (const t of ["dragenter", "dragover", "dragleave", "drop"]) host.addEventListener(t, e => { if (page || !$("#m").classList.contains("x")) return; e.preventDefault(); e.stopPropagation(); const p = $("#pri"); if (!p) return; p.classList.toggle("nad", t === "dragenter" || t === "dragover"); if (t === "drop") nahraj([...e.dataTransfer.files]); });
  r.addEventListener("change", e => { if (e.target.id === "fi") { const f = [...e.target.files]; e.target.value = ""; return nahraj(f); } if (e.target.id === "pr") { rozdiel = null; hlaska = ""; kresli(); } if (e.target.id === "exs") { const i = $("#exu"); if (i && e.target.value) i.value = e.target.value; } });
  for (const t of ["keydown", "keyup", "keypress", "paste"]) host.addEventListener(t, e => { if (e.key !== "Escape") e.stopPropagation(); });   // skratky Open WebUI nesmu brat pismena z panela
  document.addEventListener("keydown", e => { if (e.key === "Escape" && $("#m").classList.contains("x")) zavri(); });
  // Prehliadac si vie po aktualizacii Open WebUI nechat staru stranku; prihlasenie v nej nefunguje. Zistime to a nacitame novu.
  async function staraStranka() {
    if (page) return;
    try {
      const vzor = /entry\/start\.[\w-]+\.js/, o = await fetch("/", { cache: "no-store" }), nova = o.ok && (await o.text()).match(vzor)?.[0], moja = document.documentElement.innerHTML.match(vzor)?.[0];
      if (!nova || !moja || nova === moja) return;
      if (Date.now() - (+localStorage.widgetObnova || 0) < 60000) return;   // najviac raz za minutu
      localStorage.widgetObnova = Date.now();
      for (const r of (await navigator.serviceWorker?.getRegistrations?.()) || []) await r.unregister();
      await Promise.all(["/", "/auth", location.pathname + location.search].map(u => fetch(u, { cache: "reload" }).catch(() => {})));
      location.reload();
    } catch {}
  }
  const farba = () => host.classList.toggle("d", page ? matchMedia("(prefers-color-scheme: dark)").matches : document.documentElement.classList.contains("dark"));
  const start = () => { if (page) host.classList.add("s"); document.body.append(host); farba(); if (!page) new MutationObserver(farba).observe(document.documentElement, { attributes: true, attributeFilter: ["class"] });
    staraStranka(); nacitaj(); skontroluj(); setInterval(() => { if (document.hidden) return; if (!$("#m").classList.contains("x")) { nacitaj(); skontroluj(); } else if (okno !== "api" && !robim) obnovPanel(); }, 3000); };
  document.body ? start() : addEventListener("DOMContentLoaded", start);
})();

