# tools/ — scripts de desarrollo

Godot ignora esta carpeta (fichero `.gdignore`).

| Script | Qué hace |
|---|---|
| `check.sh` | Instala lo que falte, importa el proyecto en headless y pasa todos los tests. Es la comprobación que debe dar "TODO CORRECTO" antes de cada Pull Request. |
| `instalar_dependencias.sh` | Descarga Godot (si no hay otro) en `tools/bin/` y GUT en `addons/gut/`. |
| `comun.sh` | Funciones compartidas (dónde está Godot, última versión en GitHub). |

Se puede elegir el Godot con la variable `GODOT=/ruta/al/ejecutable`, y fijar versiones
de descarga con `GODOT_VERSION=4.5.1-stable` y `GUT_VERSION=v9.5.0`.
