#!/bin/bash
# Installer. Run as a REGULAR user (it asks for sudo itself):  ./install.sh      Dry run (changes nothing):  ./install.sh --dry-run
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"; SRC=$PWD
DRY=0; case "${1:-}" in --dry-run|--nanecisto) DRY=1;; esac
BASALT_REPO=https://github.com/FahadAlAlawi/Basalt-RTX40; BASALT_REV=e338021
OWUI_VER=0.14.3
MODEL_URL=https://huggingface.co/svpak/Qwen4-35B-A3B-Abliterated-STQ-2.25bpw-8GB-Basalt/resolve/main
MODEL_FILE=Qwen4-35B-A3B-orcarouter-abl-STQ-2.25bpw.basalt
MODEL_SHA=36d469dce8369f365af56e94124ca03b262628100f789571bffb0797894c57b2
MODEL_DIR=/opt/ai/models/basalt-qwen4-35b-a3b
CONF=$HOME/.config/nova-server.env
. komponenty/spolocne.sh; . komponenty/zaloha.sh
USER=${USER:-$(id -un)}
[ "$(id -u)" != 0 ] || { echo "Do not run with sudo."; exit 1; }
over_existujucu

krok "0/8 Missing basics"
command -v curl >/dev/null || { ano "Install curl?" && run sudo apt-get install -y curl; }
WSL=0; grep -qi microsoft /proc/sys/kernel/osrelease && WSL=1
if [ $WSL = 1 ]; then
  echo "  Windows (WSL2): the NVIDIA driver belongs in Windows, do not install one inside Ubuntu."
  echo "  Check free disk space in Windows too, WSL shows the size of the virtual disk."
  [ -d /run/systemd/system ] || { echo "  systemd is missing: add [boot] and systemd=true to /etc/wsl.conf, then run 'wsl --shutdown' in Windows."; [ $DRY = 1 ] || exit 1; }
  case $SRC in /mnt/*) echo "  Move the project to your Ubuntu home folder (cd ~), not a Windows drive."; [ $DRY = 1 ] || exit 1;; esac
elif ! command -v nvidia-smi >/dev/null && ano "NVIDIA driver is missing. Install the recommended one (ubuntu-drivers)? Then reboot and run again."; then run sudo ubuntu-drivers install; fi
export PATH="$HOME/.local/bin:$PATH"
if ! command -v uv >/dev/null && ano "uv is missing. Install it from https://astral.sh/uv/install.sh?"; then run sh -c 'curl -LsSf https://astral.sh/uv/install.sh | sh'; fi
if ! ls -d /usr/local/cuda-13* >/dev/null 2>&1; then
  echo "CUDA Toolkit 13 is missing. Get the link to the .run installer at https://developer.nvidia.com/cuda-downloads (Linux, x86_64, runfile local; on Windows/WSL choose the WSL-Ubuntu distribution)."
  if [ $DRY = 0 ]; then u=$(odkaz "CUDA 13 (.run)"); if [ -n "$u" ]; then curl -fL -o /tmp/cuda.run "$u" && sudo sh /tmp/cuda.run --silent --toolkit || echo "  CUDA was not installed"; rm -f /tmp/cuda.run; fi; fi
fi

krok "1/8 Checking the computer"
zle=0
chyba() { echo "  ERROR: $1"; zle=1; }
[ "$(uname -sm)" = "Linux x86_64" ] || chyba "Linux x86_64 is required"
if command -v nvidia-smi >/dev/null; then
  G=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits | head -1); echo "  GPU: $G MiB"
  [ "${G##*, }" -ge 7900 ] || chyba "the GPU has less than 8 GB"
  echo "$G" | grep -qE "RTX 40|Ada" || echo "  WARNING: Basalt-RTX40 targets RTX 40 (Ada); it may not work on this GPU"
else chyba "NVIDIA driver is missing (nvidia-smi)"; fi
RAM=$(awk '/MemTotal/{print int($2/1048576)}' /proc/meminfo); echo "  RAM: $RAM GB"; [ "$RAM" -ge 28 ] || echo "  WARNING: tested with 30 GB RAM"
DISK=$(df --output=avail -BG /opt | tail -1 | tr -dc 0-9); echo "  free space in /opt: $DISK GB"; [ "$DISK" -ge 60 ] || chyba "at least 60 GB is required"
CUDA=$(ls -d /usr/local/cuda-13* 2>/dev/null | sort -V | tail -1 || true)
[ -n "$CUDA" ] && echo "  CUDA: $CUDA" || chyba "CUDA Toolkit 13 is missing (https://developer.nvidia.com/cuda-downloads)"
command -v uv >/dev/null && echo "  uv: yes" || chyba "uv is missing (https://docs.astral.sh/uv/getting-started/installation/)"
if [ $zle = 1 ]; then [ $DRY = 1 ] && echo "  (dry run, continuing)" || { echo "Fix the errors and run again."; exit 1; }; fi
CUDA=${CUDA:-/usr/local/cuda-13.5}

krok "2/8 System packages"
if ano "Install with apt: bubblewrap ripgrep git curl cmake ninja-build g++ python3-venv cron?"; then
  run sudo apt-get update; run sudo apt-get install -y bubblewrap ripgrep git curl cmake ninja-build g++ python3-venv cron; fi
if [ $DRY = 0 ] && ! bwrap --unshare-all --ro-bind / / true 2>/dev/null; then echo "  WARNING: bwrap (command sandbox) does not work; check AppArmor / user namespaces."; fi

krok "3/8 Configuration"
if [ -f "$CONF" ]; then echo "  $CONF already exists, leaving it unchanged"; else
  IPS=$(hostname -I 2>/dev/null | tr ' ' '\n' | grep -v : | paste -sd, - || true)
  H="$(hostname)${IPS:+,$IPS}"; echo "  addresses: $H"
  SIGN=0; ano "Allow sign-up of new accounts? (anyone who can open the page can create one)" && SIGN=1
  if [ $DRY = 0 ]; then mkdir -p "$HOME/.config"; sed "s|^NOVA_HOSTS=.*|NOVA_HOSTS=$H|; s|^NOVA_CUDA=.*|NOVA_CUDA=$CUDA|; s|^NOVA_SIGNUP=0|NOVA_SIGNUP=$SIGN|; s|[[:space:]]*#.*||" config.example.env > "$CONF"; fi
fi

zalohuj   # existing files are saved before the first one is replaced

krok "4/8 Basalt (model engine, MIT licence, $BASALT_REPO)"
if ano "Download and build Basalt-RTX40 (revision $BASALT_REV)?"; then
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

krok "5/8 Model Qwen4-35B-A3B (25.5 GB)"
cat <<T
  PLEASE CONFIRM: this is a MODIFIED model with safety restrictions removed (abliterated / uncensored),
  quantized STQ 2.25 bpw, Apache-2.0 licence according to its model card.
  Source: ${MODEL_URL%/resolve/main}
  The model gets tools to read and edit files and to run commands in your projects.
  Read the model card. You are responsible for how you use the model.
T
if ano "Do you agree and want to download this model?"; then
  run sudo mkdir -p "$MODEL_DIR"; run sudo chown "$USER" "$MODEL_DIR"
  for f in README.md LICENSE NOTICE; do run curl -fsSL -o "$MODEL_DIR/$f" "$MODEL_URL/$f" || true; done
  stiahni "$MODEL_DIR/$MODEL_FILE" "$MODEL_SHA" "$MODEL_URL/$MODEL_FILE" || true
else
  echo "  Skipped. Put the path to your own .basalt model in $CONF (NOVA_MODEL=...)."
fi

krok "6/8 Open WebUI $OWUI_VER (web interface, Open WebUI licence)"
if [ -d /opt/ai/open-webui/venv ]; then echo "  /opt/ai/open-webui/venv already exists, leaving it unchanged"
elif ano "Install Open WebUI into /opt/ai/open-webui?"; then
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

krok "Add-ons - none are needed for the base system; each one asks first, Enter = no"
[ -e "$HOME/basalt-rtx40-viac" ] || run ln -s "$HOME/basalt-rtx40" "$HOME/basalt-rtx40-viac"
DRY=$DRY bash komponenty/hermes.sh || echo "  Hermes was not fully installed."
if ano "Install REA (program and firmware analysis: Ghidra, Java, Node; about 3 GB)?"; then
  run sudo apt-get install -y unzip openssl
  if run sudo bash "$SRC/komponenty/rea.sh"; then run sudo bash "$HOME/basalt-rtx40/stav/pripoj-rea.sh"; else echo "  REA was not installed, see the output above"; fi
fi
SIET_U=0; ano "May REGULAR accounts also enable network access for their commands (this reaches your home network too)?" && SIET_U=1
[ $DRY = 1 ] || sed -i "s/^NOVA_USERS_NETWORK=.*/NOVA_USERS_NETWORK=$SIET_U/" "$CONF"

krok "7/8 Services (tools, status, learning)"
run python3 -m venv "$HOME/qwen-most/testenv"; run "$HOME/qwen-most/testenv/bin/pip" install -q pytest
run mkdir -p "$HOME/.config/systemd/user"; run cp systemd/most.service systemd/samoucenie.service "$HOME/.config/systemd/user/"
run sudo loginctl enable-linger "$USER"; run systemctl --user daemon-reload; run systemctl --user enable --now most
if ano "Enable self-learning (suggest mode: it only proposes lessons)?"; then run systemctl --user enable --now samoucenie; fi
if [ $DRY = 0 ]; then
  ( crontab -l 2>/dev/null | grep -v -E "basalt-rtx40/(zapni.sh|stav/zapni-stav.sh)" || true
    echo "@reboot sleep 30; $HOME/basalt-rtx40/stav/zapni-stav.sh >/dev/null 2>&1"
    echo "@reboot sleep 60; $HOME/basalt-rtx40/zapni.sh >/dev/null 2>&1" ) | crontab -
fi
run "$HOME/basalt-rtx40/stav/zapni-stav.sh"; run "$HOME/basalt-rtx40/zapni.sh" || echo "  The model did not start, see ~/nova-agent/basalt40/server.log"

krok "8/8 Part one done"
echo "1. Open http://$(hostname):8080 (or the server IP) and create the FIRST account - that is the main administrator. You type the password only there."
echo "2. Wait until the page reloads by itself (it connects the models)."
echo "3. Then run: bash dokonci.sh"
echo "If something failed or was skipped, run the installer again - it skips or re-checks finished steps."
[ $EXISTUJE = 0 ] || echo "This was an update: reboot the server so that running services load the new files."
