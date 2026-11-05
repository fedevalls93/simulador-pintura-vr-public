#!/usr/bin/env bash
# Descarga el plugin oficial "Godot OpenXR Vendors" en addons/godotopenxrvendors/.
# Es lo que hace funcionar el APK en las Pico (cargador OpenXR de Pico).
# No se sube al repositorio (pesa ~85 MB): cada equipo lo descarga una vez.
#
# Uso:  export/instalar_openxr_vendors.sh
# Otra versión:  VENDORS_VERSION=5.1.0-stable export/instalar_openxr_vendors.sh
#
# La versión está fijada a propósito: cada versión del plugin exige una versión
# mínima de Godot (5.x necesita Godot 4.6 o posterior). Ver docs/dependencias.md.

set -euo pipefail
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VENDORS_VERSION:-5.1.0-stable}"
DESTINO="$RAIZ/addons/godotopenxrvendors"
MARCA="$DESTINO/VERSION_INSTALADA"

if [[ -f "$MARCA" && "$(cat "$MARCA")" == "$VERSION" ]]; then
	echo "OpenXR Vendors $VERSION ya instalado en addons/godotopenxrvendors/"
	exit 0
fi

TEMPORAL="$(mktemp -d)"
trap 'rm -rf "$TEMPORAL"' EXIT

echo "Descargando OpenXR Vendors $VERSION…"
curl -fL --retry 3 -o "$TEMPORAL/vendors.zip" \
	"https://github.com/GodotVR/godot_openxr_vendors/releases/download/$VERSION/godotopenxrvendorsaddon.zip"
unzip -q "$TEMPORAL/vendors.zip" -d "$TEMPORAL/vendors"
ORIGEN="$(find "$TEMPORAL/vendors" -type d -path '*/addons/godotopenxrvendors' | head -n 1)"
if [[ -z "$ORIGEN" ]]; then
	echo "ERROR: el paquete descargado no contiene addons/godotopenxrvendors." >&2
	exit 1
fi
rm -rf "$DESTINO"
mkdir -p "$RAIZ/addons"
mv "$ORIGEN" "$DESTINO"
echo "$VERSION" >"$MARCA"
echo "OpenXR Vendors $VERSION instalado en addons/godotopenxrvendors/"
