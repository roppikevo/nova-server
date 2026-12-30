#!/bin/bash
# Run: sudo bash ~/basalt-rtx40/stav/pripoj-rea.sh
# Hands the REA key to the Open WebUI status service (readable by its owner only). REA is not changed or restarted.
[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
D=$(dirname "$(readlink -f "$0")"); K=$(sed -n 's/^REA_BRIDGE_TOKEN=//p' /opt/ai/rea/.env)
[[ "$K" =~ ^[0-9a-f]{64}$ ]] || { echo "REA key not found"; exit 1; }
U=$(stat -c %U "$D"); T=$(mktemp); echo "$K" > "$T"; install -o "$U" -g "$U" -m 600 "$T" "$D/rea.kluc"; rm -f "$T"
C=$(curl -s -m 10 -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:18000/mcp -H @<(echo "Authorization: Bearer $K") -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}')
[ "$C" = 200 ] && echo "Done, the key works. In Open WebUI click REA at the top and turn it on." || echo "Key saved, but REA answered with code $C"
