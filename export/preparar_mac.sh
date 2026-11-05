#!/usr/bin/env bash
# Deja el Mac listo para exportar el APK de las Pico (solo hace falta una vez;
# se puede repetir sin problema: lo que ya está instalado no se toca).
#
#   1. Java 17 (Temurin) y las herramientas de Android, con Homebrew.
#   2. Plantillas de exportación de Godot.
#   3. Paquetes del SDK de Android en las versiones exactas que pide esta versión
#      de Godot (se leen de sus plantillas) y aceptación de licencias.
#   4. Plugin Godot OpenXR Vendors.
#
# Uso:  export/preparar_mac.sh        (guía completa: docs/instalacion-mac.md)

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun_export.sh"

if [[ "$(uname -s)" != "Darwin" ]]; then
	echo "ERROR: este script es para el Mac." >&2
	exit 1
fi
if ! command -v brew >/dev/null 2>&1; then
	echo "ERROR: falta Homebrew. Instálalo primero (docs/instalacion-mac.md, paso 1)." >&2
	exit 1
fi

echo "== 1/4 Java 17 y herramientas de Android"
if ! /usr/libexec/java_home -v 17 >/dev/null 2>&1; then
	brew install --cask temurin@17
else
	echo "Java 17 ya instalado."
fi
if ! brew list --cask android-commandlinetools >/dev/null 2>&1; then
	brew install --cask android-commandlinetools
else
	echo "Herramientas de Android ya instaladas."
fi
unset JAVA_HOME ANDROID_HOME
preparar_entorno_android
SDKMANAGER="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
[[ -x "$SDKMANAGER" ]] || SDKMANAGER="$(command -v sdkmanager)"

echo "== 2/4 Plantillas de exportación de Godot"
"$RAIZ/export/instalar_plantillas.sh"
GODOT_BIN="$(godot_o_salir)"
PLANTILLAS="$(dir_plantillas "$(version_plantillas "$GODOT_BIN")")"

echo "== 3/4 SDK de Android"
CONFIG_GRADLE="$(unzip -p "$PLANTILLAS/android_source.zip" config.gradle)"
leer_version() {
	echo "$CONFIG_GRADLE" | grep -E "^[[:space:]]*$1[[:space:]]*:" | head -n 1 | sed -E "s/.*:[[:space:]]*'?([^',]+)'?.*/\1/"
}
BUILD_TOOLS="$(leer_version buildTools)"
COMPILE_SDK="$(leer_version compileSdk)"
NDK="$(leer_version ndkVersion)"
echo "Esta versión de Godot pide: build-tools $BUILD_TOOLS, android-$COMPILE_SDK, NDK $NDK"
# "yes" acepta todas las licencias de Google (necesario para compilar).
yes 2>/dev/null | "$SDKMANAGER" --sdk_root="$ANDROID_HOME" --licenses >/dev/null || true
"$SDKMANAGER" --sdk_root="$ANDROID_HOME" \
	"platform-tools" "build-tools;$BUILD_TOOLS" "platforms;android-$COMPILE_SDK" "ndk;$NDK"

echo "== 4/4 Plugin Godot OpenXR Vendors"
"$RAIZ/export/instalar_openxr_vendors.sh"

# Si Godot ya se había abierto, sus ajustes no tienen estas rutas: se ponen aquí.
fijar_rutas_android_en_godot "$GODOT_BIN"

echo
echo "MAC PREPARADO. Copia estas dos rutas en Godot (Editor → Configuración del editor →"
echo "Exportar → Android), como explica docs/instalacion-mac.md, paso 4:"
echo "  Java SDK Path:    $JAVA_HOME"
echo "  Android SDK Path: $ANDROID_HOME"
