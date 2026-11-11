#!/usr/bin/env bash
# Comprueba que ningún menú se corta: carga cada menú del simulador con el tamaño de
# panel del preset de las Pico y mira que todos sus controles queden dentro del panel o
# dentro de una lista que se desplaza. No necesita pantalla ni gafas (headless).
# Escribe una tabla por menú y termina con código 1 si algo se corta.
# Lo mismo lo comprueba tools/check.sh (tests/ui/test_navegacion_menus.gd).
#
# Uso:  tools/comprobar_menus.sh

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

GODOT_BIN="$(localizar_godot)" || {
	echo "ERROR: no se encuentra Godot (ejecuta antes tools/instalar_dependencias.sh)." >&2
	exit 1
}
exec "$GODOT_BIN" --headless --path "$RAIZ" --xr-mode off -s res://tests/ui/arranque_comprobar_menus.gd
