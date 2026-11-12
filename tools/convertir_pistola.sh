#!/usr/bin/env bash
# Convierte el STL de la pistola en los .glb del simulador (PC y Pico) y recoloca la boquilla.
# Lee data/modelo_pistola/por_defecto.tres (escala, agarre, presupuesto de triángulos).
# Prepara solo las librerías de Python que necesita (ver docs/dependencias.md).
#
# Uso:  tools/convertir_pistola.sh [--sin-imagen]
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

ENTORNO="$DIR_BIN/entorno-pistola"
if [[ ! -x "$ENTORNO/bin/python" ]]; then
	command -v python3 >/dev/null || { echo "ERROR: hace falta Python 3 (python3)." >&2; exit 1; }
	echo "== Preparando las librerías de Python en $ENTORNO (solo la primera vez)…"
	python3 -m venv "$ENTORNO"
	"$ENTORNO/bin/pip" install --quiet numpy==2.* scipy trimesh==5.* fast-simplification matplotlib
fi
exec "$ENTORNO/bin/python" "$RAIZ/tools/convertir_pistola.py" "$@"
