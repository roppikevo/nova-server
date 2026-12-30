#!/bin/bash
# llama.cpp + more models (the switcher shows them in the web UI)
cd "$(dirname "$(readlink -f "$0")")"; . ./spolocne.sh
CUDA=${NOVA_CUDA:-/usr/local/cuda-13.5}; L=/opt/ai/llama.cpp
krok "llama.cpp (MIT) - engine for .gguf models, port 8081"
if ! ano "Install more models (llama.cpp + a model selection)?"; then exit 0; fi
if ano "Install llama.cpp into $L? (no = it is already there)"; then
  run sudo mkdir -p "$L" /opt/ai/models /etc/ai; run sudo chown "$USER" "$L" /opt/ai/models
  klon https://github.com/ggml-org/llama.cpp.git "$L" d30500b83b0f3e39bf7679d94649b559408da892 &&
  run cmake -S "$L" -B "$L/build" -DCMAKE_BUILD_TYPE=Release -DGGML_CUDA=ON -DCMAKE_CUDA_COMPILER="$CUDA/bin/nvcc" &&
  run cmake --build "$L/build" -j "$(nproc)" --target llama-server
fi
krok "Models (most are abliterated - restrictions removed; read the model cards)"
run sudo mkdir -p /opt/ai/models; run sudo chown "$USER" /opt/ai/models
declare -A CHCEM; INI=$(mktemp)
printf 'version = 1\n\n[*]\nc = 32768\nn-gpu-layers = 24\nthreads = 8\nthreads-batch = 8\nflash-attn = on\nparallel = 1\ncache-type-k = q4_0\ncache-type-v = q4_0\njinja = true\n' > "$INI"
while IFS='|' read -r g ciel vel sha url <&3; do
  [[ $g == \#* || -z $g || $g == Video-* ]] && continue
  ciel=${ciel/#\~/$HOME}
  if [ -z "${CHCEM[$g]:-}" ]; then
    GB=$(awk -F'|' -v g="$g" '$1==g{s+=$3}END{printf "%.1f", s/1e9}' modely.txt)
    ano "Download $g ($GB GB) from ${url%/resolve/*}?" && CHCEM[$g]=a || CHCEM[$g]=n
  fi
  [ "${CHCEM[$g]}" = a ] || continue
  stiahni "$ciel" "$sha" "$url" || CHCEM[$g]=chyba
done 3< modely.txt
for g in OxCoder-9B NaNovel-9B Devstral-Small-2-24B Qwen3-14B Qwen3.8-27B Qwen3.5-9B Qwen3.6-35B-A3B; do
  [ "${CHCEM[$g]:-}" = a ] || continue
  f=$(awk -F'|' -v g="$g" '$1==g{print $2}' modely.txt)
  printf '\n[%s]\nmodel = %s\n' "$g" "$f" >> "$INI"
  case $g in
    OxCoder-9B) printf 'ctx-size = 8192\nload-on-startup = false\n' >> "$INI";;
    Devstral*) printf 'threads = 16\nthreads-batch = 16\nn-gpu-layers = 21\nctx-size = 16384\n' >> "$INI";;
    Qwen3.6*) printf 'n-gpu-layers = 0\nctx-size = 8192\n' >> "$INI";;
  esac
done
while ano "Add your own .gguf model from a link?"; do
  [ "$DRY" = 1 ] && break
  read -rp "  Model name: " n </dev/tty; u=$(odkaz "Model $n"); [ -n "$u" ] && [[ $n =~ ^[A-Za-z0-9._-]+$ ]] || continue
  stiahni "/opt/ai/models/$n/$n.gguf" - "$u" && printf '\n[%s]\nmodel = /opt/ai/models/%s/%s.gguf\n' "$n" "$n" "$n" >> "$INI"
done
if [ -x "$L/build/bin/llama-server" ] || [ "$DRY" = 1 ]; then
  run sudo mkdir -p /etc/ai
  if [ -f /etc/ai/models.ini ]; then echo "  /etc/ai/models.ini exists, leaving it unchanged"; else run sudo install -m 644 "$INI" /etc/ai/models.ini; fi
  run sudo install -m 644 ../systemd/llama-server.service /etc/systemd/system/llama-server.service
  run sudo sed -i "s/^User=.*/User=$USER/; s|/usr/local/cuda-13.5|$CUDA|" /etc/systemd/system/llama-server.service
  run sudo systemctl daemon-reload; run sudo systemctl enable --now llama-server
fi
rm -f "$INI"
