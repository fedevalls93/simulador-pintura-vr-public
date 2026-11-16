# Cómo evalúa el simulador

Explicación en lenguaje llano de qué mide el simulador al terminar una práctica, cómo
calcula la nota y dónde guarda los informes. Todos los números que salen aquí se pueden
cambiar en ficheros de texto (ver el final).

## 1. Qué mide

### El resultado (el mapa de espesor)

La pieza se divide en una cuadrícula muy fina (1024 × 1024 casillas en el PC). En cada
casilla el simulador sabe cuánta pintura hay: es el **mapa de espesor**, la única fuente de
verdad. Para evaluar se agrupan las casillas hasta 256 × 256 (casillas de unos 2,5 mm en las
piezas actuales) sin perder ni ganar pintura.

**Húmedo y seco.** El mapa guarda la película **húmeda** que cae (la que mediría la galga de peine
recién pintado). Al evaporarse el disolvente durante el **oreo** de cada producto
(`tiempo_oreo_s` en `data/productos/`), queda la **seca**: húmeda × sólidos en volumen. La nota y
los espesores del informe van en **seco**; el **descuelgue** se mira en la película **húmeda** (la
que puede caer). El informe da los dos: espesor húmedo medio depositado y espesor seco medio.

**Tipo de mano.** Antes de pintar se elige **mano normal** o **capa fina** (mano de niebla o capa
abierta). Cada una se evalúa contra su objetivo: la normal, contra el de la pieza (o el del
producto); la capa fina, contra el de capa fina del producto (`capa_fina_*`, más bajo). Si el
espesor medio es el del otro tipo, el informe lo avisa («es el de una capa fina, no el de una mano
normal»).

Con eso calcula, siempre en **película seca (µm)** y midiendo por **superficie real** de la pieza:

| Dato | Qué significa |
|---|---|
| Espesor medio, mínimo, máximo | Lo normal de un medidor de espesores, pero en toda la pieza. |
| Desviación | Cuánto varía el espesor de un sitio a otro (uniformidad). |
| % en tolerancia | Parte de la pieza entre el mínimo y el máximo de la ficha. |
| % sin cubrir | Parte con menos del 10 % del objetivo (prácticamente sin pintura). |
| % bajo espesor | Parte con pintura pero por debajo del mínimo. |
| % sobrecargado | Parte por encima del máximo. Incluye el descuelgue. |
| % descuelgue | Parte donde la película **húmeda** de una mano pasó del umbral de descuelgue (2 × la húmeda objetivo de una mano en vertical; más alto en superficies tumbadas y más bajo con productos poco viscosos). |
| % deja ver el fondo | Parte pintada que no llega al espesor con el que el producto tapa del todo (`espesor_cubricion_total_um`): lo que se ve transparente. |

Todo esto sale **por zonas**, las de la ficha de cada pieza (`data/piezas/`): por ejemplo
"Toda la chapa", "Bordes", "Nervio de rigidez" y "Hilera de remaches". Cada zona tiene su
**peso** en la nota (ahora 1 / 1,5 / 1,5 / 2) y puede ser **crítica**: si una zona crítica
queda sin cubrir más de un 5 %, la nota máxima es 4,5 (no apto), aunque el resto esté
perfecto. Donde las zonas se solapan (los bordes también son "toda la chapa"), cuenta la
última de la lista de la ficha, que es la más concreta.

### La técnica (lo que hizo la pistola)

Mientras sale pintura y la pistola apunta a la pieza:

| Dato | Cómo se mide |
|---|---|
| Distancia | Media, variación y % del tiempo a distancia óptima (10–15 cm) y aceptable (8–20 cm). |
| Velocidad de pasada | Media, variación y % del tiempo dentro de la **ventana de velocidad óptima**: la velocidad correcta con el equipo de la práctica ± el % del nivel de dificultad (ver más abajo). |
| Ángulo | Inclinación media respecto a la perpendicular y % del tiempo dentro de ±10°. |
| Pasadas | El simulador separa las pasadas solo: cada vez que se suelta el gatillo o se cambia de sentido (zigzag). |
| Solape | Entre cada pasada y la anterior: 50 % = cada pasada tapa la mitad de la anterior. Se calcula con la anchura de la franja que pinta el abanico **de verdad**: su orientación (si la pistola va girada), el regulador de abanico y la distancia a la que se pintó. |
| Gatillo | Cuántas veces se apretó o se soltó **encima** de la pieza (debe hacerse fuera). |

Con la pistola derecha el abanico sale vertical, lo correcto para pasadas horizontales. Si
el alumno gira la pistola (abanico tumbado a lo largo de la pasada), la franja que pinta
es estrecha: el solape baja y aparecen huecos entre pasadas, igual que en la realidad.

### Consumo

- **Pintura gastada (ml):** la que salió por la boquilla (la cuenta el sistema de pintura).
- **Pintura en la pieza (ml):** la que hay en el mapa de espesor.
- **Eficiencia de transferencia:** pintura en la pieza / pintura gastada. Se compara con la
  eficiencia máxima de la pistola (65 % en la HVLP por defecto).

### Defectos con su causa

El simulador busca **manchas** (grupos de casillas seguidas, de al menos 2 cm²) de seis
tipos: **descuelgue**, **exceso de espesor**, **falta de espesor**, **zona sin cubrir**,
**piel de naranja** y **pulverizado seco**. Todo se calcula al terminar la mano (nunca mientras se
pinta). Cada uno tiene su umbral en `data/evaluacion/por_defecto.tres`:

- **Descuelgue:** la película **húmeda** de una mano pasó del umbral: `factor_descuelgue` (2) × la
  húmeda objetivo de una mano, en una superficie vertical. En una superficie tumbada hace falta más
  (÷ pendiente^0,5) y con un producto poco viscoso menos (× (viscosidad / 18 s)^0,5): ver
  `data/ajustes_pintura/`. Es física: no cambia con el nivel ni con el tipo de mano.
- **Piel de naranja:** al menos la mitad (`piel_naranja_fraccion_minima`) de la pintura de la zona
  salió más lejos de 25 cm (`piel_naranja_distancia_m`), a más de 1,5 veces la velocidad correcta
  (`piel_naranja_factor_velocidad`) o con la presión por debajo del mínimo del producto.
- **Pulverizado seco:** al menos la mitad (`pulverizado_seco_fraccion_minima`) de la película de la
  zona llegó seca (paint/ lo calcula con la distancia y la presión de cada gota).

Para cada mancha mira qué hacía la pistola cuando pintaba encima y da la causa más
probable, por ejemplo:

- "Descuelgue en toda la chapa (16 cm², hasta 50 µm): te paraste 1,5 s a 12 cm"
- "Descuelgue en toda la chapa: pasada a 11 cm y 0,15 m/s (demasiado cerca y demasiado lenta)"
- "Exceso de espesor: 3 pasadas sobre la misma zona (demasiado solape)"
- "Falta de cubrición en bordes, pestañas y radios de plegado: alarga las pasadas hasta salir de la pieza"
- "Falta de cubrición en toda la chapa: hueco entre pasadas (solape medio 0 %)"
- "Falta de cubrición: pasaste por encima con el gatillo suelto"
- "Falta de espesor: pasada demasiado rápida (0,90 m/s)" / "demasiado lejos (30 cm)"
- "Descuelgue…: te paraste 1,5 s a 10 cm; repasaste sin esperar el oreo (10 min en este producto)"
- "Descuelgue…: te paraste 1,5 s a 10 cm; producto poco viscoso (14 s en copa Ford 4): descuelga con menos película"
- "Piel de naranja…: pistola lejos (29 cm): la pintura no se extiende" / "pasada demasiado rápida (0,90 m/s; la correcta es 0,45 m/s)" / "presión baja (1,2 bar; el producto pide 2,0–2,5): mala atomización"
- "Pulverizado seco…: pistola demasiado lejos (36 cm): las gotas llegan secas" / "presión alta (3,4 bar; el producto pide 2,0–2,5)"

En el PNG del informe cada defecto lleva un círculo con su número.

**Repasar sin esperar el oreo** (descuelgue y descuelgue con caída). Si en el sitio del defecto, al empezar otra
mano, seguía fluida más película de la mano anterior (capa `fluido_previo_um` de paint/) de la que queda al acabar
el oreo de una mano que justo no descuelga (`fraccion_fluida_tras_espera` × el umbral de descuelgue, de
`data/ajustes_pintura/`), la causa añade «repasaste sin esperar el oreo (X min en este producto)», con el
`tiempo_oreo_s` de la ficha. No hay valores nuevos. En aprendizaje, el panel de la práctica avisa antes («Mano
húmeda: espera 10 min antes de repasar»).

**Vocabulario (16 nov 2026).** Como en el libro (ud. 14, pp. 405 y 409): «descuelgue» (la **chorrera** de abajo se
muestra como «descuelgue con caída») y «falta de cubrición» (antes «sin cubrir») en los textos del alumno. Las
claves de los ficheros (`chorrera`, `sin_cubrir`…) y el mapa de calor («falta») no cambian.

**Chorreras.** Además de esas manchas, el simulador cuenta las **chorreras**: la pintura que
ha descolgado de verdad (paint/ la simula y la manda con el mapa, capa `descuelgue_m`: lo
que cae cada punto). Cada grupo de puntos que cae al menos `longitud_minima_chorrera_m`
(5 mm; según el nivel) es una chorrera; su largo es lo máximo que cae. Salen en los
defectos con su causa (las mismas que el descuelgue, más el equipo: *boquilla de 2,0 mm,
no adecuada para…*, *presión baja…*) y **restan nota directamente** (apartado 2).

**Equipo.** El informe dice la boquilla usada (y si era de las del producto), la presión
media (y si estaba en el rango del producto) y el % de la pieza con pulverizado seco.

## 2. Cómo se calcula la nota

Cinco apartados, cada uno de 0 a 100 %:

| Apartado | Cómo puntúa | Peso por defecto |
|---|---|---|
| Espesor | % de la pieza en tolerancia (del tipo de mano elegido), con el peso de cada zona de la ficha. | 30 % (antes 35 %) |
| Uniformidad | 100 % si el espesor es igual en todas partes; 0 % si la variación es la mitad de la media. | 15 % (antes 20 %) |
| Técnica | Distancia 30 %, velocidad 25 %, ángulo 15 %, solape 20 %, gatillo 10 %. | 35 % (antes 25 %) |
| Eficiencia | Eficiencia conseguida / (65 % de la eficiencia máxima de la pistola). | 10 % |
| Defectos | 100 % menos lo que resta cada defecto (según su tamaño, gravedad y zona). | 10 % |

**Nota = 10 × suma de (peso × puntuación) − chorreras**, con el tope por zona crítica sin
cubrir si toca. Cada chorrera resta `puntos_chorrera` (0,3) más `puntos_chorrera_por_cm`
(0,1; antes 0,15) por cm de largo, con un máximo de `puntos_chorreras_maximo` (2; antes 3)
entre todas. Las chorreras no cuentan además en el apartado *Defectos* (no se restan dos veces): un
descuelgue que ha chorreado sale en la lista, pero resta solo como chorrera.

**Eficiencia que puntúa entera.** En una pieza de taller las pasadas empiezan y acaban fuera, así
que una técnica perfecta en el panel plano deja en la pieza un 40–44 % de la pintura, no el 65 % de
la pistola con todo el abanico dentro. Por eso el apartado puntúa entero con el
`fraccion_eficiencia_buena` (65 %) de la eficiencia de la pistola (≈ 42 %). Antes una técnica
perfecta perdía aquí 0,4 puntos.

**Descuentos con su motivo.** Cada punto que se pierde sale en el informe (CSV: filas
«descuento N»; JSON: `descuentos`) y los 5 mayores en la pantalla de resultados («DÓNDE SE HAN
PERDIDO LOS PUNTOS»): lo que no se ha ganado en cada apartado (y en cada parte de la técnica), lo
que resta cada defecto, las chorreras y el tope por zona crítica. Suman 10 − nota. Ejemplo:
«−1,2 técnica (velocidad): solo el 40 % del tiempo a la velocidad buena (0,35–0,65 m/s); velocidad
media 0,81 m/s».

**Qué sale ahora** (prácticas simuladas con el motor de pintura, `tests/calibracion/`): una mano
perfecta con la epoxi saca 9,8; quien sigue la bola guía, 9,1–9,7 en Fácil y 8,3–9,6 en Medio; un
principiante decente que no la sigue (y no deja bordes sin cubrir), 7,2–7,5 de media en Fácil y
5,2–5,8 en Medio. Ir demasiado deprisa (5,6), demasiado cerca con una parada (2,3) o demasiado lejos
(4,8) baja la nota y el descuento mayor dice por qué.

**Velocidad correcta (no es un valor fijo).** La ventana de velocidad óptima se calcula para cada
práctica: su centro es la velocidad a la que **una mano deposita el espesor seco objetivo del
producto** con el equipo que se ha usado (`core/velocidad_correcta.gd`), y su anchura es la del
nivel (`velocidad_tolerancia_pct`: Fácil ± 45 %, Medio ± 30 %, Difícil ± 20 %). El centro sale de
lo mismo que usa la pintura: el caudal (caudal máximo × pomo de caudal × (boquilla / de serie)²,
con el gatillo a fondo), los sólidos en volumen del producto, la eficiencia de transferencia (que
baja con la presión y la distancia), la anchura del abanico a la distancia óptima y el solape del
50 %: `v = caudal × eficiencia / (separación entre pasadas × espesor húmedo por mano)`. El acabado
se da en 2 manos, así que cada una pone la mitad del espesor (las manos son las de la ficha de cada
producto). Con **capa fina**, la mano es la de capa fina: sale más deprisa. Un test pinta con el motor de pintura
a esa velocidad y comprueba que sale el espesor (`tests/calibracion/test_velocidad_correcta.gd`).
Si el alumno cambia la boquilla, el caudal, el abanico o la presión, la velocidad buena se recalcula al
momento; al evaluar se usa el equipo con el que se pintó (boquilla, presión media y la media de los
pomos). La velocidad correcta y la ventana salen en el informe y en las recomendaciones («la
velocidad buena con este equipo es 0,32 m/s»).

**Solape.** Cada pasada se compara con la anterior **paralela** de la misma mano (un repaso
cruzado en medio no deja sin medir la siguiente). Una pareja puntúa 100 % si su solape está
dentro del margen del objetivo (50 %): por debajo, `solape_tolerancia_pct`; por encima,
`solape_tolerancia_superior_pct` (algo mayor: más juntas cargan más pero no dejan rayas). Fuera
del margen baja hasta 0 al alejarse otro margen igual.

**Niveles de dificultad** (`data/dificultad/`): fácil, medio y difícil. Cada uno es un perfil
con distancia, anchura de la ventana de velocidad (en % de la velocidad correcta), ángulo,
márgenes de solape, anchura de la tolerancia de espesor (`factor_tolerancia_espesor`), cuánto
resta la falta de uniformidad (`factor_penalizacion_uniformidad`), cuánto restan los defectos y
las chorreras (`factor_penalizacion_defectos`), mancha mínima y chorrera mínima. Fácil es
permisivo, Medio es razonable para un alumno de FP con práctica y Difícil se parece al taller
real (tolerancia de espesor = la hoja técnica). Se elige en el menú y la
evaluación usa una copia de los criterios con esos valores (`PerfilDificultad.aplicar`). El
nivel sale en el informe (`dificultad`). La física de la pintura no cambia con el nivel.

**Ahorro.** El informe trae también lo que costaría la misma práctica en la cabina real
(tiempo, pintura con la mezcla mínima, disolvente, euros y gramos de COV): `data/ahorro/` y
el precio y los COV de cada producto en `data/productos/`.

| Nota | Nivel |
|---|---|
| menos de 5 | no apto |
| 5 a 6,99 | apto |
| 7 a 8,99 | bien |
| 9 o más | excelente |

### Recomendaciones

Al final salen **las 3 mejoras que más nota le han costado** al alumno (en la pantalla de
resultados y en el informe), en frases como:

- "Aléjate un poco: pinta a 10–15 cm de la pieza. De media estuviste a 22 cm."
- "Mueve la pistola más rápido: tu velocidad media fue 0,15 m/s y la velocidad buena con este equipo es 0,37 m/s (entre 0,26 y 0,48 m/s)."
- "Aprieta el gatillo antes de entrar en la pieza y suéltalo después de salir: lo hiciste encima de la pieza 8 veces."

Si todo está bien: "¡Buen trabajo! Mantén la misma técnica…".

### Sistemas de pintado (varias capas)

Con un **sistema** (`data/sistemas/`) cada capa es una práctica normal y se evalúa como tal, **contra
el espesor de su capa** (la capa trae su objetivo, su tolerancia, sus manos y su oreo: `CapaSistema`
pasa a la evaluación una copia de la ficha del producto con esos valores). Al terminar el sistema,
`EvaluadorSistema` (evaluation/) junta:

| Parte | Cómo puntúa | Peso por defecto |
|---|---|---|
| Capas | Media de la nota de cada capa (ponderada por su `peso`). Una capa sin aplicar, 0. | 70 % |
| Conjunto | El **espesor total** (en cada punto, la suma del espesor seco de todas las capas) frente al del sistema (la suma de las capas, o `espesor_total_*`): 70 % superficie en tolerancia, 30 % uniformidad (0 cuando desviación / media = 0,5). La tolerancia se ensancha con el nivel igual que en cada capa. | 30 % |
| Orden y secado | Resta puntos por error: orden 1,5, secado fuera de la ventana antes de la capa siguiente 1, entre manos 0,5, capa sin aplicar 2, manos de menos 0, × `factor_penalizacion_orden_tiempos` del nivel (Fácil 0 = solo avisa, Medio 0,5, Difícil 1). | — |

**Nota del sistema = 10 × (0,7 × capas + 0,3 × conjunto) − errores de orden y secado** (mínimo 0). Los descuentos
explican cada punto (capas, conjunto y cada error con su causa). Todo está en
`data/evaluacion_sistemas/por_defecto.tres` (marcado PENDIENTE VALIDAR (Fede)).

**Cómo se detectan los errores** (`core/practica_sistema.gd`). No hay esperas reales ni reloj: el tiempo de
secado solo avanza con **«Dejar secar»**, una lista de tiempos fijos (`data/secado/`) que el alumno elige al
terminar una mano o una capa (el tiempo salta de golpe y la pintura seca lo que toca). Lo dejado secar se juzga
contra la **ventana de repintado del producto** que se seca (`data/productos/`; `core/ventana_repintado.gd`):

- **Entre manos:** de `tiempo_oreo_s` a `tiempo_repintado_max_s`. Tras «Dejar secar», la primera pintura que
  llega a la pieza empieza la mano siguiente y se juzga lo dejado secar.
- **Antes de la capa siguiente:** de `tiempo_repintado_min_s` a `tiempo_repintado_max_s` del producto de la capa
  de debajo. Se juzga con la primera pintura de la capa nueva.
- **Secado corto** (menos del mínimo): error con la causa `causa_secado_corto` (disolvente atrapado, riesgo de
  levantado). **Secado largo** (más del máximo, si el producto lo tiene): error con `causa_secado_largo` (mala
  adherencia, hay que lijar). Dentro de la ventana, nada. Sin máximo (`tiempo_repintado_max_s` = 0), solo el mínimo.
  El informe da los números: «dejaste secar 10 min; la ficha de «Imprimación epoxi 2K» pide entre 5 h y 48 h».
- **Orden:** al elegir una capa, si queda alguna de debajo sin aplicar (con el `motivo_orden` de la saltada).
- **Capa sin aplicar** (se terminó el sistema sin ella) y **manos de menos** (aviso).

Además, una mano sobre película aún fluida descuelga de verdad (la física de la Fase 2): «Dejar secar» adelanta
el reloj de la pintura (`EventBus.secado_adelantado`), así que lo que se ve en la pieza y lo que se evalúa cuadran.

**Ayuda al dejar secar** (`data/secado/`: `ayuda_por_dificultad`, `ayuda_examen`): Fácil, la ventana
recomendada; Medio, la hoja técnica del producto (sin decir qué elegir); Difícil y examen, nada.

**Informe del sistema** (`ExportadorInformeSistema`): en la carpeta del alumno,
`sistema_<sistema>_<pieza>_<fecha>.json` (todo: nota, capas, conjunto, errores con `puntos`,
`solo_aviso`, `secado_s`, `minimo_s` y `maximo_s`, cada «Dejar secar» y descuentos), `.csv` (una sección por
capa, el conjunto y cada error con «qué pasó», «causa / riesgo», «dejado secar» y «ventana de la ficha»), `.png` (mapa de calor del espesor total con su leyenda) y `…_capa1.png`,
`…_capa2.png`… (el de cada capa). Cada capa tiene además su informe de intento normal (las rutas van
en el JSON del sistema, `capas[k].informe`).

## 3. Dónde se guardan los informes

Al terminar la evaluación, cada práctica guarda sola tres ficheros y apunta una línea en el
histórico del alumno (no hay que pulsar nada):

```
informes/
  maria_jose_nunez/
    historial.csv                                  ← una fila por intento (nota, nivel, espesor…)
    intento_001_panel_plano_20261104_102030.json   ← todos los datos (para programas)
    intento_001_panel_plano_20261104_102030.csv    ← todos los datos (para Excel)
    intento_001_panel_plano_20261104_102030.png    ← mapa de calor con leyenda en µm y los defectos numerados
```

La carpeta `informes/` está en la carpeta de datos de usuario de Godot:

- **Mac:** `~/Library/Application Support/Godot/app_userdata/Simulador de pintura VR — IES Vall d'Alba/informes/`
  (en el Finder: menú *Ir → Ir a la carpeta…* y pegar la ruta).
- **Windows:** `%APPDATA%\Godot\app_userdata\Simulador de pintura VR — IES Vall d'Alba\informes\`
  (pegar la ruta en la barra del Explorador).

Los CSV se abren con doble clic en Excel: usan `;` y coma decimal, como Excel en español.

El nombre de la carpeta del alumno se escribe sin tildes ni mayúsculas, así que
"María José Núñez" y "maria jose nuñez" son el mismo alumno. El número de intento sigue
solo: 1, 2, 3…

En el mapa de calor: **azules** = falta pintura (oscuro = sin cubrir), **gris claro** = en
tolerancia, **rojos** = sobra pintura (oscuro = descuelgue). Es el mismo mapa que se ve
pintado sobre la propia pieza en la pantalla de resultados (botón **Espesor**).

En la ventana del profesor (PC), el detalle de cada intento dice dónde está su informe y el
botón **Carpeta de datos** abre la carpeta donde están `informes/` e `historial/`.

## 4. Cambiar los valores

Se abren con cualquier editor de texto (punto como decimal):

- `data/evaluacion/por_defecto.tres` (**un solo fichero** con todos los criterios): rangos
  de buena técnica (distancia, velocidad, ángulo, solape), umbrales de descuelgue y "sin
  cubrir", los **5 pesos principales** de la nota, el reparto dentro de la técnica, lo que
  resta cada defecto, el área mínima de un defecto, el tope por zona crítica sin cubrir,
  los umbrales de los niveles (5 / 7 / 9) y cuántas recomendaciones se dan.
- `data/piezas/<pieza>.tres`: las **zonas** de cada pieza (dónde están, su peso, si son
  críticas y el consejo para el alumno). Ver `pieces/README.md`.

Todos los valores marcados `PENDIENTE VALIDAR (Fede)` son provisionales. Después de
cambiar algo, pasar `tools/check.sh` para comprobar que los ficheros siguen siendo
coherentes.
