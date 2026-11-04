# export/ — exportación Android y Windows

**Responsabilidad:** todo lo necesario para generar el APK de las Pico y el ejecutable
de Windows: documentación de los presets, plantillas y ficheros auxiliares.

Nota técnica: Godot exige que los presets estén en `export_presets.cfg` **en la raíz**
del proyecto, no en esta carpeta. Ese fichero sí se sube al repositorio; las
contraseñas del keystore de Android van en `.godot/export_credentials.cfg`, que no se sube.

Previsto (tarea de exportación):

- Preset **Windows Desktop** (renderer Forward+, calidad alta, PC VR por cable).
- Preset **Android Pico** (renderer Mobile, plugin *Godot OpenXR Vendors*, calidad reducida,
  sin post-procesado pesado).
- `export/instalar_apk.sh`: instala el APK en las gafas por `adb` desde el Mac.
