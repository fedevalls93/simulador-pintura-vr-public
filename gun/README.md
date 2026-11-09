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
| `ajustes_pistola.gd` | `AjustesPistola`: carrera de solo aire del gatillo, rangos de los reguladores, vibración, alcance del rayo. Valores en `data/ajustes_pistola/por_defecto.tres` (marcados `PENDIENTE VALIDAR (Fede)`). |
| `calculos_pistola.gd` | `CalculosPistola`: cálculos puros (caudal, abanico, ángulo, vibración, reguladores). |
| `calculador_velocidad.gd` | `CalculadorVelocidad`: velocidad de la boquilla suavizada en una ventana de tiempo. |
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
  `visualizacion_cono_alternada()` (el rig de xr/ ya no la emite: las ayudas las decide
  core/principal con `establecer_cono_visible`). Es el rig de xr/.
- `ajustar(parametro: StringName, pasos: int)` — `Pistola.AJUSTE_CAUDAL`, `AJUSTE_ABANICO` o
  `AJUSTE_PRESION` (de `paso_presion_bar` en `paso_presion_bar`).
- `obtener_regulacion_caudal()` / `obtener_regulacion_abanico()` — 0–1.
- `establecer_presion(bar)` / `obtener_presion_bar()` / `rango_presion_bar()` /
  `presion_recomendada_bar()` — presión de aire. El rango, la inicial y la recomendada son las
  de `data/ajustes_pintura/` (paint/ es quien la aplica).
- `boquillas_disponibles()` / `obtener_boquilla_mm()` / `establecer_boquilla(mm)` — boquilla
  montada (las de `data/pistolas/`, `boquillas_disponibles_mm`; también `ajustar(AJUSTE_BOQUILLA,
  pasos)`). El caudal de la telemetría crece con su sección (`exponente_caudal_boquilla`). Se
  elige en la preparación del equipo (ui/).
- `reiniciar_reguladores()` — pomos, presión y boquilla (la de serie) como al empezar. Los pomos **se conservan** de un
  intento al siguiente (el alumno los ajusta en el menú de mano antes de pintar); core/principal
  los reinicia con cada alumno nuevo.
- `establecer_bloqueada(si)` — pausa: no sale pintura, el reloj no corre y no se publica ni
  graba telemetría (el tiempo en pausa no cuenta, tampoco en examen). Al quitarla, no pinta
  hasta que se suelte el gatillo.
- `establecer_cono_visible(visible)` / `alternar_cono()` / propiedad `mostrar_cono`.
- `reiniciar_seguimiento()` — tras un salto de posición (lo llama el rig).
- `posicion_boquilla_local() -> Vector3` — dónde está la punta de la boquilla respecto al
  punto por donde se sujeta (la usa core/principal para colocar la pistola sin gafas).
- `obtener_grabacion() -> GrabacionTelemetria` — la de la sesión actual o la última.
- `esta_grabando() -> bool`, `obtener_ultima_telemetria()`.
- `procesar_muestra(delta)` — lo que se hace en cada frame de física (público para los tests).
- Señales locales: `reguladores_cambiados(regulacion_caudal, regulacion_abanico)`,
  `presion_cambiada(presion_bar)`, `visualizacion_cono_cambiada(visible)`.

Emite en `EventBus`:

- `telemetria_pistola_actualizada(telemetria)` — cada frame de física. Una
  `TelemetriaPistola` (core/) con el eje y las medidas del abanico y los reguladores.
- `gatillo_cambiado(pulsado, telemetria)` — al empezar y al dejar de salir pintura (no al
  rozar el gatillo: la primera parte del recorrido es solo aire).
- `presion_aire_cambiada(presion_bar)` — al mover la presión y al empezar cada práctica.
- `reguladores_cambiados(regulacion_caudal, regulacion_abanico)` — al mover un pomo y al empezar
  cada práctica. Con la boquilla (`boquilla_cambiada`) y la presión, core/ recalcula la velocidad
  de pasada correcta (`GestorSesion.velocidad_correcta_m_s()`).
- `boquilla_cambiada(diametro_mm)` — al montar otra boquilla y al empezar cada práctica.

La telemetría se emite con `Rendimiento.emitir_midiendo()`: cada receptor se mide por
separado y, si uno se pasa de tiempo, la línea del tirón dice cuál. Cada muestra es un objeto
nuevo que gun/ no vuelve a tocar: los receptores pueden guardarla sin copiarla. La grabación
(`GrabacionTelemetria`) va por bloques: añadir una muestra no copia lo ya grabado.

Escucha:

- `sesion_iniciada` — toma la ficha de pistola, pone el tiempo a 0, recuerda su presión a paint/
  y empieza una grabación nueva (los pomos no se tocan).
- `sesion_terminada` — deja de grabar (la grabación se conserva).

## Modelo

- **Caudal** (ml/min) = caudal máximo de la ficha × regulador de caudal × f(gatillo), con
  f = 0 por debajo de `umbral_apertura_pintura` (ahora el 35 % del recorrido: tramo de solo
  aire, que antes era del 10 % y no se notaba) y de 0 a 1 en el resto del recorrido (curva
  con `exponente_curva_caudal`).
- **Abanico:** anchura = anchura de la ficha × regulador de abanico; alto = anchura de la ficha ×
  relación de aspecto, sin superar la anchura (al cerrar el abanico se vuelve redondo).
- **Velocidad:** desplazamiento de la boquilla en una ventana de 0,05 s (quita el temblor del
  seguimiento). Un hueco de más de 0,25 s entre muestras reinicia el cálculo.
- **Distancia y ángulo:** un rayo por el eje contra la **capa de física 2 ("piezas")**.

## Integración con el resto (antes, propuestas para core/; ya aplicadas)

1. **`TelemetriaPistola`** (core/) lleva `eje_abanico`, `anchura_abanico_m`, `alto_abanico_m`,
   `regulacion_caudal` y `regulacion_abanico`. Ya no existe `TelemetriaPistolaAmpliada`:
   paint/ y evaluation/ leen el abanico real directamente.
2. **Ajustes de la pistola** en `data/ajustes_pistola/por_defecto.tres` (con sus marcas
   `PENDIENTE VALIDAR (Fede)`). Siguen siendo `AjustesPistola` y no campos de `FichaPistola`:
   son el reglaje del gatillo y los reguladores, comunes a todas las pistolas.
3. **`core/principal.tscn`** instancia `xr/rig.tscn` y `gun/pistola.tscn`, llama a
   `rig.sujetar_herramienta(pistola)` y `pistola.establecer_fuente_entrada(rig)`.
4. **Capa de física 2 = "piezas"** nombrada en `project.godot`; pieces/ pone ahí la colisión
   de cada pieza (`PiezaMontada.CAPA_FISICA_PIEZAS`).
5. **Grabación para la evaluación:** evaluation/ graba por su cuenta desde `EventBus`
   (`RegistroSesion`). `obtener_grabacion()` sigue sirviendo para el CSV del banco de prueba.
