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
- `luces() -> Array[Light3D]` — luces del techo de la cabina (las que se hornean).
- `luz_simple() -> DirectionalLight3D` — luz única de las Pico (ver *Iluminación*).
- `aplicar_calidad(preset: PresetCalidad)` — la llama sola al recibir `Calidad.preset_aplicado`:
  focos del techo o luz simple (`iluminacion_simple`), sombras, sonda de reflejos
  (`sonda_reflejos_activada`), materiales simples (`materiales_cabina_simples`) y *glow*.

No usa `EventBus`. El soporte de la pieza lo pone `pieces/` (depende del tamaño de cada pieza).

## Iluminación

- **Luces fijas del techo:** `SpotLight3D` en modo de horneado **estático**. Una vez
  horneada la cabina, esas luces ya no la iluminan en tiempo real (Godot se lo salta en
  lo horneado) y solo iluminan en tiempo real lo que se mueve: pieza y pistola.
  Sin hornear, todo se ilumina en tiempo real: funciona, pero gasta más.
- **Luz simple (solo Pico)** (`LuzSimple`, en `cabina.tscn`, fuera de `Geometria` para que
  siga al cambiar la cabina por la de Blender): una `DirectionalLight3D` sin sombras, que
  viene de detrás del alumno y desde arriba. Con el preset de las Pico sustituye a los focos
  del techo (6 focos en tiempo real costaban demasiado en cada píxel: `docs/rendimiento.md`),
  se apaga la sonda de reflejos y los materiales de la cabina pasan a iluminarse por vértice
  y sin brillo. No entra en el horneado. Energía **PENDIENTE VALIDAR (gafas)**: ahora 1.
- **LightmapGI** (`IluminacionHorneada`): modo interior, 3 rebotes, sondas de luz para
  los objetos móviles.
- **ReflectionProbe** (`SondaReflejos`): cubre justo el interior, con proyección de caja,
  se captura una vez al arrancar (no cuesta nada por frame). Da los reflejos de paneles y
  paredes en la pieza. Su luz ambiente es un **color fijo** (`ambient_mode = Color`, el de las
  paredes): si la tomara de lo que captura, las luminarias, muy brillantes, iluminarían toda
  la pieza. Resolución en `project.godot` (`rendering/reflections/reflection_atlas/`): 512 en
  el PC, 256 en las Pico, y solo 4 huecos en el atlas (hay una sonda) para ahorrar memoria.
- **Luminarias verticales** (`Geometria/Luminarias`): dos a los lados de la puerta doble y
  tres en cada lateral. Solo son superficies que emiten luz (no luces en tiempo real). Están
  para que el barniz las refleje: en una chapa vertical, el alumno ve reflejado lo que tiene
  **detrás y por debajo de los ojos** (la pared de la puerta), nunca el techo; de lado, ve las
  de los laterales. Su brillo (`energia_emision_paneles` de `cabina_provisional.gd`, también
  el de los paneles del techo) es muy alto a propósito: un barniz refleja ~4 % de lo que
  tiene delante, y sobre pintura blanca solo se ve el reflejo de algo muy brillante, como un
  fluorescente. **PENDIENTE VALIDAR (gafas):** si deslumbran o si al hornear la luz la cabina
  queda demasiado clara, bajarlo (y volver a hornear).
- En las Pico (renderizador Mobile) no hay *clearcoat*: el material de acabado de paint/
  sube en su lugar el reflejo especular de la película brillante (ver
  `paint/shaders/acabado_pieza.gdshader`). Capturas de cómo queda:
  `docs/capturas/reflejos-barniz-pc.png` y `reflejos-barniz-pico.png` (esta es de antes de
  apagar la sonda de reflejos en las Pico: ahora allí el barniz solo refleja la luz simple).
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
