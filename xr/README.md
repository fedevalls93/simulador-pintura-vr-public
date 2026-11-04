# xr/ — rig de realidad virtual y modo escritorio

**Responsabilidad:** el "cuerpo" del alumno: cabeza y mandos en VR (OpenXR) o, sin
gafas, una cámara y una pistola controladas con ratón y teclado (modo escritorio,
obligatorio para desarrollar en el Mac). Traduce la entrada de cada plataforma a lo
mismo: un anclaje para la herramienta, una apertura de gatillo 0–1, peticiones de
ajuste y vibración.

No emite nada en `EventBus`: la pistola (gun/) es quien publica gatillo y telemetría.

## Ficheros

| Fichero | Qué es |
|---|---|
| `rig.tscn` / `rig_alumno.gd` | `RigAlumno`: `XROrigin3D` con cámara y dos mandos + el control de escritorio. Decide el modo al arrancar. |
| `control_escritorio.gd` | `ControlEscritorio`: cámara, pistola que sigue al ratón y texto de ayuda en pantalla. |
| `rampa_gatillo.gd` | `RampaGatillo`: convierte el clic (todo o nada) en un gatillo analógico que sube y baja con rampa. |
| `demo/demo_rig_pistola.tscn` | Escena de prueba: rig + pistola + un panel. Hace de gestor de sesión provisional (tecla G guarda la telemetría en CSV). |

## Interfaz pública (`RigAlumno`)

Métodos:

- `es_vr() -> bool` — si se está usando con gafas.
- `obtener_anclaje_herramienta() -> Node3D` — mano elegida (VR) o punto que sigue al ratón (escritorio).
- `sujetar_herramienta(herramienta: Node3D)` — cuelga la pistola del anclaje activo; el rig la
  cambia de sitio solo al cambiar de mano o de modo (y llama a su `reiniciar_seguimiento()` si lo tiene).
- `obtener_apertura_gatillo() -> float` — 0 = suelto, 1 = a fondo.
- `vibrar(amplitud: float)` — vibración del mando de la pistola (0–1); se llama en cada frame
  mientras deba vibrar. Sin gafas no hace nada.
- `establecer_mano_pistola(mano)` / `obtener_mano_pistola()` — `"derecha"` (por defecto) o
  `"izquierda"`. También es la propiedad exportada `mano_pistola`.
- `RigAlumno.remapear_gatillo(valor, zona_muerta, a_fondo)` — conversión del gatillo del mando (estática).

Señales locales:

- `modo_cambiado(es_vr: bool)`
- `ajuste_pedido(parametro: StringName, pasos: int)` — `parametro` es `&"caudal"` o `&"abanico"`;
  `pasos` +1 abre, −1 cierra.
- `visualizacion_cono_alternada()`
- `anclaje_herramienta_cambiado(anclaje: Node3D)`

El rig cumple el contrato de "fuente de entrada" que espera `Pistola.establecer_fuente_entrada()`.

## Controles

Con gafas (perfil de interacción por defecto de OpenXR en Godot, que incluye el de Pico 4):

| Mano | Control | Acción |
|---|---|---|
| Pistola | Gatillo | Gatillo analógico (caudal) |
| Pistola | A / X | Cerrar caudal |
| Pistola | B / Y | Abrir caudal |
| Pistola | Pulsar joystick | Mostrar / ocultar cono |
| Libre | A / X | Cerrar abanico |
| Libre | B / Y | Abrir abanico |

Sin gafas (también aparecen en pantalla; H los oculta):

| Control | Acción |
|---|---|
| Botón derecho + mover ratón | Mirar alrededor |
| W A S D / Q E / Mayús | Moverse / bajar-subir / más rápido |
| Rueda | Alejar / acercar la pistola |
| Clic izquierdo | Gatillo (rampa de 0,25 s) |
| Mayús + clic izquierdo | Medio gatillo |
| 1 / 2 | Cerrar / abrir caudal |
| 3 / 4 | Cerrar / abrir abanico |
| R | Girar el abanico 90° (horizontal / vertical) |
| C | Mostrar / ocultar cono |
| H | Mostrar / ocultar ayuda |

## Notas

- El modo se decide al arrancar: si OpenXR se inicializó (gafas conectadas), modo VR. Si la
  sesión de OpenXR se para (se desconectan las gafas), pasa a escritorio. No se pasa de
  escritorio a VR sin reiniciar.
- Con gafas, el rig iguala los frames de física a la frecuencia de las gafas (72/90 Hz) para que
  haya una muestra de telemetría por imagen (`igualar_fisica_a_gafas`).
- Los mandos usan la pose `aim` (apuntar). Si la pistola no queda bien en la mano, se corrige la
  posición/giro del nodo `AnclajeHerramienta` de cada mano en `rig.tscn`.
- Se usa el mapa de acciones por defecto de Godot (no hay `openxr_action_map.tres` propio).
