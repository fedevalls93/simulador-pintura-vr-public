#!/usr/bin/env bash
# Genera el APK para las Pico 4 (versión de depuración, firmada con la clave de
# pruebas que crea Godot) en export/build/simulador-pintura-pico.apk.
#
# Uso:  export/exportar_android.sh
# Antes, una vez: export/preparar_mac.sh (ver docs/instalacion-mac.md).

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun_export.sh"

GODOT_BIN="$(godot_o_salir)"
preparar_entorno_android
# Godot lee Java y el SDK de Android de su configuración: se ponen ahí (si Godot está
# abierto, ciérralo antes: al cerrarse guardaría la configuración antigua).
fijar_rutas_android_en_godot "$GODOT_BIN"
"$RAIZ/export/instalar_openxr_vendors.sh"

PLANTILLAS="$(dir_plantillas "$(version_plantillas "$GODOT_BIN")")"
if [[ ! -f "$PLANTILLAS/android_source.zip" ]]; then
	echo "ERROR: faltan las plantillas de exportación. Ejecuta export/instalar_plantillas.sh" >&2
	exit 1
fi

mkdir -p "$DIR_BUILD"
rm -f "$APK"
REGISTRO="$(mktemp)"
trap 'rm -f "$REGISTRO"' EXIT

echo "Exportando el APK (la primera vez tarda varios minutos: descarga Gradle)…"
set +e
"$GODOT_BIN" --headless --path "$RAIZ" --install-android-build-template \
	--export-debug "$PRESET_ANDROID" "$APK" 2>&1 | tee "$REGISTRO"
set -e

if [[ ! -f "$APK" ]]; then
	echo
	echo "FALLO: no se ha generado el APK."
	if grep -q -E "Android SDK path|Java SDK|keystore" "$REGISTRO"; then
		echo "Godot no encuentra Java o el SDK de Android: revisa docs/instalacion-mac.md, paso 4."
	fi
	echo "Copia todo el texto del Terminal y pásaselo a Claude."
	exit 1
fi
echo
echo "APK listo: $APK ($(du -h "$APK" | cut -f1))"
echo "Para instalarlo en las gafas conectadas por USB: export/instalar_apk.sh"
