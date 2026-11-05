#!/usr/bin/env bash
# Descarga lo necesario para comprobar el proyecto, si no está ya:
#   - Godot 4.7.2 (github.com/godotengine/godot) en tools/bin/, si no se encuentra
#     otro Godot 4.7 (ver localizar_godot en tools/comun.sh).
#   - GUT 9.7.1, el framework de tests (github.com/bitwes/Gut), en addons/gut/.
#     Si hay otra versión de GUT instalada, la cambia (con Godot 4.7 hace falta la 9.7).
#
# Las versiones están en tools/comun.sh. Para probar otras:
#   GODOT_VERSION=4.7.1-stable GUT_VERSION=v9.7.0 tools/instalar_dependencias.sh
#
# Funciona en Linux (x86_64 y arm64) y en Mac. Necesita curl y unzip.

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

TEMPORAL="$(mktemp -d)"
trap 'rm -rf "$TEMPORAL"' EXIT

instalar_godot() {
	if GODOT_EXISTENTE="$(localizar_godot)" && godot_es_de_la_version_del_proyecto "$GODOT_EXISTENTE"; then
		echo "Godot ya disponible: $GODOT_EXISTENTE"
		return 0
	fi
	if [[ -n "${GODOT:-}" ]]; then
		# Si se pide un Godot concreto con GODOT=…, no se descarga otro.
		echo "Se usa el Godot indicado en GODOT: $GODOT"
		return 0
	fi

	local version="${GODOT_VERSION:-$GODOT_VERSION_PROYECTO}"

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
	local version="${GUT_VERSION:-$GUT_VERSION_PROYECTO}"
	if [[ -f "$DIR_GUT/gut_cmdln.gd" ]]; then
		local instalada=""
		[[ -f "$DIR_GUT/VERSION_INSTALADA" ]] && instalada="$(cat "$DIR_GUT/VERSION_INSTALADA")"
		if [[ "$instalada" == "$version" ]]; then
			echo "GUT $version ya instalado en addons/gut/"
			return 0
		fi
		echo "En addons/gut/ hay otra versión de GUT (${instalada:-desconocida}); se cambia por la $version."
		rm -rf "$DIR_GUT"
	fi

	echo "Descargando GUT $version…"
	mkdir -p "$TEMPORAL/gut"
	if curl -fL --retry 3 -o "$TEMPORAL/gut.zip" \
		"https://github.com/bitwes/Gut/archive/refs/tags/$version.zip"; then
		unzip -q "$TEMPORAL/gut.zip" -d "$TEMPORAL/gut"
	elif command -v git >/dev/null 2>&1; then
		# Plan B: algunas redes no dejan bajar el zip pero sí clonar.
		echo "No se ha podido bajar el zip de GUT; se prueba con git…"
		git clone -q --depth 1 --branch "$version" https://github.com/bitwes/Gut.git "$TEMPORAL/gut/Gut"
	else
		echo "ERROR: no se ha podido descargar GUT. Revisa la conexión a internet." >&2
		return 1
	fi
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
