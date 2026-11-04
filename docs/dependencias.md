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

## Vulkan por software para los tests de GPU (opcional, solo Linux)

- **Para qué:** los tests del motor de pintura en GPU (`tests/paint/test_motor_gpu.gd`)
  necesitan una tarjeta con Vulkan. En el Mac y en el PC basta con la tarjeta del equipo.
  En un Linux sin tarjeta (servidores, integración continua) se puede usar *lavapipe*,
  el Vulkan por software de Mesa, con una pantalla virtual (Xvfb).
- **No hace falta para `tools/check.sh`:** en headless esos tests salen como pendientes.
- **Cómo instalarlo (Ubuntu):** `sudo apt-get install mesa-vulkan-drivers xvfb` y después:
  `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a tools/bin/godot --path . --xr-mode off --rendering-driver vulkan -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gprefix=test_ -gexit`

## Evaluadas y descartadas

- **GPU Texture Painter** (MIT, github.com/maantho/gpu-texture-painter): evaluado como
  base del sistema de pintura y **descartado**: mezcla color, no acumula espesor, y la
  cantidad pintada depende de la resolución de su cámara. Detalles en `paint/README.md`.
  El sistema de pintura es propio y no añade dependencias.

## Pendientes (se añadirán en sus tareas)

- **Godot OpenXR Vendors** (plugin oficial): necesario para el APK de las Pico.
