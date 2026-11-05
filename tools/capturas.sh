#!/usr/bin/env bash
# Hace las capturas de docs/capturas/ con la escena principal de verdad (modo
# escritorio): cabina, pieza a medio pintar, resultados con el mapa de espesor
# sobre la pieza y ventana del profesor. Ver tests/capturas/capturas_documentacion.gd.
#
# Necesita pantalla. En el Mac basta con ejecutarlo. En un Linux sin pantalla
# usa Xvfb y Vulkan por software (lavapipe): ver docs/dependencias.md.
#
# Uso:  tools/capturas.sh

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

GODOT_BIN="$(localizar_godot)" || {
	echo "ERROR: no se encuentra Godot (ejecuta antes tools/instalar_dependencias.sh)." >&2
	exit 1
}
ARGUMENTOS=(--path "$RAIZ" --xr-mode off --resolution 1600x900
	-s res://tests/capturas/arranque_capturas.gd)

if [[ "$(uname -s)" == "Linux" && -z "${DISPLAY:-}" ]]; then
	if [[ -f /usr/share/vulkan/icd.d/lvp_icd.json ]]; then
		export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
	fi
	exec xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT_BIN" --rendering-driver vulkan "${ARGUMENTOS[@]}"
fi
exec "$GODOT_BIN" "${ARGUMENTOS[@]}"
