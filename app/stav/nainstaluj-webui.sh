#!/bin/bash
# Spusti: sudo bash ~/basalt-rtx40/stav/nainstaluj-webui.sh   (odstranenie: ... nainstaluj-webui.sh zrus)
# Zapise jediny maly subor loader.js do Open WebUI. Nic nerestartuje.
[ "$(id -u)" = 0 ] || { echo "Spusti cez sudo"; exit 1; }
S=$(dirname "$(readlink -f "$0")")/loader.js; P=$(ls -d /opt/ai/open-webui/venv/lib/python3*/site-packages/open_webui | head -1)
[ -d "$P/static" ] || { echo "Open WebUI som nenasiel"; exit 1; }
for F in "$P/static/loader.js" "$P/frontend/static/loader.js"; do
  if [ -s "$F" ] && ! grep -q ':18093/widget.js' "$F"; then echo "$F uz obsahuje nieco ine, nemenim ho"; exit 1; fi
done
for F in "$P/static/loader.js" "$P/frontend/static/loader.js"; do
  rm -f "$F"; if [ "$1" = zrus ]; then install -o openwebui -g openwebui -m 644 /dev/null "$F"; else install -o openwebui -g openwebui -m 644 "$S" "$F"; fi
done
echo "Hotovo. Obnov stranku Open WebUI (Ctrl+F5)."
