#!/usr/bin/env bash
# Funciones compartidas por los scripts de export/. Se carga con "source".

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tools/comun.sh"

DIR_BUILD="$RAIZ/export/build"
APK="$DIR_BUILD/simulador-pintura-pico.apk"
PAQUETE_ANDROID="es.iesvalldalba.simuladorpintura"
PRESET_ANDROID="Android Pico 4"
PRESET_WINDOWS="Windows PC VR"

# Godot o error con indicación de qué hacer.
godot_o_salir() {
	localizar_godot || {
		echo "ERROR: no se encuentra Godot. Instálalo en Aplicaciones (docs/instalacion-mac.md, paso 2)." >&2
		exit 1
	}
}

# Versión de Godot como la usa la carpeta de plantillas, p. ej. "4.7.2.stable".
version_plantillas() {
	"$1" --headless --version | head -n 1 | sed -E 's/^([0-9]+(\.[0-9]+)+\.[a-z0-9]+).*/\1/'
}

# Carpeta donde Godot busca las plantillas de exportación de esa versión.
dir_plantillas() {
	local base
	if [[ "$(uname -s)" == "Darwin" ]]; then
		base="$HOME/Library/Application Support/Godot/export_templates"
	else
		base="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates"
	fi
	echo "$base/$1"
}

# Prepara JAVA_HOME y ANDROID_HOME si no están ya (instalación de docs/instalacion-mac.md).
# Godot los usa como valor inicial de su configuración de Android.
preparar_entorno_android() {
	if [[ -z "${JAVA_HOME:-}" && -x /usr/libexec/java_home ]]; then
		JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null || true)"
	fi
	if [[ -z "${ANDROID_HOME:-}" ]] && command -v brew >/dev/null 2>&1; then
		ANDROID_HOME="$(brew --prefix)/share/android-commandlinetools"
	fi
	export JAVA_HOME="${JAVA_HOME:-}" ANDROID_HOME="${ANDROID_HOME:-}"
}

# Fichero de configuración del editor de Godot de la versión indicada (p. ej. "4.7").
fichero_ajustes_editor() {
	if [[ "$(uname -s)" == "Darwin" ]]; then
		echo "$HOME/Library/Application Support/Godot/editor_settings-$1.tres"
	else
		echo "${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-$1.tres"
	fi
}

# Escribe las rutas de Java y del SDK de Android (JAVA_HOME y ANDROID_HOME) en la
# configuración del editor de Godot, que es donde las busca al exportar. Godot solo
# lee JAVA_HOME y ANDROID_HOME la primera vez que crea ese fichero; después hay que
# ponerlas a mano (docs/instalacion-mac.md, paso 4) o con esta función.
# Uso: fijar_rutas_android_en_godot <ruta de godot>. Godot debe estar cerrado.
fijar_rutas_android_en_godot() {
	local rama fichero temporal
	rama="$("$1" --headless --version | head -n 1 | sed -E 's/^([0-9]+\.[0-9]+).*/\1/')"
	fichero="$(fichero_ajustes_editor "$rama")"
	if [[ ! -f "$fichero" || -z "${JAVA_HOME:-}" || -z "${ANDROID_HOME:-}" ]]; then
		# Sin fichero, Godot lo creará con JAVA_HOME y ANDROID_HOME.
		return 0
	fi
	temporal="$(mktemp)"
	awk -v java="$JAVA_HOME" -v sdk="$ANDROID_HOME" '
		/^export\/android\/java_sdk_path = / { print "export/android/java_sdk_path = \"" java "\""; vj = 1; next }
		/^export\/android\/android_sdk_path = / { print "export/android/android_sdk_path = \"" sdk "\""; vs = 1; next }
		{ print }
		END {
			if (!vj) print "export/android/java_sdk_path = \"" java "\""
			if (!vs) print "export/android/android_sdk_path = \"" sdk "\""
		}' "$fichero" >"$temporal" && cat "$temporal" >"$fichero"
	rm -f "$temporal"
	echo "Rutas de Java y Android puestas en la configuración de Godot:"
	echo "  Java SDK Path:    $JAVA_HOME"
	echo "  Android SDK Path: $ANDROID_HOME"
}

# Ruta de adb (la del SDK de Android o la del PATH).
localizar_adb() {
	if [[ -n "${ANDROID_HOME:-}" && -x "$ANDROID_HOME/platform-tools/adb" ]]; then
		echo "$ANDROID_HOME/platform-tools/adb"
		return 0
	fi
	command -v adb 2>/dev/null
}
