#!/usr/bin/env bash
# Descarga e instala las plantillas de exportación de Godot (las que convierten el
# proyecto en APK o .exe) para la versión de Godot instalada. Pesan ~1,2 GB.
# Es lo mismo que "Editor → Gestionar plantillas de exportación → Descargar e instalar".
#
# Uso:  export/instalar_plantillas.sh

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun_export.sh"

GODOT_BIN="$(godot_o_salir)"
VERSION="$(version_plantillas "$GODOT_BIN")"
DESTINO="$(dir_plantillas "$VERSION")"

if [[ -f "$DESTINO/version.txt" ]]; then
	echo "Plantillas de exportación $VERSION ya instaladas en: $DESTINO"
	exit 0
fi

# 4.7.2.stable -> 4.7.2-stable (nombre de la versión en GitHub).
ETIQUETA="${VERSION%.*}-${VERSION##*.}"
TEMPORAL="$(mktemp -d)"
trap 'rm -rf "$TEMPORAL"' EXIT

echo "Descargando plantillas de exportación $ETIQUETA (~1,2 GB, tarda unos minutos)…"
curl -fL --retry 3 -o "$TEMPORAL/plantillas.tpz" \
	"https://github.com/godotengine/godot/releases/download/$ETIQUETA/Godot_v${ETIQUETA}_export_templates.tpz"
unzip -q "$TEMPORAL/plantillas.tpz" -d "$TEMPORAL"
mkdir -p "$(dirname "$DESTINO")"
rm -rf "$DESTINO"
mv "$TEMPORAL/templates" "$DESTINO"
echo "Plantillas instaladas en: $DESTINO"
