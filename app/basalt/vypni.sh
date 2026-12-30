#!/bin/bash
# Stops only this Basalt instance and frees the GPU
P=$(pgrep -u "$(id -u)" -f -- '--port 18092 --alias qwen4'); [ -n "$P" ] || { echo "not running"; exit 0; }
kill $P; for i in $(seq 1 30); do pgrep -u "$(id -u)" -f -- '--port 18092 --alias qwen4' >/dev/null || { echo "stopped"; exit 0; }; sleep 1; done; echo "still stopping"
