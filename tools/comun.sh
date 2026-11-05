#!/usr/bin/env bash
# Funciones compartidas por los scripts de tools/. Se carga con "source".

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIR_BIN="$RAIZ/tools/bin"
DIR_GUT="$RAIZ/addons/gut"

# Versiones con las que se trabaja (decisión del proyecto: Godot 4.7 y GUT 9.7.1).
# Se pueden cambiar para una prueba con GODOT_VERSION=… y GUT_VERSION=…
GODOT_VERSION_PROYECTO="4.7.2-stable"
GUT_VERSION_PROYECTO="v9.7.1"
# Prefijo que debe tener "godot --version" (4.7.x).
GODOT_RAMA_PROYECTO="4.7."

# Escribe en la salida la ruta del ejecutable de Godot, o falla si no lo encuentra.
# Orden de búsqueda:
#   1. Variable de entorno GODOT (ruta al ejecutable).
#   2. tools/bin/godot (lo descarga tools/instalar_dependencias.sh).
#   3. /Applications/Godot.app en Mac.
#   4. "godot" en el PATH.
localizar_godot() {
	if [[ -n "${GODOT:-}" ]]; then
		echo "$GODOT"
		return 0
	fi
	if [[ -x "$DIR_BIN/godot" ]]; then
		echo "$DIR_BIN/godot"
		return 0
	fi
	if [[ "$(uname -s)" == "Darwin" && -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
		echo "/Applications/Godot.app/Contents/MacOS/Godot"
		return 0
	fi
	if command -v godot >/dev/null 2>&1; then
		command -v godot
		return 0
	fi
	return 1
}

# true si el Godot indicado es de la rama del proyecto (4.7.x).
godot_es_de_la_version_del_proyecto() {
	[[ "$("$1" --headless --version 2>/dev/null)" == "$GODOT_RAMA_PROYECTO"* ]]
}
