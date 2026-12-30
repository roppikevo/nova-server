#!/bin/bash
# Zapne automaticky tyzdenny update Open WebUI a rovno aktualizuje teraz.
#   sudo bash .../nastav-auto-update-webui.sh         -> aktualizuje + zapne auto-update
#   sudo bash .../nastav-auto-update-webui.sh vypni   -> vypne auto-update
set -u
[ "$(id -u)" = 0 ] || { echo "Spusti cez sudo."; exit 1; }
TU=$(dirname "$(readlink -f "$0")"); CRON=/etc/cron.d/openwebui-autoupdate
if [ "${1:-}" = vypni ]; then rm -f "$CRON"; echo "Automaticky update je vypnuty."; exit 0; fi
echo "### Aktualizujem Open WebUI na najnovsiu verziu ###"
bash "$TU/aktualizuj-webui.sh"; R=$?
echo; echo "### Zapinam tyzdenny automaticky update (nedela 04:33) ###"
printf '# Open WebUI auto-update (nova-server). Vypnutie: sudo rm %s\n33 4 * * 0 root %s/auto-update-webui.sh\n' "$CRON" "$TU" > "$CRON"
chmod 644 "$CRON"
echo "Hotovo. Automaticky update je zapnuty. Log: /opt/ai/open-webui/auto-update.log"
[ $R = 0 ] || echo "(Pozn.: dnesna aktualizacia nedobehla ciste, pozri vyssie; auto-update je aj tak zapnuty.)"
