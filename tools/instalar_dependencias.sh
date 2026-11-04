#!/usr/bin/env bash
# Descarga lo necesario para comprobar el proyecto, si no está ya:
#   - Godot 4 (última estable de github.com/godotengine/godot) en tools/bin/
#     (solo si no se encuentra otro Godot: ver localizar_godot en tools/comun.sh).
#   - GUT, el framework de tests (última versión de github.com/bitwes/Gut) en addons/gut/.
#
# Para fijar versiones concretas:
#   GODOT_VERSION=4.5.1-stable GUT_VERSION=v9.5.0 tools/instalar_dependencias.sh
#
# Funciona en Linux (x86_64 y arm64) y en Mac. Necesita curl y unzip.

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

TEMPORAL="$(mktemp -d)"
trap 'rm -rf "$TEMPORAL"' EXIT

instalar_godot() {
	if GODOT_EXISTENTE="$(localizar_godot)"; then
		echo "Godot ya disponible: $GODOT_EXISTENTE"
		return 0
	fi

	local version="${GODOT_VERSION:-}"
	if [[ -z "$version" ]]; then
		version="$(ultima_version_github godotengine/godot || true)"
	fi
	if [[ -z "$version" ]]; then
		echo "ERROR: no se pudo averiguar la última versión de Godot (¿hay acceso a api.github.com?)." >&2
		return 1
	fi

	local sistema maquina paquete
	sistema="$(uname -s)"
	maquina="$(uname -m)"
	case "$sistema-$maquina" in
		Linux-x86_64) paquete="Godot_v${version}_linux.x86_64.zip" ;;
		Linux-aarch64 | Linux-arm64) paquete="Godot_v${version}_linux.arm64.zip" ;;
		Darwin-*) paquete="Godot_v${version}_macos.universal.zip" ;;
		*)
			echo "ERROR: sistema no soportado: $sistema $maquina" >&2
			return 1
			;;
	esac

	echo "Descargando Godot $version ($paquete)…"
	curl -fL --retry 3 -o "$TEMPORAL/godot.zip" \
		"https://github.com/godotengine/godot/releases/download/$version/$paquete"
	mkdir -p "$TEMPORAL/godot" "$DIR_BIN"
	unzip -q "$TEMPORAL/godot.zip" -d "$TEMPORAL/godot"

	if [[ "$sistema" == "Darwin" ]]; then
		rm -rf "$DIR_BIN/Godot.app"
		mv "$TEMPORAL/godot/Godot.app" "$DIR_BIN/Godot.app"
		# Lanzador: el ejecutable de Mac debe arrancarse desde dentro de Godot.app.
		cat >"$DIR_BIN/godot" <<'LANZADOR'
#!/usr/bin/env bash
exec "$(dirname "${BASH_SOURCE[0]}")/Godot.app/Contents/MacOS/Godot" "$@"
LANZADOR
	else
		local binario
		binario="$(find "$TEMPORAL/godot" -maxdepth 1 -type f -name 'Godot_v*' | head -n 1)"
		mv "$binario" "$DIR_BIN/godot"
	fi
	chmod +x "$DIR_BIN/godot"
	echo "$version" >"$DIR_BIN/VERSION"
	echo "Godot instalado en tools/bin/godot ($("$DIR_BIN/godot" --headless --version))"
}

instalar_gut() {
	if [[ -f "$DIR_GUT/gut_cmdln.gd" ]]; then
		echo "GUT ya instalado en addons/gut/"
		return 0
	fi

	local version="${GUT_VERSION:-}"
	if [[ -z "$version" ]]; then
		version="$(ultima_version_github bitwes/Gut || true)"
	fi
	if [[ -z "$version" ]]; then
		echo "ERROR: no se pudo averiguar la última versión de GUT (¿hay acceso a api.github.com?)." >&2
		return 1
	fi

	echo "Descargando GUT $version…"
	curl -fL --retry 3 -o "$TEMPORAL/gut.zip" \
		"https://github.com/bitwes/Gut/archive/refs/tags/$version.zip"
	mkdir -p "$TEMPORAL/gut"
	unzip -q "$TEMPORAL/gut.zip" -d "$TEMPORAL/gut"
	local origen
	origen="$(find "$TEMPORAL/gut" -type d -path '*/addons/gut' | head -n 1)"
	if [[ -z "$origen" ]]; then
		echo "ERROR: el paquete de GUT no contiene addons/gut." >&2
		return 1
	fi
	mkdir -p "$RAIZ/addons"
	mv "$origen" "$DIR_GUT"
	echo "$version" >"$DIR_GUT/VERSION_INSTALADA"
	echo "GUT $version instalado en addons/gut/"
}

instalar_godot
instalar_gut
