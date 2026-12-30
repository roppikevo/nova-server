#!/bin/bash
# Spusti: sudo bash ~/basalt-rtx40/stav/pripoj-rea.sh
# Odovzda kluc REA sluzbe pre Open WebUI (subor cita len vlastnik). REA sa nemeni ani nerestartuje.
[ "$(id -u)" = 0 ] || { echo "Spusti cez sudo"; exit 1; }
D=$(dirname "$(readlink -f "$0")"); K=$(sed -n 's/^REA_BRIDGE_TOKEN=//p' /opt/ai/rea/.env)
[[ "$K" =~ ^[0-9a-f]{64}$ ]] || { echo "Kluc REA som nenasiel"; exit 1; }
U=$(stat -c %U "$D"); T=$(mktemp); echo "$K" > "$T"; install -o "$U" -g "$U" -m 600 "$T" "$D/rea.kluc"; rm -f "$T"
C=$(curl -s -m 10 -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:18000/mcp -H @<(echo "Authorization: Bearer $K") -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}')
[ "$C" = 200 ] && echo "Hotovo, kluc plati. V Open WebUI klikni hore na REA a zapni ju." || echo "Kluc je ulozeny, ale REA odpovedala kodom $C"
