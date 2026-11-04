# Dependencias

Todo lo que el proyecto necesita y no está escrito por nosotros.

## Godot 4 (motor)

- **Para qué:** es el motor del simulador.
- **Versión:** la última 4.x estable.
- **Cómo instalarlo en el Mac:** ver `docs/como-ejecutar.md`.
- **Para los scripts automáticos:** `tools/instalar_dependencias.sh` lo descarga en
  `tools/bin/` desde github.com/godotengine/godot si no encuentra otro Godot
  (`/Applications/Godot.app`, la variable `GODOT` o `godot` en el PATH).
  En Linux sirve el ejecutable normal con la opción `--headless`: no hace falta
  un Godot especial "headless".

## GUT — Godot Unit Test (tests)

- **Para qué:** ejecutar los tests automáticos en headless (`tools/check.sh`).
- **Licencia:** MIT. Web: github.com/bitwes/Gut
- **Por qué GUT y no gdUnit4:** se ejecuta por línea de comandos solo con el propio
  Godot, sin herramientas adicionales, y los tests son scripts GDScript sencillos.
- **Cómo se instala:** `tools/instalar_dependencias.sh` (o directamente `tools/check.sh`)
  descarga la última versión en `addons/gut/`. Esa carpeta **no se sube al repositorio**
  (está en `.gitignore`): cada equipo la descarga la primera vez.
  Para fijar una versión: `GUT_VERSION=v9.5.0 tools/instalar_dependencias.sh`.

## Pendientes (se añadirán en sus tareas)

- **Godot OpenXR Vendors** (plugin oficial): necesario para el APK de las Pico.
- **GPU Texture Painter** (MIT, github.com/maantho/gpu-texture-painter): se evaluará
  como base del sistema de pintura.
