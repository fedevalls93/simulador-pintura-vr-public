# paint/ — sistema de pintura en espacio UV

**Responsabilidad:** mantener el **mapa de espesor** de la pieza (textura en espacio UV,
en GPU), depositar pintura cada frame según el modelo de pulverización y generar el
material de acabado (cobertura, brillo, piel de naranja, húmedo/seco, descuelgues)
**a partir de ese mapa**, que es la única fuente de verdad.

## En pocas palabras (para Fede)

- La pieza tiene una "piel" invisible dividida en cuadraditos (texels). Cada uno guarda
  **cuántas micras de pintura húmeda** tiene encima.
- En cada frame, la tarjeta gráfica calcula cuánta pintura le llega a cada cuadradito
  según dónde está la pistola, a qué distancia, con qué ángulo y si el gatillo está
  apretado. Se suma a lo que ya había.
- Lo que se ve (metal desnudo, mate, brillante, húmedo, descuelgue) se calcula
  **solo** a partir de esas micras. La nota también saldrá de ahí (evaluation/).
- Se cuenta la pintura que sale de la pistola, la que llega a la pieza y la que se
  pierde (overspray).

Con los valores provisionales de `data/`: parado 1 s a 15 cm, el centro recibe unas
**800 µm húmedas** (un descuelgue seguro). Una pasada a 0,45 m/s deja unas **47 µm
húmedas ≈ 16 µm secas** de imprimación en su línea central; con solape del 50 % el
espesor medio es parecido. Sirve para que Fede compare con la realidad.

## 1. Evaluación del addon *GPU Texture Painter*

Revisado el código de github.com/maantho/gpu-texture-painter (MIT, versión de
septiembre de 2026, Godot 4.4+).

**Cómo funciona:** una cámara "pincel" renderiza la escena; el shader de la pieza
escribe en cada píxel su coordenada UV y la distancia codificadas en el color; después
un compute shader recorre los píxeles de esa cámara y **mezcla un color** (mezcla alfa,
"pintar encima") en un atlas RGBA16F.

**¿Sirve para acumular espesor real y leerlo?** **No como base.** Motivos:

1. **Guarda color, no cantidad.** La mezcla alfa satura en 1: no se puede acumular
   micras. Habría que reescribir el compute shader entero.
2. **La cantidad depende de la cámara, no de la física.** Cada píxel de la cámara pincel
   "dispara" sobre un texel: cuántos píxeles caen en un texel depende de la resolución
   de la cámara, la distancia y el ángulo. Hay huecos (lo tapan con *bleed*) y texels
   que reciben varias veces. Imposible conservar la masa de pintura.
3. **Escrituras en conflicto.** Varios píxeles escriben el mismo texel a la vez sin
   operaciones atómicas: el resultado no es repetible.
4. **Precisión:** RGBA16F (11 bits de mantisa). Con 100 µm acumuladas, los incrementos
   de menos de 0,06 µm por frame se perderían.
5. **Truco de codificación en el color de la cámara:** depende de que el framebuffer
   sea de 16 bits en coma flotante; en el renderer Mobile (Pico standalone) no lo es.
6. No se puede probar en headless.

**Lo que sí se aprovecha como referencia:** pintar en espacio UV con compute shaders
sobre el `RenderingDevice` principal, compartir la textura con el material mediante
`Texture2DRD`, y leer la textura con `texture_get_data`.

**Conclusión: sistema propio** (este módulo). No se añade el addon como dependencia.

## 2. Cómo funciona

```
 sesión iniciada ──► MapaGeometria.hornear()  (CPU, una vez)
                      malla en espacio UV → por texel: punto (m), normal, área (m²)
                                │
 telemetría (cada frame) ──► ModeloPulverizacion.subpasos()
                      intervalo entre dos muestras → subpasos (pose + caudal + dt)
                                │
                      MotorPinturaGPU.depositar()   shaders/deposito.glsl
                      por texel: Σ tasa(subpaso) · dt  → espesor (R32F, µm)
                      + volumen depositado (ml) sumado en GPU → contabilidad
                                │
 a 30 Hz ───────────► shaders/descuelgue.glsl → espesor visual (con descuelgues)
                      shaders/acabado.glsl    → textura RGBA16F para el material
                                │
                      shaders/acabado_pieza.gdshader (material de la malla)
```

**Por qué "hornear" la geometría:** el enunciado pedía un shader que renderice la pieza
en espacio UV. En lugar de rasterizar la malla cada frame, se rasteriza **una vez** (en
CPU, al empezar) y se guarda el punto, la normal y el área de cada texel. Después el
depósito es un compute shader con un hilo por texel que no necesita la malla. Ventajas:
cada texel se escribe una sola vez por frame (sin conflictos, resultado repetible), la
masa se conserva exactamente (área real de cada texel) y el horneado se prueba en
headless. Coste: ~0,9 s para 1024², ~3,5 s para 2048² al empezar la sesión.

Los texels de **relleno** (margen de 2 texels alrededor de cada isla UV) reciben pintura
para que no se vean costuras, pero tienen área 0: no cuentan en volumen ni evaluación.

### Modelo de depósito (`modelo_pulverizacion.gd`, idéntico en `shaders/deposito.glsl`)

A una distancia `z` (m) a lo largo del eje de la pistola:

- Semieje mayor del abanico: `a(z) = √((anchura_abanico/2 · z/z_ref)² + r_boquilla²)`
  (cono de lados rectos; nunca más estrecho que la boquilla). Semieje menor
  `b = relación_aspecto · a`.
- Reparto: **gaussiana elíptica** (Kwok 1991) con `σ = sigma_relativa · semieje`. Se anula
  en el borde del abanico con una caída suave (`suavizado_borde_abanico`) y se
  renormaliza para que su integral valga 1: toda la pintura que llega cae dentro del abanico.
- **Ley inversa al cuadrado atenuada:** como el área del abanico crece con z², el
  espesor cae con 1/z²; cerca de la boquilla se atenúa porque el abanico no baja del
  diámetro de la boquilla.
- **Eficiencia de transferencia:** `eficiencia_base · exp(-pérdida · (z - z_ref))`,
  limitada a [0, 1]. Lo que no llega es overspray.
- **Ángulo:** se multiplica por `cos θ` entre el eje y la normal de cada texel (0 por detrás).

Tasa de espesor húmedo (µm/s) = `caudal_ml_min / 60 · eficiencia(z) · G(x, y) · cos θ`
(1 ml/s sobre 1 m² son 1 µm/s). Los **sólidos en volumen** no intervienen en el
depósito: el mapa guarda espesor **húmedo**; seco = húmedo × sólidos / 100 (material y evaluación).

**Subpasos:** entre dos muestras de telemetría la pose se interpola en pasos de como
mucho media sigma del eje menor, para que una pasada rápida deje una banda continua.

**Orientación del abanico:** la telemetría no trae el giro de la pistola sobre su eje.
Se supone la pistola "derecha" (abanico vertical; configurable). Ver *Limitaciones*.

### Contabilidad

- **Emitida:** `caudal × dt` de cada subpaso con el gatillo pulsado.
- **Depositada:** `Σ incremento de espesor × área` de los texels (µm × m² = ml),
  sumada en la GPU por grupos de trabajo en un contador de 64 bits (enteros de 1e-10 ml)
  y leída **de forma asíncrona** para no frenar el render: llega 2–3 frames después.
- **Overspray** = emitida − depositada. **Eficiencia** = depositada / emitida.
- Al final de la práctica, el volumen exacto está siempre en el mapa:
  `obtener_datos_espesor().volumen_humedo_ml()`.

### Material de acabado (`shaders/acabado_pieza.gdshader`)

- **Cobertura:** `1 − exp(−espesor_seco / espesor_cubrición)`; deja ver el aluminio.
- **Brillo según espesor:** con poco espesor seco (respecto al objetivo de la pieza) la
  película es mate y **porosa** (se ve el metal en puntos); a partir de `ratio_brillo`
  tiene el brillo pleno del producto.
- **Relieve:** la normal se perturba con el **gradiente del espesor** (pasadas, solapes,
  descuelgues) y con **piel de naranja** (ruido fino que crece con ese gradiente; la
  pintura húmeda nivela y tiene menos). Exagerado `exageracion_relieve` veces: un relieve
  real de micras sería invisible. Usa derivadas de pantalla: la malla no necesita tangentes.
- **Húmedo / seco:** cada texel recuerda cuándo recibió pintura; el aspecto húmedo
  (muy brillante y algo más oscuro) se pierde con la constante `tiempo_oreo`.
- **Clearcoat solo en PC** (`#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS`).
- Sin post-procesado: nada extra en Android.

### Descuelgues (solo visual)

Umbral = `factor_descuelgue` (de los criterios de evaluación) × espesor húmedo objetivo.
Donde se supera, la pintura sobrante "cuelga" hacia abajo según la gravedad en
coordenadas globales, proyectada sobre la superficie (en una superficie horizontal no
cuelga). Longitud proporcional al exceso, con un labio inferior más grueso. Es una
aproximación visual: **no cambia el mapa de espesor** (la evaluación ve lo depositado).

### Resolución por plataforma

Lado del mapa = `resolucion_mapa_espesor` de la ficha de la pieza, con topes:
PC ≤ 2048; Android × 0,5 y ≤ 1024; sin GPU ≤ 256 (motor de CPU, lento).

## 3. Interfaz pública

Componente **`SuperficiePintable`** (`superficie_pintable.gd`), hijo de la `MeshInstance3D`
de la pieza (la malla necesita UV sin solapes; `canal_uv` permite usar UV2).

Escucha en `EventBus`: `sesion_iniciada`, `telemetria_pistola_actualizada`, `sesion_terminada`.
Emite en `EventBus`: `pintura_aplicada(telemetria, volumen_emitido_ml, volumen_depositado_ml)`
(en GPU con 2–3 frames de retraso, con la telemetría de su muestra).

| Método | Qué hace |
|---|---|
| `inicializar(ficha_pieza, producto, pistola, malla = null) -> bool` | Prepara la pieza (lo hace solo al recibir `sesion_iniciada`). |
| `depositar(telemetria)` | Suma la pintura de una muestra (lo hace solo con el bus). |
| `reiniciar()` | Deja la pieza sin pintura y la contabilidad a cero. |
| `contabilidad() -> Dictionary` | `pintura_emitida_ml`, `pintura_depositada_ml`, `overspray_ml`, `eficiencia_transferencia`, `depositos_pendientes`. |
| `obtener_datos_espesor(lado_maximo = 128) -> DatosEspesor` | **Para evaluation/**: espesor húmedo medio y área por celda a resolución reducida (conserva el volumen). |
| `obtener_mapa_espesor() -> Image` | Espesor húmedo (µm) a resolución completa, `FORMAT_RF`. |
| `obtener_mapa_area() -> Image` | Área (m²) de cada texel, `FORMAT_RF` (0 = fuera de la pieza). |
| `obtener_textura_espesor() -> Texture2D` | Espesor húmedo en GPU (R32F; muestrear con `filter_nearest`). |
| `obtener_textura_acabado() -> Texture2D` | Textura que lee el material (p. ej. para un mapa de calor en vivo). |
| `guardar_estado(ruta) -> Error` / `cargar_estado(ruta) -> Error` | Guarda/carga mapa y contabilidad (fichero comprimido). La pieza y la resolución deben coincidir. |
| `esta_lista()`, `usa_gpu()`, `resolucion()` | Estado. |

`DatosEspesor` (`datos_espesor.gd`): `ancho`, `alto`, `espesor_humedo_um[]`, `area_m2[]`,
`fraccion_solidos`, y `espesor_seco_um(i)`, `volumen_humedo_ml()`, `area_total_m2()`,
`espesor_humedo_medio_um()`, `imagen_espesor_humedo()`.

Las lecturas (`obtener_*`, `guardar_estado`) son síncronas: en GPU esperan a la
tarjeta. Usarlas al terminar la práctica, no en cada frame.

## 4. Ficheros

| Fichero | Qué es |
|---|---|
| `superficie_pintable.gd` | Interfaz pública (arriba). |
| `modelo_pulverizacion.gd` | Modelo físico de referencia y subpasos. |
| `mapa_geometria.gd` | Horneado de la malla en espacio UV. |
| `datos_espesor.gd` | Mapa reducido para evaluation/. |
| `ajustes_pintura.gd` | Tipo `AjustesPintura` (resolución, modelo, acabado). |
| `datos/ajustes_por_defecto.tres` | **Valores** de los ajustes (marcados `PENDIENTE VALIDAR (Fede)`). |
| `motores/motor_pintura.gd` | Interfaz común de los motores. |
| `motores/motor_pintura_gpu.gd` | Motor de GPU (compute shaders). Forward+ y Mobile. |
| `motores/motor_pintura_cpu.gd` | Motor de CPU: referencia para tests y último recurso (Compatibility). |
| `shaders/deposito.glsl`, `descuelgue.glsl`, `acabado.glsl` | Compute shaders. |
| `shaders/acabado_pieza.gdshader` | Material de la pieza. |
| `demo/demo_pintura.tscn` | Demostración en modo escritorio (abajo). |

Los parámetros técnicos están en las fichas de `data/` (pistola, producto, pieza,
criterios) y en `datos/ajustes_por_defecto.tres`; ninguno está fijo en el código.
Los ajustes de paint/ están en esta carpeta porque esta tarea solo toca paint/; si Fede
lo prefiere, se pueden mover a `data/` más adelante.

## 5. Probarlo sin gafas (modo escritorio)

1. Abrir el proyecto en Godot, abrir `paint/demo/demo_pintura.tscn` y pulsar
   **Ejecutar escena actual** (F6, o ⌘ + R en el Mac).
2. Ratón: mover la pistola (siempre perpendicular). **Clic izquierdo:** gatillo.
   **Rueda:** distancia (5–40 cm). **Espacio:** pasadas automáticas correctas
   (15 cm, 0,45 m/s, solape 50 %). **P:** cambiar imprimación / acabado. **R:** limpiar.
3. Arriba se ve la pintura emitida, depositada, overspray y la eficiencia.

Qué mirar: parado 1–2 s aparece un descuelgue hacia abajo; una pasada rápida o lejana
queda mate y deja ver el metal; recién pintado brilla (húmedo) y se apaga en ~1–2 min.

## 6. Tests

- `tools/check.sh` (headless, sin GPU): modelo, horneado, superficie completa con el
  motor de CPU. Los tests de GPU salen como *pendientes*.
- **Tests de GPU** (`tests/paint/test_motor_gpu.gd`: GPU = CPU en espesor, contabilidad,
  descuelgues y acabado). Necesitan una GPU con Vulkan. En el Mac (con ventana):

  ```bash
  tools/bin/godot --path . --xr-mode off -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gprefix=test_ -gexit
  ```

  (o `/Applications/Godot.app/Contents/MacOS/Godot` en lugar de `tools/bin/godot`).
  En Linux sin GPU sirve *lavapipe* (Vulkan por software) con `xvfb-run`; ver
  `docs/dependencias.md`.

## 7. Limitaciones conocidas y trabajo futuro

- **Giro de la pistola:** `TelemetriaPistola` no trae el eje del abanico. Se supone la
  pistola derecha (abanico vertical u horizontal según `abanico_vertical`). Propuesta
  para core/ (otra tarea): añadir `eje_abanico: Vector3` a la telemetría; el modelo ya
  trabaja con un eje mayor por subpaso, solo habría que leerlo.
- **Sin oclusión:** la pintura llega a todo texel que mire a la pistola, aunque otra
  parte de la pieza esté delante. En el panel plano no importa; para piezas cóncavas
  (perfiles, interiores) habrá que añadir un mapa de profundidad desde la pistola.
- **La pieza no debe moverse** durante la práctica (la geometría se hornea al empezar).
- **Descuelgues instantáneos:** aparecen en cuanto hay exceso, sin animación de caída.
- **Hilos de render:** el motor de GPU llama al `RenderingDevice` desde el hilo
  principal (modelo de hilos por defecto, "Safe"). No activar el modelo "Separate".
- La versión Android solo se ha probado con el renderer Mobile en un Vulkan por
  software, no en las Pico: ver `docs/pruebas-pendientes-gafas.md`.
