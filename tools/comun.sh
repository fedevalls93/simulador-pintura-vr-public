#!/usr/bin/env bash
# Funciones compartidas por los scripts de tools/. Se carga con "source".

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIR_BIN="$RAIZ/tools/bin"
DIR_GUT="$RAIZ/addons/gut"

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

# Devuelve la etiqueta de la última versión publicada de un repositorio de GitHub.
# Uso: ultima_version_github godotengine/godot   ->  4.5.1-stable
ultima_version_github() {
	curl -fsSL "https://api.github.com/repos/$1/releases/latest" \
		| grep -m1 '"tag_name"' \
		| sed -E 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/'
}
