# export/ — exportación Android (Pico) y Windows (PC VR)

**Responsabilidad:** todo lo necesario para generar el APK de las Pico y el ejecutable de
Windows desde el Mac, e instalar el APK en las gafas.

Guías para Fede: `docs/instalacion-mac.md` (APK y Pico) y `docs/instalacion-pc.md` (PC).

## Presets

Godot exige que los presets estén en `export_presets.cfg` **en la raíz** del proyecto.

| Preset | Plataforma | Qué lleva |
|---|---|---|
| `Android Pico 4` | Android | Gradle build, solo arm64, XR Mode = OpenXR, plugin **Pico** de *Godot OpenXR Vendors* (ningún otro fabricante), sin permisos extra (ni internet, ni micrófono, ni cámara, ni almacenamiento externo), pantalla completa inmersiva. Paquete `es.iesvalldalba.simuladorpintura`. |
| `Windows PC VR` | Windows Desktop | x86_64, texturas S3TC/BPTC, `.pck` aparte, `.console.exe` para ver mensajes. |

- **Orientación:** en Godot 4 no está en el preset sino en `project.godot`
  (`display/window/handheld/orientation`): horizontal, que es su valor por defecto (el
  editor puede borrar la línea al guardar, y sigue siendo horizontal). En modo OpenXR el
  APK la fuerza igual.
- **Renderer:** Forward+ en Windows (con Vulkan, el que usan SteamVR y Pico Streaming),
  Mobile en Android (`project.godot`).
- **Calidad:** la elige sola el autoload `Calidad` según la plataforma (`data/calidad/`).
- Se excluyen `tests/` y `addons/gut/` (no hacen falta para jugar).
- **Firma del APK:** se exporta en modo depuración, firmado con la clave de pruebas que
  Godot crea en el Mac. Basta para instalar por cable en las gafas del centro. Para
  publicarlo en una tienda haría falta una clave propia (no previsto).

## Scripts

| Script | Qué hace |
|---|---|
| `preparar_mac.sh` | Una vez: Java 17, SDK de Android (versiones que pide Godot), plantillas, plugin Vendors. |
| `instalar_plantillas.sh` | Descarga las plantillas de exportación de la versión de Godot instalada. |
| `instalar_openxr_vendors.sh` | Descarga el plugin *Godot OpenXR Vendors* en `addons/godotopenxrvendors/` (no se sube al repositorio). |
| `exportar_android.sh` | Genera `export/build/simulador-pintura-pico.apk`. |
| `instalar_apk.sh` | Instala el APK por `adb` en todas las Pico conectadas y lo abre. |
| `exportar_windows.sh` | Genera `export/build/windows/` y `export/build/SimuladorPinturaVR-windows.zip`. |
| `comun_export.sh` | Funciones compartidas. |

`export/build/` y `android/` (plantilla de compilación de Android que instala Godot) no se
suben al repositorio.
