#!/usr/bin/env bash
# Copia al Mac los informes que el simulador ha guardado dentro de las Pico (APK).
#
# Qué copia, de cada gafa conectada por USB:
#   informes/   informes de cada alumno (JSON, CSV, PNG del mapa de calor, historial.csv
#               y las grabaciones .repeticion)
#   historial/  la lista de intentos que enseña la ventana del profesor
#   tutorial/   el progreso de cada alumno en el tutorial
#
# Dónde los deja:  Escritorio/informes-gafas/<fecha-hora>/<número de serie de la gafa>/
# (o en la carpeta que se indique:  tools/sacar_informes_gafas.sh /otra/carpeta)
#
# No borra nada de las gafas. Se puede ejecutar todas las veces que se quiera.
# Necesita adb (lo instala export/preparar_mac.sh) y que el APK sea el de
# export/exportar_android.sh (de depuración: sin eso Android no deja leer sus datos).
# Guía: docs/informes-gafas.md

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/export/comun_export.sh"

CARPETAS="informes historial tutorial"
BASE="${1:-$HOME/Desktop/informes-gafas}"
DESTINO="$BASE/$(date +%Y%m%d-%H%M%S)"

preparar_entorno_android
ADB="$(localizar_adb)" || {
	echo "ERROR: no se encuentra adb. Ejecuta export/preparar_mac.sh (docs/instalacion-mac.md, paso 3)." >&2
	exit 1
}

"$ADB" start-server >/dev/null 2>&1 || true
LISTA="$("$ADB" devices | tail -n +2 | grep -v '^\s*$' || true)"
LISTAS="$(echo "$LISTA" | awk '$2 == "device" {print $1}')"
SIN_PERMISO="$(echo "$LISTA" | awk '$2 == "unauthorized" {print $1}')"

if [[ -n "$SIN_PERMISO" ]]; then
	echo "Hay gafas que aún no dan permiso a este Mac ($SIN_PERMISO)."
	echo "Ponte las gafas y acepta \"¿Permitir depuración USB?\" (marca \"Permitir siempre\")."
fi
if [[ -z "$LISTAS" ]]; then
	echo "ERROR: no hay gafas listas. Ver docs/instalacion-mac.md, \"El Mac no detecta las gafas\"." >&2
	exit 1
fi

COPIADAS=0
for SERIE in $LISTAS; do
	echo "== Gafas $SERIE"
	CARPETA="$DESTINO/$SERIE"
	mkdir -p "$CARPETA"
	PAQUETE_TAR="$CARPETA/.copia.tar"
	# run-as entra en la carpeta del simulador (solo funciona con un APK de depuración).
	# Dentro, "files" es user:// de Godot. Se empaqueta con tar lo que exista y sale por
	# exec-out (sin convertir saltos de línea), y aquí se desempaqueta.
	set +e
	"$ADB" -s "$SERIE" exec-out run-as "$PAQUETE_ANDROID" sh -c \
		"cd files 2>/dev/null || exit 3; L=''; for c in $CARPETAS; do [ -d \"\$c\" ] && L=\"\$L \$c\"; done; [ -n \"\$L\" ] || exit 4; tar -cf - \$L" \
		>"$PAQUETE_TAR"
	CODIGO=$?
	set -e
	if [[ $CODIGO -ne 0 || ! -s "$PAQUETE_TAR" ]]; then
		rm -f "$PAQUETE_TAR"
		rmdir "$CARPETA" 2>/dev/null || true
		if [[ $CODIGO -eq 3 || $CODIGO -eq 4 ]]; then
			echo "   Esta gafa no tiene informes todavía (no se ha terminado ninguna práctica en el APK)."
		else
			echo "   No se han podido leer los datos del simulador en esta gafa." >&2
			echo "   - ¿Está instalado el simulador? (export/instalar_apk.sh)" >&2
			echo "   - Debe ser el APK de export/exportar_android.sh (de depuración); con otro," >&2
			echo "     Android no deja copiar sus datos." >&2
		fi
		continue
	fi
	tar -xf "$PAQUETE_TAR" -C "$CARPETA"
	rm -f "$PAQUETE_TAR"
	FICHEROS="$(find "$CARPETA" -type f | wc -l | tr -d ' ')"
	echo "   Copiados $FICHEROS ficheros en: $CARPETA"
	COPIADAS=$((COPIADAS + 1))
done

if [[ $COPIADAS -eq 0 ]]; then
	rmdir "$DESTINO" 2>/dev/null || true
	echo
	echo "No se ha copiado nada."
	exit 1
fi
echo
echo "Listo. Abre la carpeta en el Finder con:"
echo "  open \"$DESTINO\""
