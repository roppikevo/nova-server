#!/bin/bash
# Video (Wan 2.2) via ComfyUI in ~/video-wan; model files are listed in modely.txt
cd "$(dirname "$(readlink -f "$0")")"; . ./spolocne.sh
krok "Video: ComfyUI v0.50.0 + ComfyUI-GGUF (GPL-3.0 / Apache-2.0), PyTorch cu130"
GB=$(awk -F'|' '$1=="Video-Wan2.2"{s+=$3}END{printf "%.0f", s/1e9}' modely.txt)
ano "Install video generation (models $GB GB + PyTorch and ComfyUI)?" || exit 0
Z=$HOME/video-wan; run mkdir -p "$Z/videa"; run cp ../app/video-wan/video.py "$Z/"
klon https://github.com/comfyanonymous/ComfyUI "$Z/ComfyUI" v0.50.0 || exit 0
klon https://github.com/city96/ComfyUI-GGUF "$Z/ComfyUI/custom_nodes/ComfyUI-GGUF" 6ea2651e7df66d7585f6ffee804b20e92fb38b8a || exit 0
[ -d "$Z/venv" ] || run uv venv -q --python 3.12 "$Z/venv"
export UV_HTTP_TIMEOUT=600 VIRTUAL_ENV=$Z/venv
run uv pip install -q torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu130
run uv pip install -q -r "$Z/ComfyUI/requirements.txt" -r "$Z/ComfyUI/custom_nodes/ComfyUI-GGUF/requirements.txt"
run sudo mkdir -p /opt/ai/models/wan22-14b; run sudo chown -R "$USER" /opt/ai/models/wan22-14b
while IFS='|' read -r g ciel vel sha url <&3; do
  [ "$g" = Video-Wan2.2 ] || continue
  stiahni "${ciel/#\~/$HOME}" "$sha" "$url" || echo "  Video will not work without this file."
done 3< modely.txt
