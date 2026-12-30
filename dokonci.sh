#!/bin/bash
# Part two, after the main administrator account exists. Connects the tools and the "Qwen4 - server" model and sets up accounts.
set -euo pipefail
set -a; . "$HOME/.config/nova-server.env"; set +a
echo 'PLEASE CONFIRM: I will create the model "Qwen4 - server" in Open WebUI (Qwen4 + Server tools). It can read and'
echo 'edit files and run commands in the projects of the signed-in user.'
read -rp "Continue? [y/N] " o; [[ $o =~ ^[yYaA] ]] || exit 0
/usr/bin/python3 -I "$HOME/qwen-most/pripoj.py"      # asks for the admin e-mail and password, stores neither
sudo NOVA_SIGNUP="$NOVA_SIGNUP" bash "$HOME/basalt-rtx40/stav/zapni-ucty.sh"
if [ -d /opt/ai/rea/targets ]; then
  read -rp "Also add the firmware analysis guide (skill) to Open WebUI? [y/N] " r
  if [[ $r =~ ^[yYaA] ]]; then D=$(dirname "$(readlink -f "$0")"); sudo -u openwebui python3 -c "$(cat "$D/komponenty/skill.py")" - < "$D/app/rea/skill-firmware-re.md"; fi
fi
echo "Done. Reload the page (Ctrl+F5) and choose the model Qwen4 - server."
