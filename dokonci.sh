#!/bin/bash
# Druha cast, az ked existuje ucet hlavneho spravcu. Pripoji nastroje, model "Qwen4 - server" a nastavi ucty.
set -euo pipefail
set -a; . "$HOME/.config/nova-server.env"; set +a
echo 'POTVRDENIE: vytvorim v Open WebUI model "Qwen4 - server" (Qwen4 + nastroje Server), ktory moze citat,'
echo 'upravovat subory a spustat prikazy v projektoch prihlaseneho pouzivatela.'
read -rp "Pokracovat? [a/N] " o; [[ $o =~ ^[aAyY] ]] || exit 0
/usr/bin/python3 -I "$HOME/qwen-most/pripoj.py"      # vypyta si e-mail a heslo spravcu, nikam ich neuklada
sudo NOVA_SIGNUP="$NOVA_SIGNUP" bash "$HOME/basalt-rtx40/stav/zapni-ucty.sh"
if [ -d /opt/ai/rea/targets ]; then
  read -rp "Pridat do Open WebUI aj navod (skill) na rozbor firmveru? [a/N] " r
  if [[ $r =~ ^[aAyY] ]]; then D=$(dirname "$(readlink -f "$0")"); sudo -u openwebui python3 -c "$(cat "$D/komponenty/skill.py")" - < "$D/app/rea/skill-firmware-re.md"; fi
fi
echo "Hotovo. Obnov stranku (Ctrl+F5) a vyber model Qwen4 - server."
