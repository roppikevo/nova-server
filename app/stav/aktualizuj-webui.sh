#!/bin/bash
# Updates Open WebUI to the given version, otherwise to the latest one on PyPI.  Run: sudo bash .../aktualizuj-webui.sh [version]
# The new version is prepared alongside (the old one keeps running), then swapped. Data and old version are backed up; automatic rollback on error.
set -u
export PATH=/usr/local/bin:/usr/bin:/bin:$PATH
W=${W:-/opt/ai/open-webui}; U=openwebui; S=open-webui; PORT=${PORT:-8080}; TU=$(dirname "$(readlink -f "$0")")
[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
verzia(){ "$1/bin/python" -c 'import importlib.metadata as m;print(m.version("open-webui"))' 2>/dev/null; }
STARA=$(verzia "$W/venv") || true
[ -n "$STARA" ] || { echo "No installation found in $W/venv."; exit 1; }
NOVA=${1:-$(curl -sSL -m 30 https://pypi.org/pypi/open-webui/json | python3 -c 'import sys,json;print(json.load(sys.stdin)["info"]["version"])' 2>/dev/null)}
[ -n "$NOVA" ] || { echo "Could not get the latest version from PyPI (internet?)."; exit 1; }
[ "$STARA" = "$NOVA" ] && { echo "Open WebUI already has the latest version $NOVA."; exit 0; }
[ "$(df --output=avail -BG "$W" | tail -1 | tr -dc 0-9)" -ge 20 ] || { echo "Not enough disk space (20 GB needed)."; exit 1; }
ako(){ ( cd "$W" && sudo -u $U env HOME="$W" UV_CACHE_DIR="$W/.cache/uv" PATH="$PATH" "$@" ); }
CAS=$(date +%Y%m%d-%H%M); ZV="$W/venv-$STARA-$CAS"; ZD="$W/zaloha-data-$STARA-$CAS"
echo "1/4 Downloading $NOVA (old $STARA keeps running)..."
rm -rf "$W/venv-nova"
ako uv venv -q --relocatable --python 3.11 "$W/venv-nova" && ako uv pip install --python "$W/venv-nova/bin/python" "open-webui==$NOVA" || { echo "ERROR while downloading. $STARA is running, nothing changed."; rm -rf "$W/venv-nova"; exit 1; }
[ "$(verzia "$W/venv-nova")" = "$NOVA" ] || { echo "ERROR: the prepared version does not match."; rm -rf "$W/venv-nova"; exit 1; }
echo "2/4 Stopping Open WebUI and backing up data..."
systemctl stop $S || { echo "ERROR: cannot stop the service."; systemctl start $S; exit 1; }
cp -a "$W/data" "$ZD" && chmod 700 "$ZD" || { echo "ERROR during backup, starting the old version."; systemctl start $S; exit 1; }
mv "$W/venv" "$ZV" && mv "$W/venv-nova" "$W/venv"
[ -f "$TU/nainstaluj-webui.sh" ] && W="$W" bash "$TU/nainstaluj-webui.sh" >/dev/null && echo "    model indicator added"
echo "3/4 Starting $NOVA and migrating the database..."
systemctl start $S; OK=0
for i in $(seq 1 120); do sleep 5; [ "$(curl -s -m4 http://127.0.0.1:$PORT/api/version | grep -o "\"$NOVA\"")" ] && curl -sf -m4 http://127.0.0.1:$PORT/health >/dev/null && { OK=1; break; }; done
if [ $OK = 1 ]; then echo "4/4 DONE: Open WebUI is running version $NOVA."; echo "Backups: $ZD and $ZV"; exit 0; fi
echo "ERROR: the new version did not start, rolling back to $STARA..."; journalctl -u $S -n 40 --no-pager > "$W/aktualizacia-chyba-$CAS.log" 2>&1
systemctl stop $S; mv "$W/venv" "$W/venv-chybna-$CAS"; mv "$ZV" "$W/venv"; mv "$W/data" "$W/data-chybna-$CAS"; cp -a "$ZD" "$W/data"; chmod 755 "$W/data"
systemctl start $S; echo "Rolled back to $STARA with the original data. Log: $W/aktualizacia-chyba-$CAS.log"; exit 1
