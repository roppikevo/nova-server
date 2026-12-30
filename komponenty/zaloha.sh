# Existing installation: ask first, back up before anything is replaced (loaded with "." from install.sh).
EXISTUJE=0
# prints "package file|path under $HOME" for every program file the installer may replace
subory_programu() {
  local f
  for f in app/stav/*; do echo "$f|basalt-rtx40/stav/$(basename "$f")"; done
  for f in app/basalt/*; do echo "$f|basalt-rtx40/$(basename "$f")"; done
  for f in app/qwen-most/*; do echo "$f|qwen-most/$(basename "$f")"; done
  for f in app/samoucenie/*.py; do echo "$f|samoucenie/$(basename "$f")"; done
  for f in most samoucenie; do echo "systemd/$f.service|.config/systemd/user/$f.service"; done
  echo "app/hermes/agent|bin/agent"; echo "app/hermes/vnutri.py|.hermes-lokal/vnutri.py"
}
over_existujucu() {
  local a b n=0 ine=""
  while IFS='|' read -r a b; do
    [ -e "$HOME/$b" ] || continue
    n=$((n+1)); cmp -s "$a" "$HOME/$b" || ine="$ine    ~/$b"$'\n'
  done < <(subory_programu)
  [ $n -gt 0 ] || return 0
  EXISTUJE=1
  echo; echo "=== nova-server is ALREADY INSTALLED for this user"
  if [ -n "$ine" ]; then echo "  These files differ from this package and would be REPLACED, including your own changes:"; printf '%s' "$ine"
  else echo "  The program files are the same as in this package."; fi
  echo "  Accounts, chats, projects, keys and models are not replaced. A backup is made first."
  ano "Continue and update this installation?" || { echo "Nothing was changed."; exit 0; }
}
zalohuj() {
  [ $EXISTUJE = 1 ] || return 0
  local z a b x; z="$HOME/nova-server-backup-$(date +%Y%m%d-%H%M%S)"
  [ "$DRY" = 1 ] && { echo "  [dry run] back up the current files to $z"; return 0; }
  mkdir -m 700 "$z"; mkdir "$z/files"
  while IFS='|' read -r a b; do
    [ -e "$HOME/$b" ] || continue
    mkdir -p "$z/files/$(dirname "$b")"; cp -a "$HOME/$b" "$z/files/$b"; cmp -s "$HOME/$b" "$z/files/$b"
  done < <(subory_programu; for x in .config/nova-server.env qwen-most/projekty.conf qwen-most/pouzivatelia.json samoucenie/config.json; do echo "-|$x"; done; for x in "$HOME"/qwen-most/projekty-*.conf; do echo "-|qwen-most/$(basename "$x")"; done)
  crontab -l > "$z/crontab.txt" 2>/dev/null || true
  cat > "$z/restore.sh" <<'R'
#!/bin/bash
# Puts the backed-up files back. Reboot the server afterwards.
set -e
cd "$(dirname "$(readlink -f "$0")")/files"
find . -type f -print0 | while IFS= read -r -d '' f; do mkdir -p "$HOME/$(dirname "$f")"; cp -a "$f" "$HOME/$f"; done
echo "Restored. Reboot the server to use the restored files."
R
  echo "  Backup: $z   (undo: bash $z/restore.sh)"
}
