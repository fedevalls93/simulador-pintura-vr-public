# gun/ — pistola aerográfica

**Responsabilidad:** modelo y comportamiento de la pistola: lee el gatillo (vía xr/),
calcula el caudal según la ficha (`FichaPistola`), sus reguladores y la apertura del
gatillo, lanza **un único rayo por el eje** para saber distancia y ángulo respecto a la
pieza, y publica la telemetría en cada frame de física. Graba toda la telemetría de la
sesión para la evaluación. Dibuja (opcionalmente) el cono de pulverización.

No calcula la pintura depositada (eso es paint/) ni usa partículas físicas.

## Ficheros

| Fichero | Qué es |
|---|---|
| `pistola.tscn` / `pistola.gd` | `Pistola`: la lógica. Contiene `Modelo` (geometría) y el marcador `PuntaBoquilla`. |
| `modelo_provisional.tscn` | Geometría provisional (cuerpo, empuñadura, gatillo, boquilla, depósito de gravedad). Solo mallas. |
| `cono_pulverizacion.gd` | `ConoPulverizacion`: cono elíptico semitransparente (modo de aprendizaje). |
| `ajustes_pistola.gd` / `ajustes_pistola_por_defecto.tres` | `AjustesPistola`: carrera de solo aire del gatillo, rangos de los reguladores, vibración, alcance del rayo. Valores marcados `PENDIENTE VALIDAR (Fede)`. |
| `calculos_pistola.gd` | `CalculosPistola`: cálculos puros (caudal, abanico, ángulo, vibración, reguladores). |
| `calculador_velocidad.gd` | `CalculadorVelocidad`: velocidad de la boquilla suavizada en una ventana de tiempo. |
| `telemetria_pistola_ampliada.gd` | `TelemetriaPistolaAmpliada`: `TelemetriaPistola` + eje y medidas del abanico y reguladores. |
| `grabacion_telemetria.gd` | `GrabacionTelemetria`: toda la telemetría de una sesión, por columnas; exporta CSV. |

## Cambiar el modelo de la pistola

1. Sustituir el nodo `Modelo` de `pistola.tscn` por el `.glb` definitivo (origen = donde agarra la mano,
   −Z hacia delante, +Y hacia arriba).
2. Mover el marcador `PuntaBoquilla` a la punta de la boquilla. Convención: **−Z = eje de
   pulverización, +X = eje mayor del abanico**. El marcador está girado 90° sobre su eje
   (como el casquillo de aire de una pistola real) para que, con la pistola derecha, el
   abanico salga **vertical**: lo normal para pasadas horizontales. Girando la pistola
   (o con la tecla R en escritorio) el abanico gira con ella; paint/ y evaluation/ usan
   siempre el eje real que va en la telemetría.

La lógica no depende de nada más del modelo.

## Interfaz pública (`Pistola`)

- `configurar(ficha_pistola: FichaPistola)`
- `establecer_fuente_entrada(fuente: Object)` — objeto con `obtener_apertura_gatillo() -> float`;
  opcionalmente `vibrar(amplitud)`, señal `ajuste_pedido(parametro, pasos)` y señal
  `visualizacion_cono_alternada()`. Es el rig de xr/.
- `ajustar(parametro: StringName, pasos: int)` — `Pistola.AJUSTE_CAUDAL` o `Pistola.AJUSTE_ABANICO`.
- `obtener_regulacion_caudal()` / `obtener_regulacion_abanico()` — 0–1.
- `establecer_cono_visible(visible)` / `alternar_cono()` / propiedad `mostrar_cono`.
- `reiniciar_seguimiento()` — tras un salto de posición (lo llama el rig).
- `obtener_grabacion() -> GrabacionTelemetria` — la de la sesión actual o la última.
- `esta_grabando() -> bool`, `obtener_ultima_telemetria()`.
- `procesar_muestra(delta)` — lo que se hace en cada frame de física (público para los tests).
- Señales locales: `reguladores_cambiados(regulacion_caudal, regulacion_abanico)`,
  `visualizacion_cono_cambiada(visible)`.

Emite en `EventBus`:

- `telemetria_pistola_actualizada(telemetria)` — cada frame de física. Es una
  `TelemetriaPistolaAmpliada` (hereda de `TelemetriaPistola`).
- `gatillo_cambiado(pulsado, telemetria)` — al empezar y al dejar de salir pintura (no al
  rozar el gatillo: la primera parte del recorrido es solo aire).

Escucha:

- `sesion_iniciada` — toma la ficha de pistola, pone el tiempo a 0, reinicia los reguladores
  y empieza una grabación nueva.
- `sesion_terminada` — deja de grabar (la grabación se conserva).

## Modelo

- **Caudal** (ml/min) = caudal máximo de la ficha × regulador de caudal × f(gatillo), con
  f = 0 por debajo de `umbral_apertura_pintura` y de 0 a 1 en el resto del recorrido
  (curva con `exponente_curva_caudal`).
- **Abanico:** anchura = anchura de la ficha × regulador de abanico; alto = anchura de la ficha ×
  relación de aspecto, sin superar la anchura (al cerrar el abanico se vuelve redondo).
- **Velocidad:** desplazamiento de la boquilla en una ventana de 0,05 s (quita el temblor del
  seguimiento). Un hueco de más de 0,25 s entre muestras reinicia el cálculo.
- **Distancia y ángulo:** un rayo por el eje contra la **capa de física 2 ("piezas")**.

## Propuestas para core/ (no aplicadas: core/ no es de esta tarea)

1. **`TelemetriaPistola`**: añadir `eje_abanico`, `anchura_abanico_m`, `alto_abanico_m`,
   `regulacion_caudal` y `regulacion_abanico`. paint/ necesita al menos el eje y la anchura del
   abanico (sin el eje no sabe si el abanico está en horizontal o vertical). Mientras tanto
   viajan en `TelemetriaPistolaAmpliada`; se leen con `telemetria.get(&"eje_abanico")`.
   Cuando se añadan a core/, `TelemetriaPistolaAmpliada` desaparece.
2. **`FichaPistola`**: pasar a la ficha (data/pistolas/) los valores técnicos de
   `AjustesPistola`: carrera de solo aire, curva de caudal y rangos/pasos de los reguladores.
3. **`principal.tscn`**: instanciar `xr/rig.tscn` y `gun/pistola.tscn`, llamar a
   `rig.sujetar_herramienta(pistola)` y `pistola.establecer_fuente_entrada(rig)`, y quitar
   `CamaraEscritorio` (el rig trae sus cámaras). Ver `xr/demo/demo_rig_pistola.gd`.
4. **Capa de física 2 = "piezas"**: nombrarla en `project.godot`
   (`[layer_names] 3d_physics/layer_2="piezas"`) y que pieces/ ponga ahí las colisiones.
5. **Grabación para la evaluación**: al terminar la sesión, `GestorSesion` puede pasar
   `pistola.obtener_grabacion()` a evaluation/ (o evaluation/ grabar por su cuenta desde
   `EventBus` con `GrabacionTelemetria`).
