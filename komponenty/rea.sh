#!/bin/bash
# REA (MCP server for program analysis) + Ghidra and firmware unpacking. Run with sudo.
# Sources: psyb0t/docker-reverse-engineer-anything (WTFPL), morluto/rea (MIT), NationalSecurityAgency/ghidra (Apache-2.0).
set -Eeuo pipefail
HERE=$(dirname "$(readlink -f "$0")"); . "$HERE/spolocne.sh"
[[ $EUID -eq 0 ]] || { echo "Run with sudo."; exit 1; }
OWNER_USER=${SUDO_USER:?run with sudo as a regular user}
DRA_REPO="https://github.com/psyb0t/docker-reverse-engineer-anything.git"
DRA_TAG="v0.1.3"
DRA_COMMIT="e7b7fcedcfcb68bf91509915fc6842f6fcf45056"
JADX_MCP_VERSION="0.7.1"
JADX_MCP_SHA256="6e5eacf500b64292bfb73c49797c1958f6ee44646e43e868039ae7feb573ff75"
APKTOOL_VERSION="3.0.3"
APKTOOL_SHA256="dbf930b076c6b9be08d57c449cacefc3bdd6b71ebd59b3066fc0e1f5b14f9423"
NODE_MAJOR="24"; NODE_MIN="24.15.0"
JDK_MAJOR="21"

BASE=/opt/ai/rea; RT=$BASE/runtime; TOOLS=$BASE/tools; APP=$BASE/app; SRC=$BASE/src
TARGETS=$BASE/targets; RHOME=$BASE/home; RTOOLS=$BASE/rea-tools; ENV_FILE=$BASE/.env; NAST=$BASE/nastroje
UNIT=/etc/systemd/system/rea.service; SVC_USER=rea; PORT=18000
log() { printf '\n==> %s\n' "$*"; }; ok() { echo "   OK  $*"; }; die() { echo "STOP: $*" >&2; exit 1; }
for c in curl python3 openssl git tar sha256sum unzip; do command -v $c >/dev/null || die "Missing command $c"; done
id $SVC_USER >/dev/null 2>&1 || useradd --system --home-dir $RHOME --no-create-home --shell /usr/sbin/nologin --user-group $SVC_USER
install -d -m 755 /opt/ai $BASE $RT $TOOLS $TOOLS/jadx $TOOLS/apktool $TOOLS/bin $NAST $NAST/bin $NAST/skripty
install -d -m 750 -o $SVC_USER -g $SVC_USER $RHOME $RTOOLS
install -d -m 2750 -o "$OWNER_USER" -g $SVC_USER $TARGETS
[ -s $ENV_FILE ] || { umask 077; echo "REA_BRIDGE_TOKEN=$(openssl rand -hex 32)" > $ENV_FILE; umask 022; }
# ---------------------------------------------------------------- 3. Node.js 24 (verified with SHASUMS256)
log "3. Node.js $NODE_MAJOR"
NODE_OK=0
if [[ -x "$RT/node/bin/node" ]]; then
  V="$("$RT/node/bin/node" -p process.versions.node)"
  python3 -c "import sys;a=[int(x) for x in sys.argv[1].split('.')];b=[int(x) for x in sys.argv[2].split('.')];sys.exit(0 if a>=b and a[0]==$NODE_MAJOR else 1)" "$V" "$NODE_MIN" && NODE_OK=1
fi
if [[ $NODE_OK -eq 0 ]]; then
  W="$(mktemp -d)"
  curl -fsSL --proto '=https' "https://nodejs.org/dist/latest-v${NODE_MAJOR}.x/SHASUMS256.txt" -o "$W/SHASUMS256.txt"
  F="$(grep -oE "node-v${NODE_MAJOR}\.[0-9]+\.[0-9]+-linux-x64\.tar\.xz" "$W/SHASUMS256.txt" | head -1)"
  [[ -n "$F" ]] || die "Node $NODE_MAJOR linux-x64 not found in SHASUMS256."
  curl -fsSL --proto '=https' "https://nodejs.org/dist/latest-v${NODE_MAJOR}.x/$F" -o "$W/$F"
  (cd "$W" && grep " $F\$" SHASUMS256.txt | sha256sum -c -) || die "Node checksum mismatch."
  rm -rf "$RT/node.new"; mkdir -p "$RT/node.new"
  tar -xJf "$W/$F" -C "$RT/node.new" --strip-components=1
  rm -rf "$RT/node"; mv "$RT/node.new" "$RT/node"; rm -rf "$W"
fi
chown -R root:root "$RT/node"
ok "node $("$RT/node/bin/node" -v)"

# ---------------------------------------------------------------- 4. JDK 21 (Eclipse Temurin, checksum verified via Adoptium API)
log "4. JDK $JDK_MAJOR (Temurin)"
if [[ ! -x "$RT/jdk/bin/javac" ]] || ! "$RT/jdk/bin/java" -version 2>&1 | grep -q "\"$JDK_MAJOR\."; then
  W="$(mktemp -d)"
  curl -fsSL --proto '=https' "https://api.adoptium.net/v3/assets/latest/${JDK_MAJOR}/hotspot?os=linux&architecture=x64&image_type=jdk&vendor=eclipse" -o "$W/a.json"
  read -r JDK_URL JDK_SHA JDK_NAME < <(python3 -c '
import json,sys
a=json.load(open(sys.argv[1]))[0]["binary"]["package"]
print(a["link"],a["checksum"],a["name"])' "$W/a.json")
  [[ "$JDK_URL" == https://github.com/adoptium/* ]] || die "Unexpected JDK URL: $JDK_URL"
  curl -fsSL --proto '=https' "$JDK_URL" -o "$W/$JDK_NAME"
  echo "$JDK_SHA  $W/$JDK_NAME" | sha256sum -c - || die "JDK checksum mismatch."
  rm -rf "$RT/jdk.new"; mkdir -p "$RT/jdk.new"
  tar -xzf "$W/$JDK_NAME" -C "$RT/jdk.new" --strip-components=1
  rm -rf "$RT/jdk"; mv "$RT/jdk.new" "$RT/jdk"; rm -rf "$W"
fi
chown -R root:root "$RT/jdk"
ok "java $("$RT/jdk/bin/java" -version 2>&1 | head -1)"

# ---------------------------------------------------------------- 5. JADX headless MCP + Apktool (pins from the Dockerfile)
log "5. JADX MCP $JADX_MCP_VERSION and Apktool $APKTOOL_VERSION"
fetch_pinned() { # url dest sha
  if [[ -f "$2" ]] && echo "$3  $2" | sha256sum -c - >/dev/null 2>&1; then return 0; fi
  curl -fsSL --proto '=https' --tlsv1.2 -o "$2.tmp" "$1"
  echo "$3  $2.tmp" | sha256sum -c - >/dev/null || { rm -f "$2.tmp"; die "SHA-256 mismatch: $1"; }
  mv "$2.tmp" "$2"
}
JADX_JAR="$TOOLS/jadx/jadx-headless-mcp-${JADX_MCP_VERSION}-all.jar"
fetch_pinned "https://github.com/1013503897/jadx-headless-mcp/releases/download/v${JADX_MCP_VERSION}/jadx-headless-mcp-${JADX_MCP_VERSION}-all.jar" "$JADX_JAR" "$JADX_MCP_SHA256"
fetch_pinned "https://github.com/iBotPeaches/Apktool/releases/download/v${APKTOOL_VERSION}/apktool_${APKTOOL_VERSION}.jar" "$TOOLS/apktool/apktool.jar" "$APKTOOL_SHA256"
cat > "$TOOLS/bin/apktool" <<EOF
#!/bin/sh
exec "$RT/jdk/bin/java" -jar "$TOOLS/apktool/apktool.jar" "\$@"
EOF
chmod 755 "$TOOLS/bin/apktool"; chown -R root:root "$TOOLS"
ok "jadx-headless-mcp and apktool verified by SHA-256"

# ---------------------------------------------------------------- 6. HTTP bridge + rea-agents (same as the Dockerfile)
log "6. Bridge $DRA_TAG + rea-agents"
export PATH="$RT/node/bin:$PATH"
export COREPACK_HOME="$RT/corepack" COREPACK_ENABLE_DOWNLOAD_PROMPT=0 COREPACK_ENABLE_AUTO_PIN=0
if [[ ! -d "$SRC/.git" ]]; then rm -rf "$SRC"; git clone -q "$DRA_REPO" "$SRC"; fi
git -C "$SRC" fetch -q --tags origin
git -C "$SRC" -c advice.detachedHead=false checkout -q -f "$DRA_TAG"
[[ "$(git -C "$SRC" rev-parse HEAD)" == "$DRA_COMMIT" ]] || die "Tag $DRA_TAG does not match commit $DRA_COMMIT."
grep -q '"rea-agents": "6.4.0"' "$SRC/package.json" || die "package.json does not contain rea-agents 6.4.0."
PM="$(node -p 'require(process.argv[1]).packageManager' "$SRC/package.json")"
corepack install -g "$PM" >/dev/null
corepack enable --install-directory "$RT/node/bin" pnpm
PNPM="$RT/node/bin/pnpm"
[[ "$("$PNPM" --version)" == "${PM#pnpm@}" ]] || [[ "${PM#pnpm@}" == "$("$PNPM" --version)+"* ]] || die "pnpm version does not match $PM"
STAMP="$APP/.built-from"
if [[ "$(cat "$STAMP" 2>/dev/null)" != "$DRA_COMMIT" ]]; then
  B="$(mktemp -d)"; cp -a "$SRC/." "$B/"; rm -rf "$B/.git"
  export npm_config_store_dir="$RT/pnpm-store"
  (cd "$B" && "$PNPM" install --frozen-lockfile --ignore-scripts >/dev/null && "$PNPM" build >/dev/null)
  rm -rf "$APP.new"; mkdir -p "$APP.new"
  cp "$SRC/package.json" "$SRC/pnpm-lock.yaml" "$SRC/pnpm-workspace.yaml" "$APP.new/"
  cp -a "$B/dist" "$APP.new/dist"
  (cd "$APP.new" && "$PNPM" install --prod --frozen-lockfile --ignore-scripts >/dev/null)
  echo "$DRA_COMMIT" > "$APP.new/.built-from"
  rm -rf "$APP"; mv "$APP.new" "$APP"; rm -rf "$B"
fi
chown -R root:root "$APP" "$SRC" "$RT"
[[ -x "$APP/node_modules/.bin/rea" ]] || die "Missing $APP/node_modules/.bin/rea"
ok "bridge $DRA_TAG ($DRA_COMMIT), rea $(sudo -u "$SVC_USER" HOME="$RHOME" PATH="$APP/node_modules/.bin:$RT/node/bin:$PATH" rea --version 2>/dev/null | head -1)"

log "7. rea.service"
cat > $UNIT <<EOF
[Unit]
Description=REA (Reverse Engineer Anything) MCP bridge (127.0.0.1:$PORT)
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=$SVC_USER
Group=$SVC_USER
WorkingDirectory=$TARGETS
EnvironmentFile=$ENV_FILE
Environment=NODE_ENV=production
Environment=HOME=$RHOME
Environment=JAVA_HOME=$RT/jdk
Environment=PATH=$APP/node_modules/.bin:$RT/node/bin:$RT/jdk/bin:$TOOLS/bin:/usr/bin:/bin
Environment=REA_JADX_MCP_JAR=$JADX_JAR
Environment=REA_APKTOOL_COMMAND=$TOOLS/bin/apktool
Environment=REA_TOOLS_DIR=$RTOOLS
Environment=REA_BRIDGE_HOST=127.0.0.1
Environment=REA_BRIDGE_PORT=$PORT
Environment=REA_BRIDGE_PATH=/mcp
Environment=REA_BRIDGE_WORKDIR=$TARGETS
Environment=REA_BRIDGE_ALLOWED_HOSTS=127.0.0.1,localhost
ExecStart=$RT/node/bin/node $APP/dist/main.js
Restart=always
RestartSec=5

# --- resource limits (like --memory=6g --cpus=4 --pids-limit=512)
MemoryMax=6G
MemoryHigh=5G
CPUQuota=400%
CPUWeight=20
Nice=10
IOSchedulingClass=idle
IOWeight=10
TasksMax=512
OOMScoreAdjust=500

# --- isolation (replaces a read-only container, cap-drop=ALL, no-new-privileges)
NoNewPrivileges=yes
CapabilityBoundingSet=
AmbientCapabilities=
ProtectSystem=strict
ProtectHome=yes
ReadWritePaths=$RHOME $RTOOLS
PrivateTmp=yes
PrivateDevices=yes
ProtectKernelTunables=yes
ProtectKernelModules=yes
ProtectKernelLogs=yes
ProtectControlGroups=yes
ProtectClock=yes
ProtectHostname=yes
RestrictSUIDSGID=yes
RestrictRealtime=yes
RestrictNamespaces=yes
LockPersonality=yes
SystemCallArchitectures=native
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
UMask=0077

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload; systemctl enable --now rea.service; ok "rea.service (127.0.0.1:$PORT)"

# ghub <repo> <tag|latest> <filename pattern> : asset URL from a GitHub release
ghub() { local t="tags/$2"; [ "$2" = latest ] && t=latest; curl -fsSL "https://api.github.com/repos/$1/releases/$t" 2>/dev/null | python3 -c 'import json,sys,re;print(next(a["browser_download_url"] for a in json.load(sys.stdin)["assets"] if re.search(sys.argv[1],a["name"])))' "$3" 2>/dev/null || true; }
log "8. Ghidra 12.1.4"
if [ ! -d $NAST/ghidra-12.1.4 ]; then
  u=$(ghub NationalSecurityAgency/ghidra Ghidra_12.1.4_build '^ghidra_12\.1\.4_PUBLIC.*\.zip$'); [ -n "$u" ] || u=$(odkaz "Ghidra 12.1.4 (zip) not found.")
  if [ -n "$u" ]; then W=$(mktemp -d); if stiahni $W/g.zip - "$u"; then unzip -q $W/g.zip -d $W; mv $W/ghidra_* $NAST/ghidra-12.1.4; fi; rm -rf $W; fi
fi
install -m 644 "$HERE/../app/rea/ReaExport.java" $NAST/skripty/
log "9. Unpacking (unblob)"
apt-get install -y -q p7zip-full unar lz4 lzop lziprecover erofs-utils squashfs-tools cabextract android-sdk-libsparse-utils e2fsprogs || true
U=$(command -v uv || echo "$(getent passwd "$OWNER_USER" | cut -d: -f6)/.local/bin/uv")
if [ -x "$U" ]; then
  export UV_PYTHON_INSTALL_DIR=$NAST/python
  [ -x $NAST/unblob/bin/python ] || "$U" venv -q --python 3.12 $NAST/unblob
  "$U" pip install -q --python $NAST/unblob/bin/python unblob && printf '#!/bin/sh\nPATH=%s/bin:/usr/bin:/bin:/usr/sbin:/sbin exec %s/unblob/bin/unblob "$@"\n' $NAST $NAST > $NAST/bin/unblob && chmod 755 $NAST/bin/unblob
else echo "   uv is missing - unblob skipped"; fi
s=$(ghub onekey-sec/sasquatch latest 'amd64\.deb$'); [ -n "$s" ] || s=$(odkaz "sasquatch (.deb, unpacks non-standard squashfs) not found.")
if [ -n "$s" ]; then W=$(mktemp -d); curl -fsSL -o $W/s.deb "$s" && apt-get install -y -q $W/s.deb || echo "   sasquatch was not installed"; rm -rf $W; fi
ok "done"
