# assets/ — modelos, texturas y HDRI

**Responsabilidad:** ficheros gráficos que no son código: modelos `.glb` (glTF 2.0)
exportados desde Blender o Fusion, texturas y HDRI.

Organización prevista: `assets/pistolas/`, `assets/piezas/`, `assets/cabina/`, `assets/hdri/`.

No tiene interfaz de código. Las fichas de `data/` apuntan aquí con rutas `res://assets/…`.

## Contenido

| Carpeta | Qué hay | Lo genera |
|---|---|---|
| `pistola/` | `pistola_pc.glb`, `pistola_pico.glb` y sus texturas horneadas | `tools/blender/convertir_pistola.py` (`gun/README.md`) |
| `cabina/` | `cabina_pc.glb`, `cabina_pico.glb`, sus atlas de luz horneada y `panoramica_pieza.exr` | `tools/blender/crear_cabina.py` (`booth/README.md`) |
