#!/usr/bin/env bash
# Importa o projeto e roda os testes automáticos (GUT).
# Sai com 0 se tudo passa e com 1 se algo falha.
set -uo pipefail
cd "$(dirname "$0")/.."

if [[ ! -s tools/godot-path.local ]]; then
	echo "Erro: falta o arquivo tools/godot-path.local com o caminho da Godot (uma linha)." >&2
	exit 1
fi
GODOT="$(head -n 1 tools/godot-path.local | tr -d '\r')"

if [[ ! -f game/project.godot ]]; then
	echo "Erro: não existe game/project.godot." >&2
	exit 1
fi

# Um controle ligado no computador mexeria nos testes: só é aceito um modelo
# que não existe, ou seja, nenhum.
export SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT=0x0000/0x0001

"$GODOT" --headless --path game --import || { echo "Erro: a importação do projeto falhou." >&2; exit 1; }

# O GUT ignora arquivos de teste com erro de script e ainda devolve 0;
# por isso a saída também é conferida.
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
"$GODOT" --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit 2>&1 | tee "$LOG"
STATUS=${PIPESTATUS[0]}
if grep -qE "SCRIPT ERROR|Parse Error" "$LOG"; then
	echo "Erro: há erro de script na saída acima." >&2
	exit 1
fi
exit "$STATUS"
