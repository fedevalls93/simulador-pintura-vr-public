# booth/ — cabina de pintura

**Responsabilidad:** escena estática de la cabina, con la **luz horneada** en Blender y dibujada
sin sombreado, y los reflejos que ve la pieza. El presupuesto gráfico es para la pieza, la
pintura y la pistola: la cabina no se ilumina en tiempo real.

## Contenido

| Fichero | Qué es |
|---|---|
| `cabina.tscn` / `cabina.gd` | Escena de la cabina (clase `Cabina`). Es la que se instancia. |
| `cabina_modelada.tscn` / `.gd` | Nodo `Geometria`: carga el `.glb` de la cabina (PC o Pico) y tiene los 6 focos que iluminan la pieza. |
| `ficha_cabina.gd` | Clase de la ficha `data/cabina/por_defecto.tres` (medidas, rutas, luz, presupuesto). |
| `luminaria.gdshader` | Difusores de las luminarias: un color fijo muy por encima del blanco. |
| `reflejos_cabina.gd` | Pone la panorámica de la cabina como cielo de reflejos (Cabina y portada). |
| `entorno_cabina.tres` | Entorno: interior sin cielo visible, luz ambiente suave, tonemap AgX neutro. |
| `vista_previa.tscn` / `.gd` | Herramienta para ver la cabina sin gafas (no forma parte del simulador). |
| `../assets/cabina/` | `cabina_pc.glb`, `cabina_pico.glb`, sus atlas y `panoramica_pieza.exr` (los genera Blender). |
| `../tools/blender/crear_cabina.py` | El script de Blender que modela, hornea y exporta todo lo anterior. |

## La cabina

Industrial, de **tiro descendente**, **7 × 4 × 2,8 m** (largo × ancho × alto): el aire entra por
el **filtro plenum** del techo plano y sale por el **foso con rejilla** del suelo, bajo la zona de
la pieza (4,8 × 1,6 m). Las aristas largas del techo van en **chaflán** y en cada chaflán hay una
fila de **3 luminarias con difusor**. Paredes de **paneles de chapa blanca con juntas** y zócalo
de inox. Pared delantera (x negativa, detrás del alumno): **puerta doble** con ventanas verticales
y **marco verde azulado**, con una **luminaria vertical** a cada lado (las que refleja el barniz al
mirar una chapa de frente). Lateral z negativa: **puerta de personal** con ventana, y a su lado el
**panel de mandos** (pantalla, pilotos, selector, seta de emergencia) y el **manómetro**. Sin
marcas ni textos. Sin ventiladores ni grupo de aire: desde dentro no se ven.

Capturas (renders de Blender con el atlas tal cual, como se ve en Godot):
`docs/capturas/cabina-alumno.png` (lo que ve el alumno al pintar), `cabina-puerta.png`,
`cabina-lateral.png` y `cabina-techo.png`.

| Versión | Triángulos | Materiales | Atlas | Cuándo |
|---|---|---|---|---|
| `cabina_pc.glb` | ~3.700 (máx. 100.000) | 2 | 4096 px | preset PC |
| `cabina_pico.glb` | ~2.200 (máx. 25.000) | 2 (máx. 4) | 2048 px | preset Pico |

El detalle (juntas, polvo de overspray, la rejilla) va en el atlas, no en triángulos. La versión
PC lleva además cantos biselados y cilindros más redondos. Atlas comprimidos en VRAM (en la Pico,
2048 px ≈ 5 MB con mipmaps).

## Interfaz pública

Escena `booth/cabina.tscn` (script `Cabina`):

- `obtener_punto_pieza() -> Transform3D` — centro de la pieza; su eje −Z mira al alumno.
- `obtener_punto_alumno() -> Transform3D` — en el suelo; su eje −Z mira a la pieza.
- `obtener_aabb_interior() -> AABB` — caja interior (suelo a techo).
- `obtener_altura_pared_m() -> float` — hasta dónde sube la pared recta (después, el chaflán).
- `luces() -> Array[Light3D]` — los 6 focos del techo (solo iluminan pieza y pistola).
- `luz_simple() -> DirectionalLight3D` — luz única de las Pico (ver *Iluminación*).
- `aplicar_calidad(preset: PresetCalidad)` — la llama sola al recibir `Calidad.preset_aplicado`:
  focos del techo o luz simple (`iluminacion_simple`), sombras, reflejos de la panorámica
  (`reflejos_panoramica`) y *glow*. El `.glb` (PC o Pico, `ruta_modelo_cabina`) lo cambia
  `CabinaModelada` con el mismo aviso.

No usa `EventBus`. El soporte de la pieza lo pone `pieces/` (depende del tamaño de cada pieza).
`ReflejosCabina` (clase estática) la usa también la portada para que su pieza refleje la cabina.

## Paredes y menús

Los paneles de menú se anclan a una pared de la cabina (`ui/anclaje/`, `data/anclaje_paneles/`). Las paredes se
nombran **desde donde empieza el alumno mirando a la pieza** (`obtener_punto_alumno()`): `izquierda`, `derecha`,
`fondo` (detrás de la pieza) y `entrada` (detrás de él). Los menús van en la **derecha**: la izquierda lleva la
puerta de personal y el panel de mandos. La pared recta sube hasta `obtener_altura_pared_m()` (2,2 m); por encima
viene el chaflán del techo, así que ningún panel pasa de ahí. No hay geometría nueva: los paneles son de `ui/`.

## Iluminación

- **La cabina:** su luz (directa e indirecta, con el color de cada material) está **horneada con
  Cycles** en un atlas. En Godot va **sin sombreado** (*unshaded*): se ve tal cual, ninguna luz en
  tiempo real la toca, no proyecta sombras y no hay `LightmapGI` (el horneado es el de Blender).
  Brillo medio del atlas: `exposicion_media_atlas` de la ficha. **PENDIENTE VALIDAR (gafas).**
- **Focos del techo** (`Geometria/Luces`): 6 `SpotLight3D`, cada uno 3 cm delante de una
  luminaria de los chaflanes, apuntando al suelo. Iluminan en tiempo real **solo lo que se
  mueve**: pieza y pistola. Sin horneado (`light_bake_mode` desactivado). En la portada, los haces
  de luz cuelgan de ellos.
- **Luz simple (solo Pico)** (`LuzSimple`): una `DirectionalLight3D` sin sombras, que viene de
  detrás del alumno y desde arriba. Con el preset de las Pico sustituye a los 6 focos (6 focos en
  tiempo real costaban demasiado en cada píxel: `docs/rendimiento.md`). Energía **PENDIENTE
  VALIDAR (gafas)**: ahora 1.
- **Luminarias:** sus difusores se pintan con `luminaria.gdshader`, **12 veces el blanco**
  (`energia_luminarias`). Muy alto a propósito: un barniz refleja ~4 % de lo que tiene delante, y
  sobre pintura blanca solo se ve el reflejo de algo muy brillante, como un fluorescente. Con el
  *glow* del PC, además, brillan. **PENDIENTE VALIDAR (gafas):** si deslumbran, bajarlo (no hace
  falta volver a hornear el atlas, pero sí la panorámica).
- **Reflejos:** `panoramica_pieza.exr`, una **panorámica 360°** renderizada con Cycles desde el
  centro de la pieza con los materiales finales (atlas y luminarias), en HDR. `ReflejosCabina` la
  pone como **cielo** del entorno: el cielo no se dibuja (el fondo es un color) y solo se usa para
  los reflejos; Godot lo convierte una vez en un mapa de radiancia. Sustituye a la sonda de
  reflejos de antes (que había que capturar al arrancar). La luz ambiente sigue siendo un **color
  fijo**: si saliera del cielo, las luminarias iluminarían toda la pieza. Activos en el PC; en las
  Pico, **apagados hasta medir los FPS con gafas** (`reflejos_panoramica` en
  `data/calidad/pico_standalone.tres`; `docs/pruebas-pendientes-gafas.md`).
- En las Pico (renderizador Mobile) no hay *clearcoat*: el material de acabado de paint/ sube en
  su lugar el reflejo especular de la película brillante (`paint/shaders/acabado_pieza.gdshader`).

## Cambiar la cabina (volver a generar con Blender)

Todo sale de `data/cabina/por_defecto.tres` (medidas, puertas, foso, luminarias, brillo,
presupuesto) y de `tools/blender/crear_cabina.py` (cómo se construye cada parte y sus colores).

1. Cambiar la ficha (o el script).
2. En el Mac, desde la carpeta del proyecto (tarda unos 4 minutos con la GPU):

   ```
   /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender/crear_cabina.py
   ```

   Opciones (después de `--`): `--solo pico|pc`, `--sin-panoramica`, `--muestras N` y
   `--vista-previa` (atlas a 1/4 y pocas muestras, para mirar la geometría en un minuto).
   Genera `assets/cabina/cabina_pc.glb`, `cabina_pico.glb`, `panoramica_pieza.exr` y las capturas
   `docs/capturas/cabina-*.png`. Si cambian el número o el sitio de las luminarias, mover también
   los focos de `cabina_modelada.tscn` (el test lo comprueba).
3. Abrir el proyecto en Godot (importa los `.glb`) y pasar `tools/check.sh`.

Si se ejecuta desde la consola de Blender o por MCP, antes de `exec(...)` del script poner las
variables globales `RAIZ_CABINA` (carpeta del proyecto), `OPCIONES_CABINA` (lista de opciones) y
`EJECUTAR_CABINA = True`. Vacía la escena abierta.

## Ver la cabina sin gafas

Abrir `booth/vista_previa.tscn` y pulsar **Ejecutar escena actual** (⌘ + R). Muestra la
cabina con un panel rojo brillante y una esfera cromada en el sitio de la pieza (la esfera
refleja la panorámica).
Botón derecho del ratón + mover = mirar; W A S D = andar; Q / E = bajar / subir;
F3 = monitor de rendimiento.

## Tests

`tests/test_cabina.gd`: medidas, los dos `.glb` (cargan, triángulos, materiales, lado del atlas),
puntos de pieza y alumno dentro del modelo, cabina sin sombreado ni sombras, focos delante de las
luminarias, panorámica HDR como cielo de reflejos y respuesta a los presets.
`tests/rendimiento/test_coste_escena_pico.gd`: presupuesto del menú en las Pico.
