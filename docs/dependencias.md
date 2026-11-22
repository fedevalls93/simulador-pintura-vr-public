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
  `tests/test_calidad.gd` falla si alguno se pierde o cambia). Los tres primeros salieron de
  la **primera prueba del APK en una Pico 4 Enterprise** (5 nov 2026: runtime *Pico(XRT)
  3.0.1*, OpenXR 1.0, GPU Adreno 650); con ellos funciona a 72 FPS (GPU 4,5 ms en el menú):

  | Ajuste | Valor por defecto de Godot | Qué pasaba con el de por defecto |
  |---|---|---|
  | `openxr/foveation_eye_tracked=false` | `true` | **El runtime de Pico se caía al arrancar**: Godot pide un foveado que sigue los ojos y la Pico 4 Enterprise no tiene seguimiento de ojos. |
  | `openxr/foveation_with_subsampled_images=false` | `true` | **La imagen salía deformada e ilegible**: con imágenes submuestreadas, las gafas reescalan la imagen como si Godot la hubiera dibujado a trozos con menos resolución (lo más probable es que Godot no la dibuje así en este proyecto). |
  | `openxr/target_api_version="1.0.0"` | vacío (Godot pide OpenXR 1.1) | **Los mandos no tenían señal y la pistola se quedaba en el suelo**: el runtime acepta 1.1, pero con 1.1 no llegan los datos de los mandos (seguramente por cómo trata el runtime de Pico los perfiles de mando en 1.1). Con 1.0 funcionan. |
  | `openxr/extensions/hand_tracking=false` | `false` | Ya es el valor por defecto, pero tiene que estar **escrito**: el plugin lo lee al cargarse, antes de que Godot lo declare, y si no está escribe `WARNING: Property not found: 'xr/openxr/extensions/hand_tracking'` (en el editor y en `adb logcat`). |

  Con `foveation_eye_tracked=false` se usa el foveado fijo (más detalle en el centro de la
  imagen), que el simulador regula con el preset de calidad (`foveacion_nivel`).
  **Cuidado con el editor de Godot:** si algún día se guarda la configuración del proyecto
  desde el editor, puede quitar líneas que coinciden con el valor por defecto o reordenar el
  fichero. Si el test avisa, hay que volver a poner la línea que falte, tal cual está aquí.
- **En el preset de las Pico** (`data/calidad/pico_standalone.tres`) también se subió en esa
  prueba la escala de resolución de 0,8 a **1,0** (`escala_resolucion`): a 0,8 sobraba margen
  (72 FPS, GPU 4,5 ms en el menú). Falta medir con 1,0 (ver `docs/pruebas-pendientes-gafas.md`).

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

## Para ver la pantalla de las gafas en el modo feria (opcional, fuera del proyecto)

Solo en el ordenador del profesor, **sin tocar el proyecto** ni el APK; no hace falta para jugar ni exportar.
Sirve para enseñar en una pantalla lo que ve el visitante con el APK, donde no existe la vista de espectador
(`docs/docente/modo-feria.md`). Aún sin probar con las Pico 4.

- **scrcpy** (Genymobile, licencia Apache 2.0): duplica la pantalla de un dispositivo Android por cable USB.
  Windows: `winget install --id Genymobile.scrcpy`; Mac: `brew install scrcpy`.
- **adb** (herramientas de Android de Google): viene con scrcpy en Windows; en el Mac,
  `brew install --cask android-platform-tools` (si ya se hizo `export/preparar_mac.sh`, ya está).
- **Cast to Browser** (función de la propia gafa Pico): no se instala nada; solo un navegador Chromium.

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

## Monado: gafas simuladas para probar OpenXR sin gafas (opcional, solo Linux)

- **Para qué:** comprobar en un Linux sin gafas cómo se comporta el simulador con un runtime
  OpenXR de verdad (dos ojos, swapchains de OpenXR). Se usó para buscar el error multivista
  de las Pico (`docs/rendimiento.md`, *Registro de las gafas*). No lo usan `tools/check.sh` ni
  los demás scripts: es solo para quien quiera repetir esa prueba.
- **Licencia:** Boost 1.0 (libre). Web: monado.freedesktop.org
- **Cómo instalarlo (Ubuntu 24.04):** `sudo apt-get install monado-service libopenxr1-monado
  mesa-vulkan-drivers xvfb`. Para usarlo, con una pantalla virtual (`Xvfb :99 &` y
  `export DISPLAY=:99 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`):
  `sleep infinity | XRT_COMPOSITOR_FORCE_XCB=1 SIMULATED_ENABLE=1 monado-service &` y después
  `tools/bin/godot --path . --rendering-driver vulkan --rendering-method mobile -- --calidad=pico_standalone`
  (sin `--xr-mode off`). En la consola debe salir `[principal] Gafas detectadas (OpenXR): modo VR.`
- **Límites:** no tiene foveado (`XR_FB_foveation`) ni mandos, va a unos 8 FPS (todo por
  software) y no imita el driver de la Adreno: lo que solo pasa en la Pico hay que verlo
  en la Pico.

### Prueba del ciclo de la sesión con Monado (quitarse y ponerse las gafas)

Monado no puede simular que el alumno se quita las gafas, pero sí que **otro programa le quita
el foco** al simulador y se lo devuelve (es lo mismo que abrir el menú de la Pico): con el
simulador en marcha como arriba, arrancar un segundo programa OpenXR y cambiar el foco con
`monado-ctl -p <id> ; monado-ctl -f <id>` (los id salen con `monado-ctl` sin nada). En la
consola del simulador deben salir, en orden, `[sesion_xr] FOCUSED -> VISIBLE`,
`VISIBLE -> SYNCHRONIZED` y, al devolverle el foco, `SYNCHRONIZED -> VISIBLE` y
`VISIBLE -> FOCUSED`, con `[xr] Gafas en uso.` y la imagen sin congelarse (líneas
`[rendimiento]` cada 5 s). Hecho en noviembre de 2026 con la práctica y con la portada (dos
ciclos seguidos): correcto. Lo que Monado no hace (`STOPPING`, pausa de Android) lo cubren los
tests (`tests/xr/test_ciclo_sesion_xr.gd`).

## Portada: sonidos y logotipo (obra propia)

- **Sonidos** (`portada/sonido/`): música y efectos generados por síntesis con
  `tools/generar_sonidos_portada.py`. Obra propia del proyecto, **CC0** (dominio público). Solo
  hace falta para volver a generarlos: Python 3 con `numpy` (`pip install numpy`) y `ffmpeg` con
  libvorbis (en el Mac, `brew install ffmpeg`). El simulador no los necesita para funcionar.
- **Logotipo** (`portada/logotipo/logotipo.svg`) e imágenes que salen de él (icono y pantalla de
  arranque, `tools/generar_imagenes_portada.gd`, con el propio Godot): obra propia, **CC0**.
- **Fuentes** de los menús: las mismas Barlow de `ui/estilo/fuentes/` (SIL OFL, ver `OFL.txt`).

## Avisos conocidos sin importancia

- Al cerrar el simulador, Godot 4.7.2 puede escribir
  `WARNING: 7 RIDs of type "Texture" were leaked.` Venía del atlas de reflejos que Godot
  creaba para la sonda de reflejos de la cabina (ya no hay sonda desde el 12 nov 2026: si no
  vuelve a salir, borrar este aviso) y solo pasaba al salir del programa: no gastaba
  memoria mientras se usaba. Se ha comprobado que no viene del sistema de pintura (que
  libera sus texturas al cambiar de pieza o terminar).

## Evaluadas y descartadas

- **GPU Texture Painter** (MIT, github.com/maantho/gpu-texture-painter): evaluado como
  base del sistema de pintura y **descartado**: mezcla color, no acumula espesor, y la
  cantidad pintada depende de la resolución de su cámara. Detalles en `paint/README.md`.
  El sistema de pintura es propio y no añade dependencias.

## Modelo 3D de la pistola (Cults3D)

- **Para qué:** la pistola del simulador (`assets/pistola/`). Sustituye a la geometría provisional.
- **Origen:** Cults3D, pistola de pintura de gravedad en STL (`assets/pistola/fuente/pistola_cults3d.stl`).
- **Licencia:** **de uso personal**, comprada por Fede. **No se redistribuye**: ni el STL ni los `.glb`
  que salen de él (`pistola_pc.glb`, `pistola_pico.glb`) pueden salir del repositorio, que es **privado**.
  No hacer público el repositorio, no subir el modelo a otro sitio y no incluirlo en descargas públicas.
  Los APK y la versión Windows exportados con el modelo dentro tampoco se publican: son para uso en el instituto.
- **Si algún día hace falta publicar o repartir el simulador:** quitar `assets/pistola/` y pedir al
  autor una licencia que lo permita, o sustituir el modelo (`gun/README.md`, «Cambiar el modelo»).
- **Conversión STL → `.glb`:** `tools/blender/convertir_pistola.py`, con **Blender 5.2** (gratuito, licencia
  GPL; blender.org → Download, versión para Mac con Apple Silicon). Usa solo lo que trae Blender (su Python con
  numpy, Cycles para hornear y el exportador de glTF): no hay que instalar nada más. Solo hace falta para
  regenerar los `.glb`: para jugar o exportar basta con los `.glb` ya generados. Cómo lanzarlo:
  `gun/README.md`, «Cambiar el modelo de la pistola». (Sustituye a la versión anterior en Python con
  trimesh y fast-simplification, que no horneaba el detalle y dejaba facetas.)

## Modelo 3D de la cabina (obra propia)

- **Para qué:** la cabina del simulador (`assets/cabina/`: `cabina_pc.glb`, `cabina_pico.glb` y la panorámica
  `panoramica_pieza.exr`). Sustituye a la cabina provisional generada por código.
- **Origen y licencia:** modelada por código en Blender (`tools/blender/crear_cabina.py`, a partir de
  `data/cabina/por_defecto.tres`). Obra propia del proyecto, sin modelos ni texturas de terceros. Las capturas
  de SketchUp que se usaron de referencia no se copian.
- **Para regenerarla:** **Blender 5.2** (el mismo que la pistola; Cycles para hornear y el exportador de glTF,
  que vienen con Blender). Solo hace falta para volver a generar los ficheros: para jugar o exportar basta con
  los ya generados. Cómo lanzarlo: `booth/README.md`, «Cambiar la cabina».
