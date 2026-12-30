#!/bin/bash
# Run: sudo bash ~/basalt-rtx40/stav/nainstaluj-webui.sh   (remove: ... nainstaluj-webui.sh zrus)
# Writes one small loader.js file into Open WebUI. Restarts nothing.
[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
S=$(dirname "$(readlink -f "$0")")/loader.js; P=$(ls -d /opt/ai/open-webui/venv/lib/python3*/site-packages/open_webui | head -1)
[ -d "$P/static" ] || { echo "Open WebUI not found"; exit 1; }
for F in "$P/static/loader.js" "$P/frontend/static/loader.js"; do
  if [ -s "$F" ] && ! grep -q ':18093/widget.js' "$F"; then echo "$F already contains something else, leaving it unchanged"; exit 1; fi
done
for F in "$P/static/loader.js" "$P/frontend/static/loader.js"; do
  rm -f "$F"; if [ "$1" = zrus ]; then install -o openwebui -g openwebui -m 644 /dev/null "$F"; else install -o openwebui -g openwebui -m 644 "$S" "$F"; fi
done
echo "Done. Reload the Open WebUI page (Ctrl+F5)."
