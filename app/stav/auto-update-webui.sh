#!/bin/bash
# Spusta sa z cronu ako root: ak je na PyPI novsia verzia, bezpecne aktualizuje (zaloha + navrat pri chybe).
export PATH=/usr/local/bin:/usr/bin:/bin:$PATH
TU=$(dirname "$(readlink -f "$0")"); L=/opt/ai/open-webui/auto-update.log; exec >>"$L" 2>&1
echo "=== $(date -u '+%F %T') kontrola aktualizacie"
cur=$(/opt/ai/open-webui/venv/bin/python -c 'import importlib.metadata as m;print(m.version("open-webui"))' 2>/dev/null)
new=$(curl -sSL -m 30 https://pypi.org/pypi/open-webui/json | python3 -c 'import sys,json;print(json.load(sys.stdin)["info"]["version"])' 2>/dev/null)
echo "nainstalovane=$cur najnovsie=$new"
[ -n "$new" ] || { echo "PyPI nedostupna, preskakujem."; exit 0; }
[ "$cur" = "$new" ] && { echo "uz aktualne."; exit 0; }
bash "$TU/aktualizuj-webui.sh" "$new"
