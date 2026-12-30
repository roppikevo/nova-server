#!/bin/bash
# Vypne len tento Basalt a uvolni kartu
P=$(pgrep -u "$(id -u)" -f -- '--port 18092 --alias qwen4'); [ -n "$P" ] || { echo "nebezi"; exit 0; }
kill $P; for i in $(seq 1 30); do pgrep -u "$(id -u)" -f -- '--port 18092 --alias qwen4' >/dev/null || { echo "vypnute"; exit 0; }; sleep 1; done; echo "este sa vypina"
