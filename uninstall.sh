#!/bin/bash
# Stops and disconnects the installed services. Does NOT delete projects, models, Open WebUI data or program folders.
read -rp "Stop and disconnect nova-server? [y/N] " o; [[ $o =~ ^[yYaA] ]] || exit 0
systemctl --user disable --now most samoucenie 2>/dev/null
( crontab -l 2>/dev/null | grep -v -E "basalt-rtx40/(zapni.sh|stav/zapni-stav.sh)" ) | crontab -
"$HOME/basalt-rtx40/vypni.sh"; pkill -u "$(id -u)" -f 'basalt-rtx40/stav/stav.py'
sudo bash "$HOME/basalt-rtx40/stav/nainstaluj-webui.sh" zrus
ss=open-webui; read -rp "Stop Open WebUI too? [y/N] " o; [[ $o =~ ^[yYaA] ]] && sudo systemctl disable --now $ss
echo "Done. Kept: ~/basalt-rtx40 ~/qwen-most ~/samoucenie ~/qwen-projekty ~/qwen-pouzivatelia /opt/ai"
