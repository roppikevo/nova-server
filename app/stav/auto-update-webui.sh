#!/bin/bash
# Run from cron as root: if PyPI has a newer version, updates safely (backup + rollback on error).
export PATH=/usr/local/bin:/usr/bin:/bin:$PATH
TU=$(dirname "$(readlink -f "$0")"); L=/opt/ai/open-webui/auto-update.log; exec >>"$L" 2>&1
echo "=== $(date -u '+%F %T') update check"
cur=$(/opt/ai/open-webui/venv/bin/python -c 'import importlib.metadata as m;print(m.version("open-webui"))' 2>/dev/null)
new=$(curl -sSL -m 30 https://pypi.org/pypi/open-webui/json | python3 -c 'import sys,json;print(json.load(sys.stdin)["info"]["version"])' 2>/dev/null)
echo "installed=$cur latest=$new"
[ -n "$new" ] || { echo "PyPI unavailable, skipping."; exit 0; }
[ "$cur" = "$new" ] && { echo "already up to date."; exit 0; }
bash "$TU/aktualizuj-webui.sh" "$new"
