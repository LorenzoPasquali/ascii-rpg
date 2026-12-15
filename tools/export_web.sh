#!/usr/bin/env bash
# Exporta o jogo para a web em build/web/index.html.
set -uo pipefail
cd "$(dirname "$0")/.."

if [[ ! -s tools/godot-path.local ]]; then
	echo "Erro: falta o arquivo tools/godot-path.local com o caminho da Godot (uma linha)." >&2
	exit 1
fi
GODOT="$(head -n 1 tools/godot-path.local | tr -d '\r')"

# Apaga a exportação anterior: assim um arquivo velho nunca passa por novo.
rm -rf build/web
mkdir -p build/web

"$GODOT" --headless --path game --export-release "Web" ../build/web/index.html || {
	echo "Erro: a exportação falhou (veja as mensagens acima)." >&2
	exit 1
}
for f in index.html index.js index.wasm index.pck; do
	if [[ ! -s "build/web/$f" ]]; then
		echo "Erro: a exportação terminou sem gerar build/web/$f." >&2
		exit 1
	fi
done
echo "Pronto: build/web/index.html"
