#!/usr/bin/env bash
# Hace las capturas de docs/capturas/ con la escena principal de verdad (modo
# escritorio): cabina, pieza a medio pintar, resultados con el mapa de espesor
# sobre la pieza y ventana del profesor. Ver tests/capturas/capturas_documentacion.gd.
#
# Necesita pantalla. En el Mac basta con ejecutarlo. En un Linux sin pantalla
# usa Xvfb y Vulkan por software (lavapipe): ver docs/dependencias.md.
#
# Uso:  tools/capturas.sh          capturas de la práctica (escena principal)
#       tools/capturas.sh menus    portada, menú de pausa, menú de mano y "Repetir sesiones"
#       tools/capturas.sh navegacion   un panel por menú (docs/capturas/menus/), con Atrás y Aceptar
#       tools/capturas.sh vasos        los vasos medidores de la mesa (docs/capturas/vasos/), vacíos y con líquido claro y oscuro
#       tools/capturas.sh pistola      la pistola de perfil y en tres cuartos (docs/capturas/pistola-*.png)

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

GODOT_BIN="$(localizar_godot)" || {
	echo "ERROR: no se encuentra Godot (ejecuta antes tools/instalar_dependencias.sh)." >&2
	exit 1
}
GUION=res://tests/capturas/arranque_capturas.gd
if [[ "${1:-}" == "menus" ]]; then
	GUION=res://tests/capturas/arranque_capturas_menus.gd
elif [[ "${1:-}" == "navegacion" ]]; then
	GUION=res://tests/capturas/arranque_capturas_navegacion.gd
elif [[ "${1:-}" == "vasos" ]]; then
	GUION=res://tests/capturas/arranque_capturas_vasos.gd
elif [[ "${1:-}" == "pistola" ]]; then
	GUION=res://tests/capturas/arranque_capturas_pistola.gd
fi
ARGUMENTOS=(--path "$RAIZ" --xr-mode off --resolution 1600x900 -s "$GUION")

if [[ "$(uname -s)" == "Linux" && -z "${DISPLAY:-}" ]]; then
	if [[ -f /usr/share/vulkan/icd.d/lvp_icd.json ]]; then
		export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
	fi
	exec xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT_BIN" --rendering-driver vulkan "${ARGUMENTOS[@]}"
fi
exec "$GODOT_BIN" "${ARGUMENTOS[@]}"
