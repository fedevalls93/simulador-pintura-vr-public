# Dependencias

Todo lo que el proyecto necesita y no está escrito por nosotros.

## Godot 4 (motor)

- **Para qué:** es el motor del simulador.
- **Versión:** **4.7.2** (decisión del proyecto: Godot 4.7 en todo). Mínimo 4.6, porque lo
  exige el plugin OpenXR Vendors 5.x. La versión está fijada en `tools/comun.sh`.
- **Cómo instalarlo en el Mac:** ver `docs/como-ejecutar.md`.
- **Para los scripts automáticos:** `tools/instalar_dependencias.sh` lo descarga en
  `tools/bin/` desde github.com/godotengine/godot si no encuentra otro Godot 4.7
  (`/Applications/Godot.app`, la variable `GODOT` o `godot` en el PATH). `tools/check.sh`
  se niega a seguir con otra versión y explica qué hacer.
  En Linux sirve el ejecutable normal con la opción `--headless`: no hace falta
  un Godot especial "headless".

## GUT — Godot Unit Test (tests)

- **Para qué:** ejecutar los tests automáticos en headless (`tools/check.sh`).
- **Licencia:** MIT. Web: github.com/bitwes/Gut
- **Por qué GUT y no gdUnit4:** se ejecuta por línea de comandos solo con el propio
  Godot, sin herramientas adicionales, y los tests son scripts GDScript sencillos.
- **Versión:** **9.7.1** (fijada en `tools/comun.sh`). Con Godot 4.7 hace falta GUT 9.7 o
  posterior (GUT 9.5 falla al arrancar).
- **Cómo se instala:** `tools/instalar_dependencias.sh` (o directamente `tools/check.sh`)
  la descarga en `addons/gut/`. Esa carpeta **no se sube al repositorio** (está en
  `.gitignore`): cada equipo la descarga la primera vez. Si encuentra otra versión de GUT
  (por ejemplo la 9.5 de antes), la cambia sola por la 9.7.1.

## Godot OpenXR Vendors (plugin oficial para las Pico)

- **Para qué:** el APK necesita el cargador OpenXR de Pico para funcionar en las gafas.
  Lo da este plugin (y el preset de exportación `Android Pico 4` lo activa).
- **Licencia:** MIT. Web: github.com/GodotVR/godot_openxr_vendors
- **Versión:** 5.1.0 (fijada en `export/instalar_openxr_vendors.sh`). La 5.x necesita
  Godot 4.6 o posterior.
- **Cómo se instala:** `export/instalar_openxr_vendors.sh` (también lo llaman
  `export/preparar_mac.sh` y `export/exportar_android.sh`). Va a
  `addons/godotopenxrvendors/`, que **no se sube al repositorio** (~85 MB).
- **Ajustes de OpenXR necesarios para las Pico** (están en `project.godot`, sección `[xr]`;
  `tests/test_calidad.gd` comprueba que no se pierdan):
  - `openxr/foveation_eye_tracked=false` — **obligatorio**. Godot pide por defecto el foveado
    que sigue los ojos, pero la Pico 4 Enterprise no tiene seguimiento de ojos y **el runtime
    de Pico se cae al arrancar** (pasó en la primera prueba, 5 nov 2026). Con `false` se usa
    el foveado fijo (más detalle en el centro de la imagen), que el simulador regula con el
    preset de calidad (`foveacion_nivel`).
  - `openxr/extensions/hand_tracking=false` — seguimiento de manos apagado (se usan los
    mandos). Es el valor por defecto, pero tiene que estar **escrito** en el fichero: el
    plugin lo lee al cargarse, antes de que Godot lo declare, y si no está escribe
    `WARNING: Property not found: 'xr/openxr/extensions/hand_tracking'` (en el editor y en
    `adb logcat`). Si algún día se guarda la configuración del proyecto desde el editor de
    Godot y esta línea desaparece, el test avisa: hay que volver a ponerla.

## Para exportar (solo en el Mac)

Todo lo instala `export/preparar_mac.sh`; detalle en `docs/instalacion-mac.md`.

- **Homebrew:** instalador de programas para Mac (brew.sh). Se usa para instalar los dos
  siguientes.
- **Java 17 (Temurin):** Godot lo necesita para compilar el APK (Gradle). Paquete
  `temurin@17` de Homebrew.
- **Herramientas y SDK de Android (Google):** `android-commandlinetools` de Homebrew,
  más los paquetes `platform-tools` (incluye `adb`), `build-tools`, `platforms` y `ndk`
  en las versiones que pide cada versión de Godot (el script las lee de sus plantillas).
- **Plantillas de exportación de Godot** (~1,2 GB): `export/instalar_plantillas.sh` o
  *Editor → Gestionar plantillas de exportación*.
- **Gradle:** lo descarga solo la primera exportación del APK.

## Para usar las gafas en el PC

Ver `docs/instalacion-pc.md`: controlador NVIDIA, PICO Business Streaming y SteamVR.

## Tipografía Barlow y Barlow Condensed (menús)

- **Para qué:** letra de todos los menús (VR y ventana del profesor). Diseñada a partir de
  la rotulación de carreteras: muy legible a distancia y con aspecto industrial.
- **Licencia:** SIL Open Font License 1.1 (libre, se puede distribuir con el programa).
  Copia de la licencia en `ui/estilo/fuentes/OFL.txt`. Autores: The Barlow Project (github.com/jpt/barlow).
- **Cómo se instala:** ya está dentro del repositorio (`ui/estilo/fuentes/*.woff2`, juego de
  caracteres latino, unos 22 KB cada una). No hay que hacer nada.
- **De dónde salen:** paquetes `@fontsource/barlow` y `@fontsource/barlow-condensed` 5.3.0
  del registro npm (son las mismas fuentes de Google Fonts en formato WOFF2).

## Sonidos del simulador (audio/)

- **Origen:** **generados por código** al arrancar el simulador (`audio/generador_sonidos.gd`):
  ruido filtrado, senos y envolventes, con semillas fijas (siempre suenan igual). Son obra
  propia del proyecto, escritos para él: **no hay ningún fichero de audio ni sonido de
  terceros**, así que no hay licencias que cumplir ni atribuciones que hacer.

  | Sonido | Origen | Licencia |
  |---|---|---|
  | Siseo del aire de la pistola | Generado por código (`GeneradorSonidos.aire`) | Del proyecto |
  | Pulverización de la pintura | Generado por código (`GeneradorSonidos.pintura`) | Del proyecto |
  | Compresor | Generado por código (`GeneradorSonidos.compresor`) | Del proyecto |
  | Extracción de la cabina | Generado por código (`GeneradorSonidos.extraccion`) | Del proyecto |
  | Clic de los menús | Generado por código (`GeneradorSonidos.clic`) | Del proyecto |

- **No añade dependencias:** usa solo lo que trae Godot (`AudioStreamWAV`,
  `AudioStreamPlayer3D`, `AudioEffectReverb`, `WorkerThreadPool`). No hay que instalar nada.
- **Si en el futuro se usan grabaciones** (campos `sonido_*` de `data/audio/por_defecto.tres`):
  solo con licencia **CC0** (dominio público), guardadas en `assets/` y anotadas en esta tabla
  con la web de origen, el autor y la licencia.

## Vulkan por software para los tests de GPU y las capturas (opcional, solo Linux)

- **Para qué:** los tests del motor de pintura en GPU (`tests/paint/test_motor_gpu.gd`) y
  las capturas de `docs/capturas/` (`tools/capturas.sh`) necesitan una tarjeta con Vulkan
  y una pantalla. En el Mac y en el PC basta con la tarjeta del equipo. En un Linux sin
  tarjeta (servidores, integración continua, el entorno de Claude) se usa *lavapipe*, el
  Vulkan por software de Mesa, con una pantalla virtual (Xvfb).
- **No hace falta para `tools/check.sh`:** en headless esos tests salen como pendientes.
- **Cómo instalarlo (Ubuntu):** `sudo apt-get install mesa-vulkan-drivers xvfb` y después:
  `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a tools/bin/godot --path . --xr-mode off --rendering-driver vulkan -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gprefix=test_ -gexit`
  (`tools/capturas.sh` ya lo hace solo si no hay pantalla).

## Avisos conocidos sin importancia

- Al cerrar el simulador, Godot 4.7.2 puede escribir
  `WARNING: 7 RIDs of type "Texture" were leaked.` Viene del atlas de reflejos que Godot
  crea para la sonda de reflejos de la cabina y solo pasa al salir del programa: no gasta
  memoria mientras se usa. Se ha comprobado que no viene del sistema de pintura (que
  libera sus texturas al cambiar de pieza o terminar).

## Evaluadas y descartadas

- **GPU Texture Painter** (MIT, github.com/maantho/gpu-texture-painter): evaluado como
  base del sistema de pintura y **descartado**: mezcla color, no acumula espesor, y la
  cantidad pintada depende de la resolución de su cámara. Detalles en `paint/README.md`.
  El sistema de pintura es propio y no añade dependencias.
