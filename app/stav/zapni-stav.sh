#!/bin/bash
# Starts the status service on port 18093
pgrep -u "$(id -u)" -f 'basalt-rtx40/stav/stav.py' >/dev/null && { echo "status service already running"; exit 0; }
set -a; [ -f "$HOME/.config/nova-server.env" ] && . "$HOME/.config/nova-server.env"; set +a
mkdir -p "$HOME/nova-agent/basalt40"
setsid nohup python3 "$HOME/basalt-rtx40/stav/stav.py" </dev/null >> "$HOME/nova-agent/basalt40/stav.log" 2>&1 &
echo "status service started"
