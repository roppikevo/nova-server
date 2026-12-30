# Spolocne funkcie instalatora (nacitava sa cez "."). DRY=1 = nanecisto.
DRY=${DRY:-0}
run() { if [ "$DRY" = 1 ]; then echo "  [nanecisto] $*"; else "$@"; fi; }
ano() { local o; [ "$DRY" = 1 ] && { echo "$1 [a/N] (nanecisto: a)"; return 0; }; read -rp "$1 [a/N] " o </dev/tty; [[ $o =~ ^[aAyY] ]]; }
odkaz() { local o; read -rp "  $1
  Vloz priamy odkaz (Enter = preskocit): " o </dev/tty; echo "$o"; }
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
# stiahni <ciel> <sha256|-> <adresa> : overi odtlacok; ked sa nenajde alebo nesedi, vypyta novy odkaz
stiahni() {
  local ciel=$1 sha=$2 url=$3 vlastny=0
  [ "$DRY" = 1 ] && { echo "  [nanecisto] stiahnut $url -> $ciel"; return 0; }
  [ "$sha" != - ] || sha=$(sha_hf "$url")
  mkdir -p "$(dirname "$ciel")"
  while true; do
    if [ -f "$ciel" ] && { [ "$sha" = - ] || echo "$sha  $ciel" | sha256sum -c --status; }; then echo "  OK $(basename "$ciel")"; return 0; fi
    echo "  stahujem $(basename "$ciel")"
    if curl -fL -C - --retry 5 -o "$ciel.cast" "$url"; then
      if [ "$vlastny" = 0 ] && [ "$sha" != - ] && ! echo "$sha  $ciel.cast" | sha256sum -c --status; then
        echo "  Odtlacok nesedi."; rm -f "$ciel.cast"
      else mv "$ciel.cast" "$ciel"; [ "$vlastny" = 1 ] && { echo "  (vlastny odkaz - odtlacok sa neoveruje)"; sha=-; }; continue; fi
    fi
    url=$(odkaz "Subor $(basename "$ciel") sa nepodarilo ziskat z: $url"); [ -n "$url" ] || { echo "  PRESKOCENE: $(basename "$ciel")"; return 1; }
    vlastny=1; rm -f "$ciel.cast"
  done
}
# klon <adresa> <priecinok> <verzia>
klon() {
  local url=$1 d=$2 rev=$3
  [ "$DRY" = 1 ] && { echo "  [nanecisto] git clone $url ($rev) -> $d"; return 0; }
  while [ ! -d "$d/.git" ]; do
    git clone "$url" "$d" && break; rm -rf "$d"
    url=$(odkaz "Repozitar sa nepodarilo stiahnut: $url"); [ -n "$url" ] || return 1
  done
  git -C "$d" checkout -q "$rev" || { echo "  Verziu $rev repozitar nema."; ano "  Pouzit najnovsiu verziu (neotestovana)?"; }
}
