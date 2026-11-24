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
| `modelo_pistola.tscn` / `modelo_pistola.gd` | `ModeloPistola`: carga el `.glb` de PC o de Pico según el preset de calidad (`ruta_modelo_pistola`). |
| `ficha_modelo_pistola.gd` | `FichaModeloPistola`: escala, agarre, punta de la boquilla y presupuesto de triángulos. Valores en `data/modelo_pistola/por_defecto.tres`. |
| `cono_pulverizacion.gd` | `ConoPulverizacion`: cono elíptico semitransparente (modo de aprendizaje). |
| `ajustes_pistola.gd` | `AjustesPistola`: carrera de solo aire del gatillo, rangos de los reguladores, vibración, alcance del rayo. Valores en `data/ajustes_pistola/por_defecto.tres` (marcados `PENDIENTE VALIDAR (Fede)`). |
| `calculos_pistola.gd` | `CalculosPistola`: cálculos puros (caudal, abanico, ángulo, vibración, reguladores). |
| `calculador_velocidad.gd` | `CalculadorVelocidad`: velocidad de la boquilla suavizada en una ventana de tiempo. |
| `grabacion_telemetria.gd` | `GrabacionTelemetria`: toda la telemetría de una sesión, por columnas; exporta CSV. |
| `barra_nivel_deposito.gd` | `BarraNivelDeposito`: la barra de nivel del depósito, pegada a la taza (ver abajo). |

## El modelo 3D

Es una pistola de gravedad comprada en Cults3D (licencia de uso personal: **no se redistribuye**,
ver `docs/dependencias.md`). El STL original (`assets/pistola/fuente/pistola_cults3d.stl`, 748.572
triángulos) no se carga en el juego: `tools/blender/convertir_pistola.py` lo convierte, **con Blender**,
en dos `.glb`.

| Fichero | Para qué | Triángulos | Texturas horneadas |
|---|---|---|---|
| `assets/pistola/pistola_pc.glb` | PC (preset `pc_alta`) | ~39.000 (máx. 40.000) | 2048 px |
| `assets/pistola/pistola_pico.glb` | APK de las Pico (preset `pico_standalone`) | ~6.800 (máx. 7.000) | 1024 px |

**Por qué se ve con todo el detalle con tan pocos triángulos:** el relieve fino del STL (estrías del pomo,
roscas, nervios del mango) se **hornea** en un mapa de normales y otro de oclusión ambiental, y el modelo
ligero los lleva como texturas. Así no hay facetas y la versión Pico gasta menos que la anterior (9.600).

**Convención:** metros, **−Z hacia delante** (hacia la boquilla), **+Y arriba**, **origen = donde la mano
agarra el mango**. Dos materiales PBR sin texturas de color ni marcas: `Cuerpo` (grafito metálico) y
`Taza` (aluminio claro), los dos con el mapa de normales y la oclusión. Es una pistola fija: sin gatillo
ni pomos que se muevan.

**Proporciones.** El modelo comprado tiene el cuerpo corto y la taza enorme: con una sola escala, o el
cuerpo queda a la mitad (se veía así en las gafas) o la taza sale gigante. Por eso la herramienta escala
el cuerpo a tamaño real, la taza aparte (alrededor de su unión con el cuello) y acorta el racor de aire y
el mango. Resultado: **~17 cm de largo sin taza, ~37 cm de alto con taza y racor, taza de ~8,5 cm**.

Lo que cuelga de la pistola y no se cambia a mano en la escena está en
`data/modelo_pistola/por_defecto.tres` (todo `PENDIENTE VALIDAR (Fede)`):

| Valor | Qué es |
|---|---|
| `factor_escala_m_por_unidad` | Metros por unidad del STL para el cuerpo (0,03 → 17 cm de largo sin taza). |
| `taza_escala_relativa` | Escala de la taza respecto al cuerpo (0,72). |
| `racor_hasta_z_stl` / `compresion_racor` | Por debajo de esa Z del STL (racor de aire) se acorta en vertical (×0,55). |
| `mango_hasta_z_stl` / `compresion_mango` | Entre el racor y esa Z (el mango) se acorta en vertical (×0,9). |
| `agarre_stl` | Punto del STL donde se agarra el mango (pasa a ser el origen del `.glb`). |
| `punta_boquilla_m` | Punta de la boquilla respecto al agarre. La calcula la herramienta (ver `punta_manual`). |
| `triangulos_max_pc` / `triangulos_max_pico` | Presupuesto de triángulos de cada versión. |
| `textura_px_pc` / `textura_px_pico` | Lado de las texturas horneadas. |
| `angulo_suavizado_grados` | Hasta qué ángulo entre caras se suaviza el sombreado (35°). |
| `taza_plano_*` | Plano que separa la taza del cuerpo (material y escala propios). |

## Cambiar el modelo de la pistola

Se hace **en el Mac, con Blender 5.2** (no hace falta abrirlo: se lanza desde el Terminal). Después de
cambiar la ficha, desde la carpeta del proyecto:

```bash
/Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender/convertir_pistola.py
```

Tarda menos de un minuto. Regenera los dos `.glb`, la punta de la boquilla (en la ficha y en
`pistola.tscn`) y la imagen `docs/capturas/pistola-perfil.png` (render de perfil con la boquilla marcada en
rojo). Al final imprime las medidas en cm y los triángulos de cada versión. Los tests
(`tests/test_modelo_pistola.gd`) comprueban que todo cuadra. También se puede lanzar desde una sesión de
Claude enlazada al Mac, con Blender abierto y su complemento MCP conectado.

**Corregir el tamaño** (cuando Fede mida una pistola real): `factor_escala_m_por_unidad` cambia todo el
cuerpo (nuevo factor = factor actual × medida real / medida actual); `taza_escala_relativa`, solo la taza.

**Mover el agarre:** cambiar `agarre_stl` (en unidades del STL: X a un lado, Y hacia atrás, Z arriba) y
ejecutar la herramienta. La punta de la boquilla se recalcula sola.

**Mover la boquilla a mano:** poner `punta_manual = true` y `punta_boquilla_m` (metros, respecto al agarre,
−Z delante, +Y arriba) en la ficha, y ejecutar la herramienta: la copia al marcador `PuntaBoquilla` de
`pistola.tscn`. Convención del marcador: **−Z = eje de pulverización, +X = eje mayor del abanico**. Está
girado 90° sobre su eje (como el casquillo de aire de una pistola real) para que, con la pistola derecha, el
abanico salga **vertical**: lo normal para pasadas horizontales. Girando la pistola (o con la tecla R en
escritorio) el abanico gira con ella; paint/ y evaluation/ usan siempre el eje real que va en la telemetría.
La herramienta solo cambia la posición del marcador, no su giro.

**Cambiar por otro modelo:** cambiar `ruta_stl` en la ficha (o poner `.glb` propios en `ruta_glb_pc` y
`ruta_glb_pico` con la convención de arriba y pasar `punta_manual = true`). Si el STL nuevo tiene otros ejes
(este: Z arriba, boquilla hacia −Y), hay que adaptar `a_blender()` en `tools/blender/convertir_pistola.py`;
y las proporciones (`racor_*`, `mango_*`, `taza_*`) son de este modelo.

**Gatillo animable (más adelante):** si el modelo tiene un nodo llamado `Gatillo`, `Pistola` lo gira
alrededor de su eje X (`giro_gatillo_grados` de `data/ajustes_pistola/` con el gatillo a fondo). El modelo
actual no lo tiene: la lógica del gatillo (caudal, vibración, telemetría) no depende de ello.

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

## Depósito y gancho (rutina de preparación, fase 3d)

- `establecer_deposito_ml(ml)` / `deposito_ml()` / `rellenar_deposito(ml)` / `deposito_vacio()`: con un número negativo, el depósito **no
  tiene límite** (el modo feria y el tutorial). Rellenar no pasa de lo que cabe (`EstadoRutina.capacidad_deposito_ml`). Con la rutina pedida, `GestorSesion` manda lo que el alumno ha mezclado
  (`EventBus.rutina_aplicada`): con el gatillo apretado se gasta lo que sale y, al acabarse, **sale solo aire**
  (`TelemetriaPistola.sin_pintura = true`, caudal 0, señal `deposito_vaciado`). `EventBus.deposito_rellenado` lo rellena pintando.
- `establecer_colgada(bool)`: colgada del gancho de la mesa no sale pintura aunque se apriete el gatillo (la mesa la cuelga y la descuelga
  `core/principal.gd`).
- **Barra de nivel** (`BarraNivelDeposito`, 25 nov 2026; sustituye al anillo que la mesa dibujaba en la boca de la taza): cuelga de
  `PuntaBoquilla`, **pegada a la taza y paralela a su eje** (en ese sistema, y = eje de la taza), y se vacía según se gasta la pintura:
  **verde** por encima de `barra_nivel_umbral_amarillo`, **amarilla** hasta `barra_nivel_umbral_rojo`, **roja** por debajo (sitio, medidas,
  umbrales y colores en `data/ajustes_pistola/`, `PENDIENTE VALIDAR (Fede)`). Solo se ve con el depósito limitado. Con la mesa abierta enseña lo
  que se lleva vertido (`mostrar_nivel_mesa(ml, capacidad)`, que conecta `core/principal.gd` a `ControladorRutina.deposito_cambiado`; con ml
  negativo vuelve a lo de la pistola). Coste: **una malla** (dos cajas con color por vértice, de `MallasSimples`) y **un material** sin
  sombreado; la malla solo se rehace al cambiar de escalón (100) o de color.
