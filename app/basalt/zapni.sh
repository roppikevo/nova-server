#!/bin/bash
# Starts the model with Basalt on port 18092. Settings: ~/.config/nova-server.env
set -a; . "$HOME/.config/nova-server.env"; set +a
L="$HOME/nova-agent/basalt40"; mkdir -p "$L"
curl -sf http://127.0.0.1:18092/health >/dev/null && { echo "already running"; exit 0; }
[ -f "$NOVA_MODEL" ] || { echo "Model not found: $NOVA_MODEL"; exit 1; }
cd "$HOME/basalt-rtx40"; export LD_LIBRARY_PATH="$NOVA_CUDA/lib64"
A=(); IFS=, read -ra H <<< "$NOVA_HOSTS"; for h in "${H[@]}" host.docker.internal; do [ -n "$h" ] && A+=(--allowed-host "$h"); done
setsid nohup bin/basalt serve "$NOVA_MODEL" --host "$NOVA_MODEL_BIND" --port 18092 --alias qwen4 --api-key-file "$HOME/basalt-rtx40/api.key" "${A[@]}" $NOVA_MODEL_ARGS </dev/null >> "$L/server.log" 2>&1 &
echo $! > "$L/pid"; echo "started, loading takes about a minute"
