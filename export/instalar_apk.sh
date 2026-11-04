#!/usr/bin/env bash
# Instala el APK en las Pico conectadas por USB (en todas, si hay dos) y lo abre.
#
# Uso:  export/instalar_apk.sh            (instala export/build/simulador-pintura-pico.apk)
#       export/instalar_apk.sh otro.apk
# Si no detecta las gafas: docs/instalacion-mac.md, apartado "El Mac no detecta las gafas".

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun_export.sh"

FICHERO="${1:-$APK}"
if [[ ! -f "$FICHERO" ]]; then
	echo "ERROR: no existe $FICHERO. Genera antes el APK con export/exportar_android.sh" >&2
	exit 1
fi

preparar_entorno_android
ADB="$(localizar_adb)" || {
	echo "ERROR: no se encuentra adb. Ejecuta export/preparar_mac.sh" >&2
	exit 1
}

"$ADB" start-server >/dev/null 2>&1 || true
LISTA="$("$ADB" devices | tail -n +2 | grep -v '^\s*$' || true)"
LISTAS="$(echo "$LISTA" | awk '$2 == "device" {print $1}')"
SIN_PERMISO="$(echo "$LISTA" | awk '$2 == "unauthorized" {print $1}')"

if [[ -n "$SIN_PERMISO" ]]; then
	echo "Hay gafas conectadas que aún no dan permiso a este Mac ($SIN_PERMISO)."
	echo "Ponte las gafas y acepta el aviso \"¿Permitir depuración USB?\" (marca \"Permitir siempre\")."
fi
if [[ -z "$LISTAS" ]]; then
	echo "ERROR: no hay gafas listas. Ver docs/instalacion-mac.md, \"El Mac no detecta las gafas\"." >&2
	exit 1
fi

for SERIE in $LISTAS; do
	echo "== Gafas $SERIE: instalando…"
	"$ADB" -s "$SERIE" install -r "$FICHERO"
	"$ADB" -s "$SERIE" shell monkey -p "$PAQUETE_ANDROID" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
	echo "Instalado y abierto. Si no se abre: Biblioteca → Orígenes desconocidos → Simulador de pintura VR."
done
echo
echo "Para ver los mensajes del simulador (FPS cada 5 s, errores):"
echo "  \"$ADB\" logcat -s godot"
