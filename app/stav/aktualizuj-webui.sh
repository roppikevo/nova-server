#!/bin/bash
# Aktualizacia Open WebUI na danu verziu, inak na najnovsiu z PyPI.  Spusti: sudo bash .../aktualizuj-webui.sh [verzia]
# Nova verzia sa pripravi vedla (stara zatial bezi), potom sa vymeni. Zaloha dat aj starej verzie; pri chybe automaticky navrat.
set -u
export PATH=/usr/local/bin:/usr/bin:/bin:$PATH
W=${W:-/opt/ai/open-webui}; U=openwebui; S=open-webui; PORT=${PORT:-8080}; TU=$(dirname "$(readlink -f "$0")")
[ "$(id -u)" = 0 ] || { echo "Spusti cez sudo."; exit 1; }
verzia(){ "$1/bin/python" -c 'import importlib.metadata as m;print(m.version("open-webui"))' 2>/dev/null; }
STARA=$(verzia "$W/venv") || true
[ -n "$STARA" ] || { echo "Nenasiel som instalaciu v $W/venv."; exit 1; }
NOVA=${1:-$(curl -sSL -m 30 https://pypi.org/pypi/open-webui/json | python3 -c 'import sys,json;print(json.load(sys.stdin)["info"]["version"])' 2>/dev/null)}
[ -n "$NOVA" ] || { echo "Nezistil som najnovsiu verziu z PyPI (internet?)."; exit 1; }
[ "$STARA" = "$NOVA" ] && { echo "Open WebUI uz ma najnovsiu verziu $NOVA."; exit 0; }
[ "$(df --output=avail -BG "$W" | tail -1 | tr -dc 0-9)" -ge 20 ] || { echo "Malo miesta na disku (treba 20 GB)."; exit 1; }
ako(){ ( cd "$W" && sudo -u $U env HOME="$W" UV_CACHE_DIR="$W/.cache/uv" PATH="$PATH" "$@" ); }
CAS=$(date +%Y%m%d-%H%M); ZV="$W/venv-$STARA-$CAS"; ZD="$W/zaloha-data-$STARA-$CAS"
echo "1/4 Stahujem $NOVA (stara $STARA zatial bezi)..."
rm -rf "$W/venv-nova"
ako uv venv -q --relocatable --python 3.11 "$W/venv-nova" && ako uv pip install --python "$W/venv-nova/bin/python" "open-webui==$NOVA" || { echo "CHYBA pri stahovani. Bezi $STARA, nic sa nezmenilo."; rm -rf "$W/venv-nova"; exit 1; }
[ "$(verzia "$W/venv-nova")" = "$NOVA" ] || { echo "CHYBA: pripravena verzia nesedi."; rm -rf "$W/venv-nova"; exit 1; }
echo "2/4 Zastavujem Open WebUI a zalohujem data..."
systemctl stop $S || { echo "CHYBA: neviem zastavit sluzbu."; systemctl start $S; exit 1; }
cp -a "$W/data" "$ZD" && chmod 700 "$ZD" || { echo "CHYBA pri zalohe, spustam povodnu."; systemctl start $S; exit 1; }
mv "$W/venv" "$ZV" && mv "$W/venv-nova" "$W/venv"
[ -f "$TU/nainstaluj-webui.sh" ] && W="$W" bash "$TU/nainstaluj-webui.sh" >/dev/null && echo "    ukazovatel modelu doplneny"
echo "3/4 Spustam $NOVA a prevadzam databazu..."
systemctl start $S; OK=0
for i in $(seq 1 120); do sleep 5; [ "$(curl -s -m4 http://127.0.0.1:$PORT/api/version | grep -o "\"$NOVA\"")" ] && curl -sf -m4 http://127.0.0.1:$PORT/health >/dev/null && { OK=1; break; }; done
if [ $OK = 1 ]; then echo "4/4 HOTOVO: Open WebUI bezi vo verzii $NOVA."; echo "Zalohy: $ZD a $ZV"; exit 0; fi
echo "CHYBA: nova verzia nenabehla, vraciam $STARA..."; journalctl -u $S -n 40 --no-pager > "$W/aktualizacia-chyba-$CAS.log" 2>&1
systemctl stop $S; mv "$W/venv" "$W/venv-chybna-$CAS"; mv "$ZV" "$W/venv"; mv "$W/data" "$W/data-chybna-$CAS"; cp -a "$ZD" "$W/data"; chmod 755 "$W/data"
systemctl start $S; echo "Vratene na $STARA s povodnymi datami. Zaznam: $W/aktualizacia-chyba-$CAS.log"; exit 1
