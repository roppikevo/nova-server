# nova-server: vlastný AI asistent na tvojom počítači

[English](README.md)

Chat s modelom Qwen4-35B-A3B, ktorý beží na tvojej karte (8 GB VRAM), pracuje so súbormi a spúšťa príkazy v tvojich projektoch. Bez cloudu a bez mesačných poplatkov.

## Rýchla inštalácia

### Linux (Ubuntu, NVIDIA RTX 40 s 8 GB)
Skopíruj tento jeden riadok do terminálu (GitHub má vpravo tlačidlo na kopírovanie). Spusti ho ako bežný používateľ, bez `sudo` na začiatku:
```bash
sudo apt update && sudo apt install -y git curl && git clone https://github.com/roppikevo/nova-server.git && cd nova-server && bash install.sh
```
Potom:
1. Odpovedaj na otázky: `y` = áno, Enter = nie. Pre základ potvrď balíky, Basalt, model (25,5 GB) a Open WebUI. Ak chýba CUDA, inštalátor si vypýta odkaz na runfile od [NVIDIA](https://developer.nvidia.com/cuda-downloads). Ak nainštaloval ovládač NVIDIA, reštartuj a spusti `cd nova-server && bash install.sh` znova.
2. Otvor `http://IP-SERVERA:8080` a vytvor **prvý účet** (hlavný správca).
3. Keď sa stránka sama obnoví, spusti v priečinku `nova-server` príkaz `bash dokonci.sh`.
4. Obnov stránku (Ctrl+F5), vyber model **Qwen4 - server** a napíš „vytvor projekt môj-projekt“.

### Windows 11 (WSL2, neotestované)
V PowerShell **spustenom ako správca**:
```powershell
iwr https://raw.githubusercontent.com/roppikevo/nova-server/main/install-windows.ps1 -OutFile install-windows.ps1
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```
Potom pokračuj [krokom 2 v návode pre Windows](INSTALL-WINDOWS.md#2-install-inside-ubuntu) (po anglicky).

### Mac a iOS: nepodporované
Verzia pre macOS (iMac, MacBook, Mac mini) ani pre iPhone a iPad nie je a neplánuje sa. Projekt je postavený pre Linux a karty NVIDIA RTX 40. Apple má vlastný systém, preto si úpravu pre Mac musia používatelia a vývojári vyriešiť sami; podporu k nej neposkytujeme. [Licencia](LICENSE) nekomerčné úpravy dovoľuje.

Už nainštalovaný server si však môžeš z Apple zariadenia otvoriť v prehliadači cez domácu sieť.

**Podrobné návody (po anglicky):** [Linux](INSTALL.md) · [Windows](INSTALL-WINDOWS.md). Inštalátor ešte nebol vyskúšaný na čistom počítači.

## Čo to je
Kompletný domáci AI server: webová stránka s chatom, jazykový model na tvojej vlastnej karte a nástroje, ktorými model skutočne pracuje na tvojich projektoch. Neodpovedá iba textom. Vytvorí súbor, spustí ho, prečíta chybu a opraví ju. Spája Open WebUI, motor Basalt-RTX40 a model Qwen4-35B-A3B s vlastnou lištou, nástrojmi a inštalátorom.

## Na čo to slúži
- programovanie a správa vlastných projektov
- správa domáceho servera cez terminál priamo vo webovej stránke
- práca so súbormi, ktoré nechceš posielať do cudzej služby
- spoločný AI server pre rodinu alebo malý tím

## Výhody
- **Súkromie:** chaty aj súbory zostávajú na tvojom serveri. Von ide len to, čo sám použiješ: hľadanie na webe, externá AI služba alebo príkaz so zapnutou sieťou.
- **Bez mesačných poplatkov:** za lokálny model neplatíš, platíš len elektrinu a hardvér.
- **Bežný hardvér:** 35-miliardový model na karte s 8 GB.
- **Robí, nielen radí:** pracuje so súbormi a príkazmi a zmeny vie vrátiť.
- **Máš to pod kontrolou:** príkazy modelu vidíš v termináli a sieť pre ne povoľuješ ty.
- **Viac používateľov:** každý má vlastný účet a projekty, správca ovláda celý systém.
- **Menej vymyslených výsledkov:** detektor upozorní, keď model tvrdí úspech, ktorý sa nestal. Nezachytí všetko.
- **Učí sa zo skúseností:** navrhuje si ponaučenia z vlastných chýb (váhy modelu sa tým nemenia).
- **Rozšíriteľné:** ďalšie modely, video, Hermes agent a rozbor firmvéru si doplníš, keď chceš.

## Čo od toho nečakať
- Je to skomprimovaný model na malej karte: veľké cloudové služby sú v náročných úlohách lepšie.
- Jedna karta obslúži jednu požiadavku naraz, pri viacerých ľuďoch sa čaká.
- Chce to Linux (alebo WSL2), kartu RTX 40 a trochu trpezlivosti pri inštalácii.

## V miestnej sieti a bez internetu
Po inštalácii beží model, chat, práca so súbormi aj terminál na tvojom počítači a z ostatných zariadení sa pripojíš cez domácu sieť. Internet treba na inštaláciu, hľadanie na webe, aktualizácie a externé AI služby. **Beh s úplne odpojeným internetom zatiaľ nie je odskúšaný.**

## Stav
Systém denne beží na serveri autora (RTX 4060 8 GB, 30 GB RAM, Ubuntu 26.04). **Inštalátor je nový a na čistom počítači ešte nebol vyskúšaný.** Ak narazíš na chybu, napíš ju do Issues.

## Čo obsahuje
- chat cez Open WebUI, model vidí aj obrázky
- model **Qwen4 - server**: projekty, čítanie a úprava súborov, príkazy v ohrade, vrátenie zmien, hľadanie na webe
- terminál nad políčkom na správu (príkazy modelu aj tvoje vlastné)
- účty: hlavný správca a ďalší používatelia s vlastnými projektmi
- prepínanie modelov, pripojenie externej AI cez API, učenie zo skúseností
- inštalátor pre Linux a skript pre Windows (WSL2)

## Na čom to beží
| | Overené na | Potrebné |
|---|---|---|
| Karta | RTX 4060 8 GB, ovládač 595.112 | NVIDIA RTX 40 (Ada), 8 GB |
| RAM | 30 GB | odporúčané 32 GB |
| Disk | | 60 GB pre základ, asi 220 GB pre všetko |
| Systém | Ubuntu 26.04 | Linux x86_64 s apt a systemd, alebo Windows 11 s WSL2 |
| Softvér | CUDA 13.5, Open WebUI 0.14.3 (Python 3.11) | CUDA Toolkit 13, GCC 13+, CMake 3.30+, uv |

Kontext modelu: 65 536 tokenov. Parametre spustenia sú v `config.example.env`.

## Čo sa inštaluje
**Základ:** Open WebUI, lišta s terminálom, nástroje, učenie a model Qwen4 (Basalt). Na model a väčšie kroky sa inštalátor pýta.

**Doplnky (ďalšie modely, video, Hermes, REA):** nič sa nepridá samo. Pri každom sa opýta, či ho chceš doinštalovať, Enter = nie. Neskôr ich pridáš opätovným spustením `bash install.sh`.

## Časti a veľkosti
| Časť | Zdroj | Veľkosť |
|---|---|---|
| Basalt-RTX40 + Qwen4-35B-A3B | GitHub, Hugging Face | 25,5 GB |
| llama.cpp + 7 modelov + Qwen4 GGUF | GitHub, Hugging Face (`komponenty/modely.txt`) | 5–31 GB na model, spolu asi 110 GB |
| Video Wan 2.2 (ComfyUI) | GitHub, Hugging Face, PyTorch | asi 49 GB |
| Hermes agent | NousResearch/hermes-agent | |
| REA, Ghidra, rozbaľovanie firmvéru | psyb0t, morluto, NSA, onekey-sec | asi 3 GB |
| Open WebUI 0.14.3 | PyPI | |

Všetko spolu potrebuje **asi 220 GB** voľného miesta. Keď sa niečo nedá stiahnuť alebo nesedí odtlačok, inštalátor si **vypýta odkaz** (Enter = preskočiť). Pri CUDA si ho pýta vždy, keď chýba. Môžeš pridať aj vlastný `.gguf` model z odkazu.

## Inštalácia
Postup pre Linux je v [INSTALL.md](INSTALL.md), pre Windows (WSL2, neodskúšané) v [INSTALL-WINDOWS.md](INSTALL-WINDOWS.md).
```bash
git clone <adresa tohto repozitára> nova-server && cd nova-server
bash install.sh --nanecisto   # ukáže, čo urobí, nič nezmení
bash install.sh
# v prehliadači vytvor prvý účet (hlavný správca), potom:
bash dokonci.sh
```
Inštalátor si pred stiahnutím Basaltu, modelu, Open WebUI a pred vytvorením modelu s nástrojmi vypýta potvrdenie.

## Bezpečnosť, prečítaj pred zapnutím
- **Správca má v termináli plný shell** používateľa, pod ktorým bežia služby. Účet správcu daj len sebe.
- Model je **upravený bez zábran** a má nástroje na súbory a príkazy.
- Server nevystavuj do internetu. Používaj domácu sieť alebo VPN (beží bez HTTPS).
- Registrácia (`NOVA_SIGNUP`) a sieť pre bežné účty (`NOVA_USERS_NETWORK`) sú predvolene vypnuté.

## Čo balík neobsahuje
Žiadne kľúče (vytvoria sa nové), účty, chaty, projekty ani dáta. Ani váhy modelu a cudzí softvér, tie sa sťahujú pri inštalácii.

## Čo je overené a čo nie
Overené pri zostavení balíka (bez grafickej karty):
- syntax skriptov a `install.sh --nanecisto`
- s Open WebUI 0.14.3: prvý správca, pripojenie nástrojov a modelu `Qwen4 - server`, účty
- služby stavu a nástrojov, vytvorenie projektu, zápis súboru, príkaz v ohrade

**Neoverené:** skutočná inštalácia na čistom počítači, zostavenie Basaltu a llama.cpp, stiahnutie a spustenie modelov, video, Hermes, REA s Ghidrou, štart po reštarte.
Oproti pôvodnému serveru chýba jeho malá lokálna úprava v Hermesovi (vypnuté skracovanie kontextu na pozadí) a vypnutá funkcia „AI Model Switcher“.

## Známe nedostatky
- Model `Qwen4-35B-A3B` bez prípony nástroje sám nedostane; použi `Qwen4 - server`.
- Nový účet začína bez projektu: napíš modelu „vytvor projekt moj-projekt“.
- Modely, ktoré pri inštalácii preskočíš, v prepínači nebudú.

## Licencie
Tento repozitár: **PolyForm Noncommercial 1.0.0** (súbor `LICENSE`). Skúšať, študovať, upravovať a šíriť na nekomerčné účely môže každý; komerčné použitie len s predchádzajúcim písomným súhlasom tvorcu (kontakt cez GitHub issue).

Cudzie časti majú vlastné licencie a táto ich nemení: Basalt-RTX40 (MIT), llama.cpp (MIT), Open WebUI (vlastná licencia), ComfyUI (GPL-3.0), Hermes (MIT), Ghidra (Apache-2.0) a modely podľa svojich kariet.
