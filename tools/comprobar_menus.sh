#!/usr/bin/env bash
# Comprueba que ningún menú se corta ni necesita desplazarse: carga cada pantalla del simulador
# (menús, pausa, menú de mano, portada, editor y el panel de la práctica pintando) con el tamaño de
# panel del preset de las Pico, mira que todos sus controles queden dentro del panel y que se vea
# TODO a la vez, sin desplazar, con los mínimos de data/legibilidad/. Las pocas pantallas que no caben
# ni a 60° × 45° (NO_CABEN en tests/ui/encaje_menus.gd) se listan con su contenido.
# No necesita pantalla ni gafas (headless).
# Escribe una tabla por pantalla y termina con código 1 si algo se corta o necesita desplazarse.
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
