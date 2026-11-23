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
  **solo** a partir de esas micras. La nota también sale de ahí: al terminar la práctica
  el mapa pasa a evaluation/.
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
 pieza montada ────► HorneadoPieza → MapaGeometria  (CPU, en otro hilo; caché)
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
  `b = relación_aspecto · a`. La anchura y la relación de aspecto son las del abanico real
  de cada muestra de telemetría (`anchura_abanico_m` y `alto_abanico_m`, con el regulador de
  abanico aplicado); solo si la muestra no las trae se usan las de la ficha de la pistola.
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

**Orientación del abanico:** el eje mayor de cada subpaso es el `eje_abanico` real de la
telemetría (interpolado entre muestras y hecho perpendicular al eje de la pistola): si el
alumno gira la pistola, la franja pintada gira con ella. Cada subpaso lleva su abanico (eje
× semieje de referencia y relación de aspecto, ver `ModeloPulverizacion.FLOATS_POR_SUBPASO`),
igual en CPU que en el shader de GPU.

### Contabilidad

- **Emitida:** `caudal × dt` de cada subpaso con el gatillo pulsado.
- **Depositada:** `Σ incremento de espesor × área` de los texels (µm × m² = ml),
  sumada en la GPU por grupos de trabajo en un contador de 64 bits (enteros de 1e-10 ml)
  y leída **de forma asíncrona** para no frenar el render: llega 2–3 frames después.
- **Overspray** = emitida − depositada. **Eficiencia** = depositada / emitida.
- Al final de la práctica, el volumen exacto está siempre en el mapa:
  `obtener_mapa().volumen_humedo_ml()`; el mapa lleva también la pintura emitida
  (`volumen_emitido_ml`), así que la eficiencia sale de una sola fuente.

### Material de acabado (`shaders/acabado_pieza.gdshader`)

- **Poder cubriente (Fase 2):** el color del producto se mezcla con el del **fondo** según el espesor
  seco y la curva del producto: `opacidad_maxima × (1 − (1 − seco / espesor_cubricion_total)^forma)`
  (`FichaProducto.opacidad`, la misma cuenta en GDScript para el informe). El fondo es la capa
  anterior del sistema (`FichaProducto.capa_anterior_id`: bajo el barniz, la base; bajo el aparejo, la
  epoxi) con su color y su aspecto, o el aluminio si no hay. Donde no hay pintura se ve el fondo tal
  cual. Solo mezcla de color (sin transparencia real): mismo coste en Pico que antes.
- **Brillo según espesor:** con poco espesor seco (respecto al objetivo de la pieza) la
  película es mate y **porosa** (se ve el metal en puntos); a partir de `ratio_brillo`
  tiene el brillo pleno del producto.
- **Relieve:** la normal se perturba con el **gradiente del espesor** (pasadas, solapes,
  descuelgues) y con **piel de naranja** (ruido fino que crece con ese gradiente; la
  pintura húmeda nivela y tiene menos). Exagerado `exageracion_relieve` veces: un relieve
  real de micras sería invisible. Usa derivadas de pantalla: la malla no necesita tangentes.
- **Húmedo / seco:** cada texel recuerda cuándo recibió pintura; el aspecto húmedo
  (muy brillante y algo más oscuro) se pierde con el **oreo del producto** (`FichaProducto.tiempo_oreo_s`,
  la misma constante que la película fluida) y el relieve pasa del espesor húmedo al seco
  (húmedo × sólidos) a la vez: `FichaProducto.espesor_tras_um`.
- **Clearcoat solo en PC** (`#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS`).
- Sin post-procesado: nada extra en Android.

### Descuelgues (solo visual)

Umbral (película fluida por mano, en vertical) = `factor_descuelgue` (de los criterios de evaluación) ×
espesor húmedo objetivo de una mano × (viscosidad del producto / `viscosidad_referencia_ford4_s`)^0,5
(`AjustesPintura.umbral_fluido_descuelgue_um`). En una superficie de pendiente p (0–1) el umbral es
el de la vertical ÷ p^`exponente_pendiente_descuelgue` (`PeliculaHumeda.umbral_en_pendiente`, igual en
`deposito.glsl` y `pelicula.glsl`): tumbada hace falta más película. Al sacar el mapa de una práctica
terminada se añade la capa `pendiente` (CapasPintura) para que la evaluación cuente el descuelgue con la
película húmeda; las lecturas en vivo no la calculan.

Donde se supera, la pintura sobrante "cuelga" hacia abajo según la gravedad en
coordenadas globales, proyectada sobre la superficie (en una superficie horizontal no
cuelga). Longitud proporcional al exceso, con un labio inferior más grueso. Es una
aproximación visual: **no cambia el mapa de espesor** (la evaluación ve lo depositado).

### Resolución por plataforma

Lado del mapa = `resolucion_mapa_espesor` de la ficha de la pieza, sin pasar del tope del
preset de calidad de la plataforma (`Calidad.resolucion_mapa_pintura`, en `data/calidad/`:
PC 2048, Pico 512). Sin GPU ≤ `resolucion_maxima_cpu` (256; motor de CPU, lento).

## 3. Interfaz pública

Componente **`SuperficiePintable`** (`superficie_pintable.gd`), hijo de la `MeshInstance3D`
de la pieza (la malla necesita UV sin solapes; `canal_uv` permite usar UV2).

Escucha en `EventBus`: `sesion_iniciada`, `telemetria_pistola_actualizada`, `sesion_terminada`.
Emite en `EventBus`:
- `pintura_aplicada(telemetria, volumen_emitido_ml, volumen_depositado_ml)` (en GPU con 2–3
  frames de retraso, con la telemetría de su muestra).
- `mapa_espesor_listo(id_sesion, mapa)` al **completarse** la práctica (no si se cancela): el
  `MapaEspesor` agrupado hasta `CriteriosEvaluacion.resolucion_mapa_evaluacion` (256). Llega
  unos frames después sin parar la imagen (`obtener_mapa_async`: en GPU se lee una textura por
  frame con `texture_get_data_async` y el agrupado va en otro hilo; da lo mismo que `obtener_mapa`).
- `preparacion_pintura(id, preparando)` mientras hornea la pieza por adelantado: pieces/ le
  da la ficha (`ficha_prevista`) al montarla y la geometría se hornea en otro hilo en cuanto
  la pieza está en su sitio (otra vez si cambia la altura). GestorSesion espera en el 0 de la
  cuenta atrás si aún no ha acabado. La misma pieza repetida no se vuelve a hornear.

pieces/ añade el componente solo a cada pieza (hijo de su malla). El material de acabado se
pone solo en las superficies con UV pintables (`MapaGeometria.superficies_pintables`): la
trasera de las piezas conserva su material. Los cantos de la chapa pintable sí se pintan (ver
*Cantos* al final).

| Método | Qué hace |
|---|---|
| `inicializar(ficha_pieza, producto, pistola, malla = null) -> bool` | Prepara la pieza (lo hace solo al recibir `sesion_iniciada`). |
| `depositar(telemetria)` | Suma la pintura de una muestra (lo hace solo con el bus). |
| `reiniciar()` | Deja la pieza sin pintura y la contabilidad a cero. |
| `contabilidad() -> Dictionary` | `pintura_emitida_ml`, `pintura_depositada_ml`, `overspray_ml`, `eficiencia_transferencia`, `depositos_pendientes`. |
| `obtener_mapa(lado_maximo = 0) -> MapaEspesor` | **El mapa de espesor** (tipo de core/, el que usa evaluation/): espesor húmedo, área y punto de la pieza por texel, agrupado hasta `lado_maximo` (0 = resolución completa) conservando el volumen, y la pintura emitida. |
| `obtener_mapa_espesor() -> Image` | Espesor húmedo (µm) a resolución completa, `FORMAT_RF`. |
| `obtener_mapa_area() -> Image` | Área (m²) de cada texel, `FORMAT_RF` (0 = fuera de la pieza). |
| `obtener_textura_espesor() -> Texture2D` | Espesor húmedo en GPU (R32F; muestrear con `filter_nearest`). |
| `obtener_textura_acabado() -> Texture2D` | Textura que lee el material (p. ej. para un mapa de calor en vivo). |
| `guardar_estado(ruta) -> Error` / `cargar_estado(ruta) -> Error` | Guarda/carga mapa y contabilidad (fichero comprimido). La pieza y la resolución deben coincidir. |
| `esta_lista()`, `usa_gpu()`, `resolucion()` | Estado. |

`MapaEspesor` está en `core/tipos/mapa_espesor.gd` (ver `core/README.md`): `ancho`, `alto`,
`humedo_um[]`, `area_m2[]`, `posicion_m[]`, `fraccion_solidos`, `tamano_m`,
`volumen_emitido_ml`, y `espesor_seco_um(i)`, `volumen_humedo_ml()`, `area_total_m2()`,
`espesor_humedo_medio_um()`, `imagen_espesor_humedo()`, `proyectar(punto)`.

Las lecturas (`obtener_*`, `guardar_estado`) son síncronas: en GPU esperan a la
tarjeta. Usarlas al terminar la práctica, no en cada frame.

## 4. Ficheros

| Fichero | Qué es |
|---|---|
| `superficie_pintable.gd` | Interfaz pública (arriba). |
| `modelo_pulverizacion.gd` | Modelo físico de referencia y subpasos. |
| `mapa_geometria.gd` | Horneado de la malla en espacio UV. |
| `ajustes_pintura.gd` | Tipo `AjustesPintura` (tope sin GPU, modelo, acabado). Valores en `data/ajustes_pintura/por_defecto.tres` (marcados `PENDIENTE VALIDAR (Fede)`). |
| `motores/motor_pintura.gd` | Interfaz común de los motores. |
| `motores/motor_pintura_gpu.gd` | Motor de GPU (compute shaders). Forward+ y Mobile. |
| `motores/motor_pintura_cpu.gd` | Motor de CPU: referencia para tests y último recurso (Compatibility). |
| `shaders/deposito.glsl`, `descuelgue.glsl`, `acabado.glsl` | Compute shaders. |
| `shaders/acabado_pieza.gdshader` | Material de la pieza. |
| `demo/demo_pintura.tscn` | Banco de prueba de la pintura sola, en modo escritorio (abajo). |

Los parámetros técnicos están en las fichas de `data/` (pistola, producto, pieza,
criterios) y en `data/ajustes_pintura/por_defecto.tres`; ninguno está fijo en el código.

## 5. Probarlo sin gafas (modo escritorio)

Lo normal es probarlo en el simulador completo (escena principal, ver
`docs/como-ejecutar.md`). Para mirar solo la pintura hay un banco de prueba:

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

- **Sin oclusión:** la pintura llega a todo texel que mire a la pistola, aunque otra
  parte de la pieza esté delante. En el panel plano no importa; para piezas cóncavas
  (perfiles, interiores) habrá que añadir un mapa de profundidad desde la pistola.
- **La pieza no debe moverse** durante la práctica (la geometría se hornea antes de empezar; el
  gestor de sesión no deja cambiar la altura del caballete mientras se pinta).
- **Descuelgues instantáneos:** aparecen en cuanto hay exceso, sin animación de caída.
- **Hilos de render:** el motor de GPU llama al `RenderingDevice` desde el hilo
  principal (modelo de hilos por defecto, "Safe"). No activar el modelo "Separate".
- La versión Android solo se ha probado con el renderer Mobile en un Vulkan por
  software, no en las Pico: ver `docs/pruebas-pendientes-gafas.md`.

## Presión de aire y pieza girada (noviembre 2026)

- **Presión desde el menú de mano:** gun/ emite `EventBus.presion_aire_cambiada(bar)` y la
  `SuperficiePintable` de la práctica la aplica con `establecer_presion_aire()` (eficiencia,
  abanico, pulverizado seco, humedad y piel de naranja). Al empezar cada práctica, gun/ le
  recuerda su presión (los pomos se conservan entre intentos).
- **Lectura en vivo:** con `EventBus.lectura_mapa_pedida(lado)` la superficie activa contesta
  con `lectura_mapa_lista(mapa)` usando `obtener_mapa_async(…, ligera = true)` (sin parar la
  imagen; en GPU solo se leen el espesor y la caída de las chorreras, 2 texturas de 4). Una sola
  lectura a la vez: el menú de mano (cada 2 s, abierto) y el panel de cobertura (cada 1,5 s, en
  aprendizaje) reciben la misma.
- **Boquilla:** `EventBus.boquilla_cambiada(mm)` → `establecer_boquilla()`. Si no es de las del
  producto (`FichaProducto.boquillas_adecuadas_mm`), la película descuelga antes
  (`factor_descuelgue_boquilla_inadecuada`). El caudal ya llega en la telemetría. Los efectos
  de la presión se miden respecto a la recomendada del producto (`presion_recomendada_bar`).
- **Shaders compartidos:** los 6 shaders de cálculo se compilan una vez para todo el programa,
  en el menú, uno por frame (`MotorPinturaGPU.precalentar()`); al empezar a pintar ya están.
- **Pieza girada después de hornear** (soporte giratorio): la geometría horneada está en
  coordenadas del mundo con la pieza como estaba al empezar. Si la pieza se mueve después,
  `depositar()` pasa cada muestra a esa posición (pintar la pieza girada es lo mismo que pintar
  la pieza sin girar con la pistola girada al revés), sin volver a hornear. Test:
  `test_pieza_girada_tras_hornear_pinta_en_el_mismo_sitio`.

## Sistemas de pintado (Fase 3)

- Cada capa de un sistema es una práctica normal: al empezarla, el mapa se vacía y la capa de debajo se ve
  como **fondo** del material con su color (`AjustesPintura.fondo` lee el metadato `META_COLOR_FONDO` que pone
  GestorSesion en el producto de la capa). No hay texturas nuevas: el espesor de cada capa terminada lo
  guarda evaluation/ en RAM (ver docs/rendimiento.md, «Sistemas de pintado»).
- `EventBus.secado_adelantado(s)` → `SuperficiePintable.adelantar_secado(s)`: «Dejar secar» (no hay esperas
  reales: el tiempo salta) adelanta el reloj de la película: orea y deja de descolgar lo que toca. La repetición
  (replay/) graba cada salto y lo vuelve a dar al repintar.

## Viscosidad de la mezcla (rutina de preparación, fase 3d)

La viscosidad de la mezcla que ha hecho el alumno llega en el producto de `sesion_iniciada` (`viscosidad_ford4_s`; la de la ficha, en
`FichaProducto.viscosidad_ficha_s()`) y entra en el modelo que ya había, sin modelo nuevo: `AjustesPintura.factor_viscosidad_descuelgue()`
(menos segundos de copa → descuelga antes) y, nuevo, `factor_viscosidad_piel_naranja()` (más segundos que `viscosidad_max_ford4_s` de la
ficha → más piel de naranja, el mismo uniforme del material que la presión baja) y `fraccion_mala_por_viscosidad()` (para el detector). Con
la mezcla de la ficha todos valen 1. Valores: `data/ajustes_pintura/por_defecto.tres` (`exponente_viscosidad_piel_naranja`,
`exceso_viscosidad_piel_naranja_completo`).

## Motas y abanico torcido (rutina de preparación, fase 3d-2)

Dos cosas nuevas que salen de `EstadoRutina` (`EventBus.rutina_aplicada`, antes de `sesion_iniciada`; `SuperficiePintable.aplicar_rutina()`):

- **Abanico torcido** (boquilla sucia): `ModeloPulverizacion.asimetria_abanico` (0–1) inclina el reparto del abanico a lo largo de su eje mayor:
  un lado carga `(1 + a)` veces y el otro `(1 − a)` veces lo normal en su borde. Una inclinación lineal **no cambia la masa** del abanico. Igual en CPU
  (`tasa_um_s`) y en GPU (`deposito.glsl`, `par.m[4].w`). La misma asimetría la usa la probeta de la mesa (`rutina/probeta_abanico.gd`).
- **Motas** (camino B de `docs/propuesta-fase-3d.md`, 3.6): `SitiosDefectos` reparte al azar (con la semilla del intento) **sitios posibles** por celdas de
  una rejilla de referencia en UV (128 × 128), con un número de sitios por celda que sale de su superficie: **no dependen de la resolución del mapa**
  (PC 2048 y Pico 512 tienen los mismos). Cada sitio lleva `u` entre 0 y 1. Mientras se pinta, `EstadoRutina.carga_suciedad(ml_gastados)` (`s`, baja
  con la pintura que sale: la purga) se manda al motor (`MotorPintura.establecer_carga_motas`); un sitio se convierte en mota **si le llega pintura
  mientras `s > u`**, una sola vez, y suma `espesor_mota_um` al espesor de su texel. Resultado: el número de motas es proporcional a `s`, solo hay
  donde se ha pintado y, si `s` baja con la purga, salen en las primeras pasadas. La cuenta va en una **capa nueva `"motas"`** (`CapasPintura`; 0 o 1
  por texel; al agrupar en bloques **se suma**, no se hace la media: `CapasPintura.CAPAS_CONTADAS`) y evaluation/ la lee (`DetectorMotas`).
- **Coste en GPU:** `s` y el espesor de la mota viajan en las constantes del depósito (`pc.c0.z`, `pc.c0.w`); con `s = 0` (feria, práctica rápida,
  rutina bien hecha) el shader **se salta todo con una condición uniforme** (no lee los sitios). La textura de sitios (R32F, una por pieza) es la
  única textura nueva; la cuenta de motas va en el canal libre de `aplicacion` (A). `tests/paint/test_motor_gpu.gd` (CPU = GPU) hay que repetirlo
  con GPU (aquí no hay): `docs/pruebas-pendientes-gafas.md`.

## Cantos: pintar a 45° (23 nov 2026)

**Problema (Fede, con gafas):** al pintar un canto casi no quedaba pintura salvo con la pistola muy
perpendicular. Lo correcto es apuntar a la arista con la pistola en la bisectriz (a ~45° de la cara y del canto)
para que el abanico reparta pintura en los dos.

**Causas medidas** (tests headless con el motor de CPU; referencia = la misma pasada de frente sobre la cara,
47,2 µm húmedas):

1. **El canto de la chapa no estaba en el mapa de espesor.** pieces/ lo ponía en la superficie 1 (UV −1, como la
   trasera): 0 µm siempre, se veía el aluminio y la evaluación no lo veía. En el panel plano son 40 cm² (todo su
   perímetro × 2 mm). Con la pasada a 45° la cara de al lado recibía lo que debe (30–33 µm, un 70 % = cos 45°) pero
   el canto nada. La física del depósito (coseno con la normal, abanico) **no** era el problema: en una caja de prueba
   con las dos caras en el mapa, la arista y las dos caras reciben un 70 %.
2. **La arista se vaciaba más cuanto más fino el mapa.** Al meter el canto en el mapa sin radio, `FactorGeometria`
   medía la curvatura de la arista sobre un texel: con un mapa de 256 la arista se quedaba con 23,4 µm (50 %) y con
   512 con 17,0 µm (36 %), camino del 21 % (0,3 de «arista viva» × cos 45°). El PC (2048) habría pintado peor los
   cantos que las Pico (512).
3. Las costuras y el relleno de las islas UV **no** dejaban texels sin pintar (los del borde reciben lo mismo que
   sus vecinos), y las normales de los pliegues con radio (pestañas del panel remachado) ya daban un 93–104 % a 45°.

**Arreglo:**

- **pieces/ (`ConstructorLamina`)**: el canto de la chapa pintable va en la **superficie 0**, con sus UV en una
  franja pegada al contorno de la isla UV (por fuera, con el ancho del grosor de la chapa: misma densidad de texel,
  sin costura con la cara) y con un **redondeo** de `radio_canto_m` (ficha de cada pieza, 0,5 mm): la normal empieza
  en la bisectriz y pasa a la del canto a 0,5 mm de profundidad. La geometría y la colisión no cambian. Pintando
  solo de frente (coseno 0 en el canto) el canto plano queda sin pintar, como en la realidad.
- **paint/ (`FactorGeometria`, igual en `shaders/bordes.glsl`)**: la curvatura medida no pasa de
  1 / `radio_minimo_arista_m` (1 mm, `data/ajustes_pintura/`): ningún canto real es más vivo, y la arista recibe lo
  mismo con cualquier resolución (como mínimo el 56 % por la tensión superficial).
- El coseno del ángulo y el resto del modelo **no cambian**: una cara pintada de frente da lo mismo que antes.

**Resultado** (`tests/paint/test_cantos.gd`): pasada a 45° del canto frente a la misma pasada de frente — chapa de
1,6 mm: cara 66 %, arista 71 %, canto 62 %; caja (taco de 3 cm): cara 66 %, arista 54 %, canto 54 %. El mínimo que se
exige es `fraccion_minima_canto_45` (50 %, `data/ajustes_pintura/`), y nada pasa de la pasada de frente (el canto no
se carga de más).
