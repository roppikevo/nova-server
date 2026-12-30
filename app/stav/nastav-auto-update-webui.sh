#!/bin/bash
# Enables a weekly automatic update of Open WebUI and updates right now.
#   sudo bash .../nastav-auto-update-webui.sh         -> update + enable auto-update
#   sudo bash .../nastav-auto-update-webui.sh vypni   -> disable auto-update
set -u
[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
TU=$(dirname "$(readlink -f "$0")"); CRON=/etc/cron.d/openwebui-autoupdate
if [ "${1:-}" = vypni ]; then rm -f "$CRON"; echo "Automatic update is disabled."; exit 0; fi
echo "### Updating Open WebUI to the latest version ###"
bash "$TU/aktualizuj-webui.sh"; R=$?
echo; echo "### Enabling the weekly automatic update (Sunday 04:33) ###"
printf '# Open WebUI auto-update (nova-server). To disable: sudo rm %s\n33 4 * * 0 root %s/auto-update-webui.sh\n' "$CRON" "$TU" > "$CRON"
chmod 644 "$CRON"
echo "Done. Automatic update is enabled. Log: /opt/ai/open-webui/auto-update.log"
[ $R = 0 ] || echo "(Note: today's update did not finish cleanly, see above; auto-update is enabled anyway.)"
