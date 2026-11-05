# booth/ — cabina de pintura

**Responsabilidad:** escena estática de la cabina (paredes, filtros, suelo de rejilla,
techo con luces, puertas), preparada para **iluminación horneada** (LightmapGI) y con una
sonda de reflejos para la pieza. El presupuesto gráfico es para la pieza, la pintura y
la pistola: la cabina no debería iluminarse en tiempo real.

## Contenido

| Fichero | Qué es |
|---|---|
| `cabina.tscn` / `cabina.gd` | Escena de la cabina (clase `Cabina`). Es la que se instancia. |
| `entorno_cabina.tres` | Entorno: interior sin cielo, luz ambiente suave, tonemap AgX neutro. |
| `provisional/cabina_provisional.tscn` / `.gd` | Geometría y luces **provisionales**, generadas por código. |
| `provisional/rejilla.gdshader` | Dibujo del suelo de rejilla (sin texturas, sin moiré a distancia). |
| `vista_previa.tscn` / `.gd` | Herramienta para ver la cabina sin gafas (no forma parte del simulador). |

Cabina provisional: **7 × 4 × 2,8 m** (largo × ancho × alto), de tiro cruzado: puerta
doble con filtros de admisión en la pared delantera (x negativa), banco de 4 × 2 filtros
de extracción en la trasera (x positiva), puerta de personal en un lateral, filtro plenum
y 2 filas de 3 paneles de luz en el techo, cada uno con su foco.

## Interfaz pública

Escena `booth/cabina.tscn` (script `Cabina`):

- `obtener_punto_pieza() -> Transform3D` — centro de la pieza; su eje −Z mira al alumno.
- `obtener_punto_alumno() -> Transform3D` — en el suelo; su eje −Z mira a la pieza.
- `obtener_aabb_interior() -> AABB` — caja interior (suelo a techo).
- `luces() -> Array[Light3D]` — luces de la cabina.
- `aplicar_calidad(preset: PresetCalidad)` — la llama sola al recibir `Calidad.preset_aplicado`:
  sombras de las luces y *glow* del entorno.

No usa `EventBus`. El soporte de la pieza lo pone `pieces/` (depende del tamaño de cada pieza).

## Iluminación

- **Luces fijas del techo:** `SpotLight3D` en modo de horneado **estático**. Una vez
  horneada la cabina, esas luces ya no la iluminan en tiempo real (Godot se lo salta en
  lo horneado) y solo iluminan en tiempo real lo que se mueve: pieza y pistola.
  Sin hornear, todo se ilumina en tiempo real: funciona, pero gasta más.
- **LightmapGI** (`IluminacionHorneada`): modo interior, 3 rebotes, sondas de luz para
  los objetos móviles.
- **ReflectionProbe** (`SondaReflejos`): cubre justo el interior, con proyección de caja,
  se captura una vez al arrancar. Da los reflejos de paneles y paredes en la pieza.
- Las mallas generadas llevan UV2 (`add_uv2`) y su "dueño" (owner): sin dueño, LightmapGI
  no las hornea. La resolución del horneado está en `project.godot`
  (`rendering/lightmapping/primitive_meshes/texel_size`).

### Cómo hornear la luz (en el editor, con la cabina terminada)

1. Abrir `booth/cabina.tscn` en Godot.
2. Seleccionar el nodo **IluminacionHorneada**.
3. Pulsar **Bake Lightmaps** (*Hornear lightmaps*) en la barra de arriba de la vista 3D.
4. Guardar el fichero que pide como `booth/cabina.lmbake` y guardar la escena (⌘ + S).
5. Subir al repositorio el `.lmbake` y las texturas `.exr` que crea al lado.

No se ha horneado todavía: la cabina provisional se sustituirá por la de Blender y habrá
que hornear esa. Hay que repetirlo cada vez que cambie la geometría o las luces.

## Cómo sustituir la cabina provisional por la de Blender

1. Importar el `.glb` en `assets/cabina/` (con *Light Baking: Static Lightmaps* en la
   importación, para que Godot genere las UV2).
2. En `booth/cabina.tscn`, cambiar el nodo **Geometria** por la escena nueva (con sus luces
   dentro, en modo de horneado estático).
3. Ajustar el tamaño de **SondaReflejos** al interior nuevo y colocar **PuntoPieza** y
   **PuntoAlumno**.
4. Si la escena nueva no tiene el método `aabb_interior()`, añadírselo en un script.
5. Hornear (apartado anterior) y pasar `tools/check.sh`: `tests/test_cabina.gd` comprueba
   medidas, horneado, reflejos y puntos. Después se puede borrar `booth/provisional/`.

## Ver la cabina sin gafas

Abrir `booth/vista_previa.tscn` y pulsar **Ejecutar escena actual** (⌘ + R). Muestra la
cabina con un panel rojo brillante y una esfera cromada en el sitio de la pieza.
Botón derecho del ratón + mover = mirar; W A S D = andar; Q / E = bajar / subir;
F3 = monitor de rendimiento.
