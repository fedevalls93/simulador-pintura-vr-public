#!/usr/bin/env bash
# Comprobación completa del proyecto, sin gafas y sin ventana:
#   0. Instala Godot y GUT si faltan (tools/instalar_dependencias.sh).
#   1. Importa el proyecto en headless y falla si aparece algún error.
#   2. Ejecuta todos los tests de tests/ con GUT.
# Termina con código 0 solo si todo ha ido bien.
#
# Uso:  tools/check.sh
# Para usar un Godot concreto:  GODOT=/ruta/a/godot tools/check.sh

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

"$RAIZ/tools/instalar_dependencias.sh"

GODOT_BIN="$(localizar_godot)" || {
	echo "ERROR: no se encuentra Godot." >&2
	exit 1
}
if ! godot_es_de_la_version_del_proyecto "$GODOT_BIN"; then
	echo "ERROR: el proyecto usa Godot ${GODOT_RAMA_PROYECTO}x y $GODOT_BIN es la versión" >&2
	echo "       $("$GODOT_BIN" --headless --version 2>/dev/null)." >&2
	echo "       Instala Godot 4.7.2 (ver docs/como-ejecutar.md) o indica uno con GODOT=/ruta/al/godot." >&2
	exit 1
fi

REGISTROS="$(mktemp -d)"
trap 'rm -rf "$REGISTROS"' EXIT

# Líneas que Godot escribe cuando algo va mal (scripts que no compilan,
# recursos que no cargan, etc.).
PATRON_ERROR='SCRIPT ERROR|Parse Error|ERROR:'

echo "== Godot: $("$GODOT_BIN" --headless --version)"

echo "== 1/2 Importando el proyecto en headless…"
set +e
"$GODOT_BIN" --headless --path "$RAIZ" --import 2>&1 | tee "$REGISTROS/importacion.log"
set -e
if grep -E "$PATRON_ERROR" "$REGISTROS/importacion.log" >/dev/null; then
	echo
	echo "FALLO: la importación ha dado errores:"
	grep -E "$PATRON_ERROR" "$REGISTROS/importacion.log"
	exit 1
fi
echo "Importación correcta."

echo "== 2/2 Ejecutando tests…"
set +e
# --xr-mode off: en los tests no se intenta arrancar OpenXR (no hay gafas).
"$GODOT_BIN" --headless --path "$RAIZ" --xr-mode off \
	-s res://addons/gut/gut_cmdln.gd \
	-gdir=res://tests -ginclude_subdirs -gprefix=test_ -gexit \
	2>&1 | tee "$REGISTROS/tests.log"
CODIGO_TESTS=${PIPESTATUS[0]}
set -e

if [[ $CODIGO_TESTS -ne 0 ]]; then
	echo
	echo "FALLO: hay tests que no pasan (código $CODIGO_TESTS)."
	exit 1
fi
if grep -E "SCRIPT ERROR|Parse Error" "$REGISTROS/tests.log" >/dev/null; then
	echo
	echo "FALLO: hay scripts con errores durante los tests:"
	grep -E "SCRIPT ERROR|Parse Error" "$REGISTROS/tests.log"
	exit 1
fi

echo
echo "TODO CORRECTO: el proyecto importa sin errores y los tests pasan."
