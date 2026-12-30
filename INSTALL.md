# Inštalácia na Linux (lokálny server)

Overené verzie: Ubuntu 26.04, RTX 4060 8 GB, 30 GB RAM, CUDA 13.5. **Inštalátor ešte nebol vyskúšaný na čistom počítači.**

## Treba
- Linux x86_64 s `apt` a `systemd`, používateľ so `sudo`
- karta NVIDIA RTX 40 s 8 GB, odporúčané 32 GB RAM
- aspoň 60 GB voľných v `/opt` (so všetkými doplnkami asi 220 GB)
- internet počas inštalácie

## 1. Priprav systém
```bash
sudo apt update && sudo apt install -y git curl ubuntu-drivers-common
sudo ubuntu-drivers install      # ovládač NVIDIA, preskoč ak už funguje nvidia-smi
sudo reboot
```
Po reštarte musí `nvidia-smi` ukázať kartu.

## 2. CUDA Toolkit 13
Na https://developer.nvidia.com/cuda-downloads vyber Linux, x86_64, **runfile (local)** a skopíruj odkaz na súbor `.run`. Inštalátor si ho vypýta, keď CUDA chýba.

## 3. Stiahni projekt
```bash
git clone https://github.com/roppikevo/nova-server.git
cd nova-server
```

## 4. Inštaluj (bez sudo pred príkazom)
```bash
bash install.sh --nanecisto   # len ukáže kroky
bash install.sh
```
Heslo pre `sudo` si vypýta sám. Na otázky odpovedz `a` = áno, Enter = nie. Pre základ potvrď balíky, Basalt, model (25,5 GB) a Open WebUI. Doplnky môžeš preskočiť a pridať neskôr.

## 5. Prvý účet a dokončenie
1. Na serveri alebo z iného počítača v sieti otvor `http://IP-SERVERA:8080` (IP ukáže `hostname -I`).
2. Vytvor **prvý účet**, ten je hlavný správca. Urob to hneď.
3. Počkaj, kým sa stránka sama obnoví.
4. Spusti `bash dokonci.sh` a potom stránku obnov (Ctrl+F5).
5. Vyber model **Qwen4 - server** a napíš: „vytvor projekt moj-projekt“.

## 6. Prístup z domácej siete
Ak máš zapnutý firewall `ufw`, povoľ porty 8080 (stránka) a 18093 (lišta) len pre svoju sieť (uprav rozsah podľa seba):
```bash
sudo ufw allow from 192.168.1.0/24 to any port 8080,18093 proto tcp
```
Tieto porty **nepresmerúvaj na routeri do internetu**. Na prístup zvonku použi VPN.

Ak sa zmení IP servera, uprav `NOVA_HOSTS` v `~/.config/nova-server.env` a reštartuj server. Najlepšie nastav serveru na routeri pevnú IP.

## Keď niečo nejde
| Problém | Kontrola |
|---|---|
| stránka sa neotvorí | `systemctl status open-webui` |
| model neodpovedá (načítanie trvá asi minútu) | `tail -50 ~/nova-agent/basalt40/server.log` |
| model nevie pracovať so súbormi | `systemctl --user status most`, spustil si `dokonci.sh`? |
| niečo sa preskočilo alebo zlyhalo | znova `bash install.sh` |

## Odinštalovanie
```bash
bash uninstall.sh
```
