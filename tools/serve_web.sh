#!/usr/bin/env bash
# Serve build/web em http://localhost:8000 até Ctrl+C.
set -uo pipefail
cd "$(dirname "$0")/.."

if [[ ! -f build/web/index.html ]]; then
	echo "Erro: ainda não há exportação. Rode tools/export_web.sh antes." >&2
	exit 1
fi
for PY in python3 python py; do
	if "$PY" --version >/dev/null 2>&1; then
		echo "Abra http://localhost:8000 no navegador. Para parar, Ctrl+C."
		exec "$PY" -m http.server 8000 --bind 127.0.0.1 --directory build/web
	fi
done
echo "Erro: não achei o Python nesta máquina." >&2
exit 1
