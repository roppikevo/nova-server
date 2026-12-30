#!/bin/bash
# Run: sudo bash ~/basalt-rtx40/stav/zapni-ucty.sh        (revert: sudo bash ~/basalt-rtx40/stav/zapni-ucty.sh zrus)
# Enables account sign-up (active at once, role user), models for all signed-in users and forwarding
# the user name to the Server tools (used to pick projects). Restarts Open WebUI (about 20 s).
set -e
[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
U=${SUDO_USER:?run with sudo as a regular user}; SIGNUP=${NOVA_SIGNUP:-0}; HM=$(getent passwd $U | cut -d: -f6); ENVF=/etc/default/open-webui; DB=/opt/ai/open-webui/data/webui.db; TS=$(date +%Y%m%d-%H%M%S)
[ -f $HM/qwen-most/profily.py ] || { echo "Missing $HM/qwen-most/profily.py, deploy the tool server with profiles first"; exit 1; }
cp -a $ENVF $ENVF.zaloha-$TS
echo "Stopping Open WebUI..."; systemctl stop open-webui
cp -a $DB $DB.zaloha-ucty-$TS
if [ "$1" = zrus ]; then
  sed -i '/^ENABLE_FORWARD_USER_INFO_HEADERS=/d;/^BYPASS_MODEL_ACCESS_CONTROL=/d' $ENVF; ZAP=0; rm -f $HM/qwen-most/HLAVICKY
else
  grep -q '^ENABLE_FORWARD_USER_INFO_HEADERS=' $ENVF || echo 'ENABLE_FORWARD_USER_INFO_HEADERS=true' >> $ENVF
  grep -q '^BYPASS_MODEL_ACCESS_CONTROL=' $ENVF || echo 'BYPASS_MODEL_ACCESS_CONTROL=true' >> $ENVF
  ZAP=1; [ "$SIGNUP" = 1 ] || ZAP=2
fi
sudo -u openwebui python3 - "$DB" "$ZAP" <<'PY'
import sqlite3, sys, json
db, zap, signup = sys.argv[1], sys.argv[2] != "0", sys.argv[2] == "1"; c = sqlite3.connect(db)
def nastav(k, v):
    if not c.execute("update config set value=? where key=?", (json.dumps(v), k)).rowcount: c.execute("insert into config(key, value) values(?, ?)", (k, json.dumps(v)))
nastav("ui.enable_signup", signup); nastav("ui.default_user_role", "user" if signup else "pending")
r = c.execute("select value from config where key='tool_server.connections'").fetchone()
if r:
    L = json.loads(r[0])
    for x in L:
        if (x.get("info") or {}).get("id") == "most": x.setdefault("config", {})["access_grants"] = [{"principal_type": "user", "principal_id": "*", "permission": "read"}] if zap else []
    c.execute("update config set value=? where key='tool_server.connections'", (json.dumps(L),))
c.commit(); print("Database settings:", "enabled" if zap else "reverted")
PY
if [ "$ZAP" != 0 ]; then install -o $U -g $U -m 644 /dev/null $HM/qwen-most/HLAVICKY; fi
echo "Starting Open WebUI..."; systemctl start open-webui
for i in $(seq 1 60); do curl -sf -m 3 http://127.0.0.1:8080/health >/dev/null && break; sleep 2; done
if curl -sf -m 3 http://127.0.0.1:8080/health >/dev/null; then echo "Open WebUI is running. Done."; else echo "WARNING: Open WebUI did not start: journalctl -u open-webui -n 50"; fi
echo "Backups: $ENVF.zaloha-$TS  and  $DB.zaloha-ucty-$TS"
