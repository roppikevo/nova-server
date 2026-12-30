#!/bin/bash
# Hermes (NousResearch, MIT): agent, ktory pracuje s Qwen4 v kopii projektu v ohrade
cd "$(dirname "$(readlink -f "$0")")"; . ./spolocne.sh
krok "Hermes agent"
ano "Chces doinstalovat Hermes?" || exit 0
C=$HOME/.hermes-lokal; P=$C/program
run mkdir -p "$C/stav" "$P" "$HOME/bin" "$HOME/agent-praca"
klon https://github.com/NousResearch/hermes-agent.git "$P/hermes" 4f19896848cf7d09d934ec99c12f1c2e6c7de6ec || exit 0
[ -x "$P/python/bin/python3" ] || run uv venv -q --python 3.14 "$P/python"
run uv pip install -q --python "$P/python/bin/python3" "$P/hermes"
[ "$DRY" = 1 ] || printf 'import sys\nsys.argv[0] = "hermes"\nfrom hermes_cli.main import main\nsys.exit(main())\n' > "$P/spusti.py"
run cp ../app/hermes/vnutri.py "$C/"; run cp -n ../app/hermes/config.yaml "$C/"
run install -m 755 ../app/hermes/agent "$HOME/bin/agent"
[ "$DRY" = 1 ] || { touch "$C/projekty.conf" "$C/gitconfig"; "$P/python/bin/python3" -I "$P/spusti.py" --version | head -1; }
echo "  Projekty pre Hermesa dopis do $C/projekty.conf (riadok: nazov | ~/cesta)"
