# Inštalácia na Windows (cez WSL2)

Systém je linuxový, na Windows beží v Ubuntu vnútri WSL2. **Tento postup ešte nebol vyskúšaný.** Pre stály server je lepší čistý Linux ([INSTALL.md](INSTALL.md)).

## Treba
- Windows 11 22H2 alebo novší (na Windows 10 pôjde stránka len na tom istom počítači)
- karta NVIDIA RTX 40 s 8 GB a aktuálny ovládač **vo Windows**
- aspoň 32 GB RAM a 60 GB voľného miesta (so všetkými doplnkami asi 220 GB)

## 1. Priprav WSL
1. Na stránke projektu otvor súbor `install-windows.ps1` a stiahni ho tlačidlom **Download raw file**.
2. V Štarte nájdi PowerShell, klikni **Spustiť ako správca** a prejdi do priečinka so stiahnutým súborom (`cd cesta`).
3. Spusti:
```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```
Skript sa pred každým krokom pýta: WSL a Ubuntu 26.04, pamäť a sieť, firewall, spúšťanie po prihlásení. Ak si vyžiada reštart, spusti ho potom znova.

## 2. Inštaluj v Ubuntu
```bash
wsl -d Ubuntu-26.04
cd ~
sudo apt update && sudo apt install -y git curl
git clone https://github.com/roppikevo/nova-server.git
cd nova-server
bash install.sh
```
- **Neinštaluj v Ubuntu ovládač NVIDIA.**
- CUDA: na https://developer.nvidia.com/cuda-downloads vyber Linux, x86_64, **WSL-Ubuntu**, runfile (local) a odkaz vlož, keď si ho inštalátor vypýta.
- Projekt drž v `~`, nie na disku `C:` (`/mnt/c`).

## 3. Účet a dokončenie
Otvor vo Windows `http://localhost:8080`, vytvor prvý účet (hlavný správca), potom v Ubuntu spusti `bash dokonci.sh`.

Z iných zariadení v sieti: `http://IP-WINDOWS-POCITACA:8080` (IP ukáže `ipconfig`). Porty nepresmerúvaj do internetu.

## Obmedzenia oproti Linuxu
- server beží, len kým si prihlásený vo Windows a počítač nespí
- časť RAM a VRAM zaberá Windows, takže modelu zostáva menej
- terminál a príkazy modelu pracujú v Ubuntu; súbory na disku `C:` nie sú súčasťou projektov

## Odstránenie
V Ubuntu `bash uninstall.sh`. Vo Windows (PowerShell ako správca):
```powershell
Unregister-ScheduledTask -TaskName nova-server
Remove-NetFirewallHyperVRule -Name nova-server
```
