#!/bin/bash
# Instalator. Spusti ako BEZNY pouzivatel (sudo si vypyta sam):  ./install.sh      Nanecisto (nic nezmeni):  ./install.sh --nanecisto
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"; SRC=$PWD
DRY=0; [ "${1:-}" = "--nanecisto" ] && DRY=1
BASALT_REPO=https://github.com/FahadAlAlawi/Basalt-RTX40; BASALT_REV=e338021
OWUI_VER=0.14.3
MODEL_URL=https://huggingface.co/svpak/Qwen4-35B-A3B-Abliterated-STQ-2.25bpw-8GB-Basalt/resolve/main
MODEL_FILE=Qwen4-35B-A3B-orcarouter-abl-STQ-2.25bpw.basalt
MODEL_SHA=36d469dce8369f365af56e94124ca03b262628100f789571bffb0797894c57b2
MODEL_DIR=/opt/ai/models/basalt-qwen4-35b-a3b
CONF=$HOME/.config/nova-server.env
. komponenty/spolocne.sh
[ "$(id -u)" != 0 ] || { echo "Nespustaj cez sudo."; exit 1; }

krok "0/8 Chybajuce zaklady"
command -v curl >/dev/null || { ano "Nainstalovat curl?" && run sudo apt-get install -y curl; }
WSL=0; grep -qi microsoft /proc/sys/kernel/osrelease && WSL=1
if [ $WSL = 1 ]; then
  echo "  Windows (WSL2): ovladac NVIDIA patri do Windows, v Ubuntu ziadny neinstaluj."
  echo "  Miesto na disku over aj vo Windows, WSL ukazuje velkost virtualneho disku."
  [ -d /run/systemd/system ] || { echo "  Chyba systemd: do /etc/wsl.conf daj [boot] a systemd=true, potom vo Windows 'wsl --shutdown'."; [ $DRY = 1 ] || exit 1; }
  case $SRC in /mnt/*) echo "  Projekt presun do domovskeho priecinka Ubuntu (cd ~), nie na disk Windows."; [ $DRY = 1 ] || exit 1;; esac
elif ! command -v nvidia-smi >/dev/null && ano "Chyba ovladac NVIDIA. Nainstalovat odporucany (ubuntu-drivers)? Potom restartuj a spusti znova."; then run sudo ubuntu-drivers install; fi
export PATH="$HOME/.local/bin:$PATH"
if ! command -v uv >/dev/null && ano "Chyba uv. Nainstalovat z https://astral.sh/uv/install.sh?"; then run sh -c 'curl -LsSf https://astral.sh/uv/install.sh | sh'; fi
if ! ls -d /usr/local/cuda-13* >/dev/null 2>&1; then
  echo "Chyba CUDA Toolkit 13. Odkaz na instalacny subor .run najdes na https://developer.nvidia.com/cuda-downloads (Linux, x86_64, runfile local; vo Windows/WSL vyber distribuciu WSL-Ubuntu)."
  if [ $DRY = 0 ]; then u=$(odkaz "CUDA 13 (.run)"); if [ -n "$u" ]; then curl -fL -o /tmp/cuda.run "$u" && sudo sh /tmp/cuda.run --silent --toolkit || echo "  CUDA sa nenainstalovala"; rm -f /tmp/cuda.run; fi; fi
fi

krok "1/8 Kontrola pocitaca"
zle=0
chyba() { echo "  CHYBA: $1"; zle=1; }
[ "$(uname -sm)" = "Linux x86_64" ] || chyba "treba Linux x86_64"
if command -v nvidia-smi >/dev/null; then
  G=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits | head -1); echo "  karta: $G MiB"
  [ "${G##*, }" -ge 7900 ] || chyba "karta ma menej ako 8 GB"
  echo "$G" | grep -qE "RTX 40|Ada" || echo "  POZOR: Basalt-RTX40 je urceny pre RTX 40 (Ada); na tejto karte nemusi fungovat"
else chyba "chyba ovladac NVIDIA (nvidia-smi)"; fi
RAM=$(awk '/MemTotal/{print int($2/1048576)}' /proc/meminfo); echo "  RAM: $RAM GB"; [ "$RAM" -ge 28 ] || echo "  POZOR: otestovane s 30 GB RAM"
DISK=$(df --output=avail -BG /opt | tail -1 | tr -dc 0-9); echo "  volne miesto v /opt: $DISK GB"; [ "$DISK" -ge 60 ] || chyba "treba aspon 60 GB"
CUDA=$(ls -d /usr/local/cuda-13* 2>/dev/null | sort -V | tail -1 || true)
[ -n "$CUDA" ] && echo "  CUDA: $CUDA" || chyba "chyba CUDA Toolkit 13 (https://developer.nvidia.com/cuda-downloads)"
command -v uv >/dev/null && echo "  uv: ano" || chyba "chyba uv (https://docs.astral.sh/uv/getting-started/installation/)"
if [ $zle = 1 ]; then [ $DRY = 1 ] && echo "  (nanecisto pokracujem)" || { echo "Oprav chyby a spusti znova."; exit 1; }; fi
CUDA=${CUDA:-/usr/local/cuda-13.5}

krok "2/8 Balicky systemu"
if ano "Nainstalovat cez apt: bubblewrap ripgrep git curl cmake ninja-build g++ python3-venv cron?"; then
  run sudo apt-get update; run sudo apt-get install -y bubblewrap ripgrep git curl cmake ninja-build g++ python3-venv cron; fi
if [ $DRY = 0 ] && ! bwrap --unshare-all --ro-bind / / true 2>/dev/null; then echo "  POZOR: bwrap (ohrada pre prikazy) nefunguje; skontroluj AppArmor/user namespaces."; fi

krok "3/8 Nastavenie"
if [ -f "$CONF" ]; then echo "  $CONF uz existuje, nemenim ho"; else
  IPS=$(hostname -I 2>/dev/null | tr ' ' '\n' | grep -v : | paste -sd, - || true)
  H="$(hostname)${IPS:+,$IPS}"; echo "  adresy: $H"
  SIGN=0; ano "Povolit registraciu novych uctov? (ktokolvek so strankou si vytvori ucet)" && SIGN=1
  if [ $DRY = 0 ]; then mkdir -p "$HOME/.config"; sed "s|^NOVA_HOSTS=.*|NOVA_HOSTS=$H|; s|^NOVA_CUDA=.*|NOVA_CUDA=$CUDA|; s|^NOVA_SIGNUP=0|NOVA_SIGNUP=$SIGN|; s|[[:space:]]*#.*||" config.example.env > "$CONF"; fi
fi

krok "4/8 Basalt (motor modelu, MIT licencia, $BASALT_REPO)"
if ano "Stiahnut a zostavit Basalt-RTX40 (verzia $BASALT_REV)?"; then
  klon "$BASALT_REPO" "$HOME/basalt-rtx40" "$BASALT_REV"
  run env PATH="$CUDA/bin:$PATH" bash -c 'cd "$HOME/basalt-rtx40" && cmake --workflow --preset release'
fi
run mkdir -p "$HOME/basalt-rtx40/stav" "$HOME/qwen-most" "$HOME/samoucenie" "$HOME/nova-agent/basalt40" "$HOME/bin"
run cp app/stav/* "$HOME/basalt-rtx40/stav/"
run cp app/qwen-most/* "$HOME/qwen-most/"
run cp -n app/samoucenie/config.json "$HOME/samoucenie/"
run cp app/samoucenie/*.py "$HOME/samoucenie/"
run cp app/basalt/zapni.sh app/basalt/vypni.sh "$HOME/basalt-rtx40/"
run chmod +x "$HOME/basalt-rtx40/zapni.sh" "$HOME/basalt-rtx40/vypni.sh" "$HOME/basalt-rtx40/stav/zapni-stav.sh"
if [ $DRY = 0 ]; then
  umask 077
  [ -s "$HOME/basalt-rtx40/api.key" ] || python3 -c 'import secrets;print(secrets.token_hex(32))' > "$HOME/basalt-rtx40/api.key"
  [ -s "$HOME/qwen-most/kluc" ] || python3 -c 'import secrets;print(secrets.token_hex(32))' > "$HOME/qwen-most/kluc"
  umask 022
  touch "$HOME/qwen-most/projekty.conf"
fi

krok "5/8 Model Qwen4-35B-A3B (25,5 GB)"
cat <<T
  POTVRDENIE: ide o UPRAVENY model s odstranenymi zabranami (abliterated / uncensored),
  kvantizovany STQ 2.25 bpw, licencia Apache-2.0 podla karty modelu.
  Zdroj: ${MODEL_URL%/resolve/main}
  Model dostane nastroje na citanie a upravu suborov a spustanie prikazov v projektoch.
  Precitaj si kartu modelu. Za pouzitie modelu zodpovedas ty.
T
if ano "Suhlasis a chces tento model stiahnut?"; then
  run sudo mkdir -p "$MODEL_DIR"; run sudo chown "$USER" "$MODEL_DIR"
  for f in README.md LICENSE NOTICE; do run curl -fsSL -o "$MODEL_DIR/$f" "$MODEL_URL/$f" || true; done
  stiahni "$MODEL_DIR/$MODEL_FILE" "$MODEL_SHA" "$MODEL_URL/$MODEL_FILE" || true
else
  echo "  Preskocene. Cestu k vlastnemu .basalt modelu zapis do $CONF (NOVA_MODEL=...)."
fi

krok "6/8 Open WebUI $OWUI_VER (webova stranka, vlastna licencia Open WebUI)"
if [ -d /opt/ai/open-webui/venv ]; then echo "  /opt/ai/open-webui/venv uz existuje, nemenim ho"
elif ano "Nainstalovat Open WebUI do /opt/ai/open-webui?"; then
  id openwebui >/dev/null 2>&1 || run sudo useradd -r -d /opt/ai/open-webui -s /usr/sbin/nologin openwebui
  run sudo mkdir -p /opt/ai/open-webui/data; run sudo chown -R openwebui:openwebui /opt/ai/open-webui
  run sudo install -m 755 "$(command -v uv || echo /usr/local/bin/uv)" /usr/local/bin/uv-nova
  OW=(sudo -u openwebui env HOME=/opt/ai/open-webui UV_CACHE_DIR=/opt/ai/open-webui/.cache/uv)
  run "${OW[@]}" /usr/local/bin/uv-nova venv --python 3.11 /opt/ai/open-webui/venv
  run "${OW[@]}" /usr/local/bin/uv-nova pip install --python /opt/ai/open-webui/venv/bin/python "open-webui==$OWUI_VER"
  [ -f /etc/default/open-webui ] || run sudo bash -c 'printf "DATA_DIR=/opt/ai/open-webui/data\nHOST=0.0.0.0\nPORT=8080\n" > /etc/default/open-webui'
  run sudo install -m 644 systemd/open-webui.service /etc/systemd/system/open-webui.service
  run sudo systemctl daemon-reload; run sudo systemctl enable --now open-webui
fi
if [ $DRY = 1 ] || [ -d /opt/ai/open-webui/venv ]; then run sudo bash "$HOME/basalt-rtx40/stav/nainstaluj-webui.sh"; fi

krok "Doplnky - nic z toho netreba pre zaklad; kazdy sa opyta, Enter = nie"
[ -e "$HOME/basalt-rtx40-viac" ] || run ln -s "$HOME/basalt-rtx40" "$HOME/basalt-rtx40-viac"
DRY=$DRY NOVA_CUDA=$CUDA bash komponenty/modely.sh || echo "  Cast s modelmi neskoncila cela, spusti znova."
DRY=$DRY bash komponenty/video.sh || echo "  Video sa nenainstalovalo cele."
DRY=$DRY bash komponenty/hermes.sh || echo "  Hermes sa nenainstaloval cely."
if ano "Chces doinstalovat REA (rozbor programov a firmveru: Ghidra, Java, Node; asi 3 GB)?"; then
  run sudo apt-get install -y unzip openssl
  if run sudo bash "$SRC/komponenty/rea.sh"; then run sudo bash "$HOME/basalt-rtx40/stav/pripoj-rea.sh"; else echo "  REA sa nenainstalovala, pozri vypis vyssie"; fi
fi
SIET_U=0; ano "Smu si aj BEZNE ucty zapnut siet pre svoje prikazy (dostanu sa aj do tvojej domacej siete)?" && SIET_U=1
[ $DRY = 1 ] || sed -i "s/^NOVA_USERS_NETWORK=.*/NOVA_USERS_NETWORK=$SIET_U/" "$CONF"

krok "7/8 Sluzby (nastroje, stav, ucenie)"
run python3 -m venv "$HOME/qwen-most/testenv"; run "$HOME/qwen-most/testenv/bin/pip" install -q pytest
run mkdir -p "$HOME/.config/systemd/user"; run cp systemd/most.service systemd/samoucenie.service "$HOME/.config/systemd/user/"
run sudo loginctl enable-linger "$USER"; run systemctl --user daemon-reload; run systemctl --user enable --now most
if ano "Zapnut samoucenie (rezim navrh: iba navrhuje ponaucenia)?"; then run systemctl --user enable --now samoucenie; fi
if [ $DRY = 0 ]; then
  ( crontab -l 2>/dev/null | grep -v -E "basalt-rtx40/(zapni.sh|stav/zapni-stav.sh)" || true
    echo "@reboot sleep 30; $HOME/basalt-rtx40/stav/zapni-stav.sh >/dev/null 2>&1"
    echo "@reboot sleep 60; $HOME/basalt-rtx40/zapni.sh >/dev/null 2>&1" ) | crontab -
fi
run "$HOME/basalt-rtx40/stav/zapni-stav.sh"; run "$HOME/basalt-rtx40/zapni.sh" || echo "  Model sa nespustil, pozri ~/nova-agent/basalt40/server.log"

krok "8/8 Hotovo prva cast"
echo "1. Otvor http://$(hostname):8080 (alebo IP servera) a vytvor PRVY ucet - to je hlavny spravca. Heslo zadavas len tam."
echo "2. Pockaj, kym sa stranka sama obnovi (pripoji modely)."
echo "3. Potom spusti: bash dokonci.sh"
echo "Ak nieco zlyhalo alebo bolo preskocene, spusti instalator znova - hotove veci preskoci alebo overi."
