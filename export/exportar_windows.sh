#!/usr/bin/env bash
# Genera la versión Windows (PC VR) en export/build/windows/ y la empaqueta en
# export/build/SimuladorPinturaVR-windows.zip para llevarla al PC del centro.
#
# Uso:  export/exportar_windows.sh       (guía: docs/instalacion-pc.md)

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun_export.sh"

GODOT_BIN="$(godot_o_salir)"
PLANTILLAS="$(dir_plantillas "$(version_plantillas "$GODOT_BIN")")"
if [[ ! -f "$PLANTILLAS/windows_release_x86_64.exe" ]]; then
	echo "ERROR: faltan las plantillas de exportación. Ejecuta export/instalar_plantillas.sh" >&2
	exit 1
fi

DESTINO="$DIR_BUILD/windows"
ZIP="$DIR_BUILD/SimuladorPinturaVR-windows.zip"
rm -rf "$DESTINO" "$ZIP"
mkdir -p "$DESTINO"

echo "Exportando la versión Windows…"
"$GODOT_BIN" --headless --path "$RAIZ" --export-release "$PRESET_WINDOWS" "$DESTINO/SimuladorPinturaVR.exe"

if [[ ! -f "$DESTINO/SimuladorPinturaVR.exe" ]]; then
	echo "FALLO: no se ha generado el .exe. Copia el texto del Terminal y pásaselo a Claude." >&2
	exit 1
fi
(cd "$DIR_BUILD" && zip -q -r "$(basename "$ZIP")" windows)
echo
echo "Versión Windows lista: $ZIP ($(du -h "$ZIP" | cut -f1))"
echo "Cópiala al PC del centro con un pendrive (docs/instalacion-pc.md)."
