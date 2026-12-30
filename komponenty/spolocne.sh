# Shared installer functions (loaded with "."). DRY=1 = dry run.
DRY=${DRY:-0}
run() { if [ "$DRY" = 1 ]; then echo "  [dry run] $*"; else "$@"; fi; }
ano() { local o; [ "$DRY" = 1 ] && { echo "$1 [y/N] (dry run: y)"; return 0; }; read -rp "$1 [y/N] " o </dev/tty; [[ $o =~ ^[yYaA] ]]; }
odkaz() { local o; read -rp "  $1
  Paste a direct link (Enter = skip): " o </dev/tty; echo "$o"; }
krok() { echo; echo "=== $*"; }
sha_hf() { python3 - "$1" <<'P'
import sys,re,json,urllib.request
m=re.match(r"https://huggingface\.co/([^/]+/[^/]+)/resolve/main/(.+)",sys.argv[1])
try:
    t=json.load(urllib.request.urlopen(f"https://huggingface.co/api/models/{m[1]}/tree/main?recursive=true",timeout=30))
    print(next((x.get("lfs") or {}).get("oid","-") for x in t if x["path"]==m[2]))
except Exception: print("-")
P
}
# stiahni <target> <sha256|-> <url> : download and verify; asks for a new link if missing or the checksum differs
stiahni() {
  local ciel=$1 sha=$2 url=$3 vlastny=0
  [ "$DRY" = 1 ] && { echo "  [dry run] download $url -> $ciel"; return 0; }
  [ "$sha" != - ] || sha=$(sha_hf "$url")
  mkdir -p "$(dirname "$ciel")"
  while true; do
    if [ -f "$ciel" ] && { [ "$sha" = - ] || echo "$sha  $ciel" | sha256sum -c --status; }; then echo "  OK $(basename "$ciel")"; return 0; fi
    echo "  downloading $(basename "$ciel")"
    if curl -fL -C - --retry 5 -o "$ciel.cast" "$url"; then
      if [ "$vlastny" = 0 ] && [ "$sha" != - ] && ! echo "$sha  $ciel.cast" | sha256sum -c --status; then
        echo "  Checksum mismatch."; rm -f "$ciel.cast"
      else mv "$ciel.cast" "$ciel"; [ "$vlastny" = 1 ] && { echo "  (your own link - checksum is not verified)"; sha=-; }; continue; fi
    fi
    url=$(odkaz "Could not get $(basename "$ciel") from: $url"); [ -n "$url" ] || { echo "  SKIPPED: $(basename "$ciel")"; return 1; }
    vlastny=1; rm -f "$ciel.cast"
  done
}
# klon <url> <folder> <revision>
klon() {
  local url=$1 d=$2 rev=$3
  [ "$DRY" = 1 ] && { echo "  [dry run] git clone $url ($rev) -> $d"; return 0; }
  if [ ! -d "$d/.git" ] && [ -n "$(ls -A "$d" 2>/dev/null)" ]; then
    echo "  $d already exists and is not a git copy. Leaving it unchanged; move it away and run again."; return 1; fi
  while [ ! -d "$d/.git" ]; do
    git clone "$url" "$d" && break      # git removes its own unfinished copy
    url=$(odkaz "Could not clone the repository: $url"); [ -n "$url" ] || return 1
  done
  git -C "$d" checkout -q "$rev" || { echo "  The repository has no revision $rev."; ano "  Use the latest revision (untested)?"; }
}
