#!/bin/bash
# Zastavi a odpoji nainstalovane sluzby. Projekty, modely, data Open WebUI a priecinky programu NEMAZE.
read -rp "Zastavit a odpojit nova-server? [a/N] " o; [[ $o =~ ^[aAyY] ]] || exit 0
systemctl --user disable --now most samoucenie 2>/dev/null
( crontab -l 2>/dev/null | grep -v -E "basalt-rtx40/(zapni.sh|stav/zapni-stav.sh)" ) | crontab -
"$HOME/basalt-rtx40/vypni.sh"; pkill -u "$(id -u)" -f 'basalt-rtx40/stav/stav.py'
sudo bash "$HOME/basalt-rtx40/stav/nainstaluj-webui.sh" zrus
ss=open-webui; read -rp "Zastavit aj Open WebUI? [a/N] " o; [[ $o =~ ^[aAyY] ]] && sudo systemctl disable --now $ss
echo "Hotovo. Ostali: ~/basalt-rtx40 ~/qwen-most ~/samoucenie ~/qwen-projekty ~/qwen-pouzivatelia /opt/ai"
