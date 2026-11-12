# tools/ — scripts de desarrollo

Godot ignora esta carpeta (fichero `.gdignore`).

| Script | Qué hace |
|---|---|
| `check.sh` | Instala lo que falte, comprueba que Godot es el 4.7, importa el proyecto en headless y pasa todos los tests. Es la comprobación que debe dar "TODO CORRECTO" antes de cada Pull Request. |
| `instalar_dependencias.sh` | Descarga Godot 4.7.2 (si no hay otro 4.7) en `tools/bin/` y GUT 9.7.1 en `addons/gut/` (cambia otra versión de GUT si la encuentra). |
| `blender/convertir_pistola.py` | **Con Blender** (no con Godot): convierte el STL de la pistola en los `.glb` de PC y Pico (corrige proporciones, decima, desenvuelve, hornea mapa de normales y oclusión desde el STL completo, pone los materiales), recoloca `PuntaBoquilla` y renderiza `docs/capturas/pistola-perfil.png`. Lee `data/modelo_pistola/por_defecto.tres`. Cómo lanzarlo: `gun/README.md`. |
| `blender/crear_cabina.py` | **Con Blender** (no con Godot): modela la cabina de pintura, hornea su luz con Cycles en un atlas, exporta los `.glb` de PC y Pico, renderiza la panorámica de reflejos `assets/cabina/panoramica_pieza.exr` y las capturas `docs/capturas/cabina-*.png`. Lee `data/cabina/por_defecto.tres`. Cómo lanzarlo: `booth/README.md`. |
| `capturas.sh` | Renderiza las capturas de `docs/capturas/` con la escena principal y una práctica pintada con el ratón (`capturas.sh menus`: portada, menú de pausa, menú de mano y "Repetir sesiones"; `capturas.sh navegacion`: un panel por menú en `docs/capturas/menus/`). Necesita pantalla (en Linux sin pantalla usa Xvfb y Vulkan por software). |
| `comprobar_menus.sh` | Carga cada pantalla (menús, pausa, menú de mano, portada, editor y el panel de la práctica pintando) con el tamaño de panel de las Pico y comprueba que ningún control se corta, que **no hace falta desplazar nada** (salvo las pantallas documentadas que no caben ni a 60° × 45°) y que se cumplen los mínimos de legibilidad de `data/legibilidad/` (grados visuales de texto, títulos y botones a la distancia real de cada panel, 5 % de aire). Escribe una tabla por menú; no necesita pantalla. Ver `docs/menus.md`. |
| `generar_sonidos_portada.py` | Vuelve a generar los sonidos de la portada (`portada/sonido/`). Necesita Python 3 con numpy y ffmpeg. |
| `generar_imagenes_portada.gd` | Vuelve a generar el icono y la imagen de arranque desde `portada/logotipo/logotipo.svg` (con Godot). |
| `sacar_informes_gafas.sh` | Copia al Mac (Escritorio/informes-gafas) los informes, el historial y el progreso del tutorial guardados dentro de las Pico conectadas por USB. Guía: `docs/informes-gafas.md`. |
| `comun.sh` | Funciones compartidas y versiones del proyecto (Godot 4.7.2, GUT 9.7.1). |

Se puede elegir el Godot con la variable `GODOT=/ruta/al/ejecutable`, y probar otras
versiones de descarga con `GODOT_VERSION=4.7.1-stable` y `GUT_VERSION=v9.7.0`.
