# data/rutina/ — la mesa de preparación (fase 3d)

Aquí está **todo lo técnico** de la rutina física de preparación (la mesa con los botes, los vasos medidores (`vasos/`), la copa
Ford 4 sobre su trípode y el pulsador «Empezar la mezcla de nuevo»): cómo se coge y se suelta, dónde está la mesa, cómo se vierte, cómo la mezcla da una viscosidad, cómo se mide
con la copa y qué ayuda y qué penalización lleva cada nivel. Nada de esto está en el código.

- Explicación en lenguaje llano para Fede: [`docs/docente/rutina-preparacion.md`](../../docs/docente/rutina-preparacion.md).
- **Ficha:** `por_defecto.tres` (tipo `ConfiguracionRutina`, en `core/tipos/configuracion_rutina.gd`, que también la valida:
  `tests/rutina/test_datos_rutina.gd`).
- **Todos los números son provisionales** (`PENDIENTE VALIDAR (Fede)`): se ajustan con las gafas puestas. Se editan con un
  editor de texto; si se guarda desde Godot se borran los comentarios.
- Lo que sale de la **ficha de cada producto** (relación de mezcla, diluyente recomendado y su rango, tolerancia del endurecedor
  y rango de viscosidad en copa Ford 4) está en `data/productos/` (grupo «Mezcla y viscosidad»). Los rangos de viscosidad son
  de la copa **Ford 4** (decisión 9 de `docs/propuesta-fase-3d.md`): si en clase se usa otra copa, hay que revisarlos.
- El exponente de la piel de naranja por viscosidad alta está en `data/ajustes_pintura/por_defecto.tres`.
- Quién la usa: `rutina/` (los gestos), `core/gestor_sesion.gd` (la viscosidad, el depósito, qué niveles piden qué) y
  `evaluation/` (por el `EstadoRutina` que viaja con la práctica).

## Qué hay en la ficha

| Grupo | Qué fija |
|---|---|
| Agarre | Con qué fuerza se aprieta el agarre para coger y para soltar (con histéresis), a qué distancia, cuánto tarda en volver un objeto soltado y desde qué fuerza de gatillo se pulsan los pulsadores de la mesa |
| Puesto de preparación | Dónde está **respecto a la pared izquierda y al cartel** (distancia a la pared, desplazamiento a lo largo de ella), la tapa de la mesa, el gancho de la pistola (a 95 cm de altura, con la taza hacia arriba), el sitio reservado del filtro de aire, dónde está de pie el alumno, su alcance y el radio de la zona de juego (`docs/colocacion-cabina.md`) |
| Mesa y objetos | El sitio de cada objeto sobre la tapa (para quien tiene la pistola en la derecha; con la izquierda se espeja), el cuadro de la guía, el termómetro y el cronómetro (30 × 28 cm); medidas de latas y copa (los vasos medidores, en `vasos/`) |
| Vertido | A qué inclinación empieza a caer una lata llena y una vacía, cuánto caudal da al inclinar más, tolerancia de puntería y vibración |
| Mezcla y viscosidad | Coeficientes de la ley de la viscosidad (diluyente, endurecedor, temperatura), rango de la temperatura del taller (15–25 °C), base mínima, y cómo se estima la pintura que pide la pieza |
| Objetos | Medidas de los botes (lata de 1 l, lata de 0,5 l, botella), de la copa Ford 4 sobre trípode y del vaso de recogida; sitio del disolvente y del pulsador; textos de las etiquetas, de los botones y avisos de «Repetir con la misma mezcla» y de la lectura del vaso en el informe, y nombres cortos de los productos |
| Copa de viscosidad | Distancia a la que la mano tapa el orificio, dónde está y qué alto tiene el **cronómetro grande** (va solo: arranca al soltar la copa llena y se para al vaciarse), segundos de sus avisos, gotas, y si los 100 ml vuelven solos a la mezcla (`devolver_copa_sola`) |
| Rendimiento de la mesa | Cada cuánto se avisa de los cambios y se reescriben los textos (0,1 s) y cada cuánto se repite la vibración (no son valores de pintura) |
| Escritorio | Altura de la mano del ratón sobre la mesa (hasta 55 cm: llega a la boca del depósito de la pistola), grados por muesca de la rueda (5°) y de Ctrl + rueda (15°, gira lo que se lleva) |
| Ayuda visual de Fácil | Se colorean las líneas de la tanda que se echa (verdes al llegar, con la tolerancia del vaso); con el vaso graduado, volumen de mezcla sugerido; cuándo se da un componente por echado |
| Niveles | Qué niveles llevan ayuda visual (`["facil"]`) y en cuáles no restan nota los defectos de la rutina (`["facil"]`; en examen restan siempre) |
| Nivel legible | El tono oscuro del líquido de la rutina (sea cual sea el color del producto), el color del anillo de nivel (normal y de «lleno»), del borde de las bocas y de la zona del orificio iluminada, y su grosor |
| Rótulos de los vasos medidores | La letra (Barlow Condensed, la de los menús), el alto de los números de tanda (1,05 cm) y de la proporción (2,2 cm), las placas, el grosor y el largo de las líneas y de las rayas de diluyente, los huecos, la franja de lectura y los colores |
| Coger la pistola | Radio de agarre de la pistola (15 cm), giro al colgarla, bola de la mano (radio y colores), zona de agarre y su resalte, vibraciones, segundos del aviso, sitio y tamaño del cartel del gancho y dónde se pone la cámara sin gafas |
| Depósito de la pistola | Capacidad (600 ml), forma de la taza, dónde está su boca respecto a la boquilla y al agarre, tolerancia del vertido y qué es «casi vacío» (la **barra de nivel** de la pistola, con sus umbrales verde / amarillo / rojo, está en `data/ajustes_pistola/`) |
| Guía de la rutina | El orden de los pasos (el último, el trapo antiestático), el título y el texto de cada uno, y qué niveles llevan la guía completa (`facil`) o solo el título (`medio`) |
| Trapo antiestático | Su sitio en la tapa, a qué distancia limpia (6 cm), qué fracción de la cara de la pieza hay que cubrir (80 %), en cuántos puntos se mide (300) y el polvo que deja sin pasarlo (carga 0,3 que saca motas) |
| Textos | Los de la mesa (etiquetas, carteles, avisos de la copa, «Cartón nuevo») y los de los gestos de «Antes de pintar» |

## La viscosidad de la mezcla

```
viscosidad = viscosidad de la ficha
             × exp(−k_diluyente   × (diluyente − diluyente recomendado))
             × exp(−k_endurecedor × (fracción de endurecedor − la de la ficha))
             × exp(−k_temperatura × (temperatura − 20 °C))
```

Con la mezcla de la ficha a 20 °C sale exactamente la viscosidad de la ficha (error cero → ningún defecto). Esa viscosidad
**entra en el modelo de viscosidad que ya existía** (`paint/ajustes_pintura.gd`): descuelga antes con menos segundos de copa y,
con más segundos que el máximo de la ficha, sale más piel de naranja. No hay un modelo de pintura nuevo.

## Cómo probar un cambio

1. Edita `por_defecto.tres` y guarda.
2. `tools/check.sh` (comprueba la ficha entera: coherencia, tests de la lógica con estos valores).
3. En escritorio (`docs/como-ejecutar.md`): paso «Antes de pintar» → aparece la mesa. Con las gafas: lo de «Pruebas pendientes con
   gafas» (`docs/pruebas-pendientes-gafas.md`).

## Purgar, limpiar, probeta y motas (PR 3d-2)

| Grupo | Qué fija |
|---|---|
| Cubo y cartón de pruebas | Sitio y tamaño del cubo de purga; la ficha del cartón de pruebas (`carton_pruebas.tres`: una pieza plana de 40 × 30 cm que se pinta con paint/), su sitio, su altura, su color y el sitio de su pulsador «Cartón nuevo»; sitio del trapo |
| Purgar la pistola | `ml_purga` (residuo = e^(−ml ÷ ml_purga)), residuo con el que la purga es buena, factor si viene sin limpiar, distancia al cubo, vibración y aviso de Medio |
| Limpiar la pistola | Giro de la boquilla en el cubo (720°), y el trapo (radio, frotado mínimo, velocidad máxima) |
| Prueba de abanico (en el cartón) | Distancia y ángulo con los que cuenta, ml mínimos, probabilidad de boquilla sucia por nivel (Fácil 0 · Medio 0,25 · Difícil 0,25), asimetría 20–40 % y desde qué asimetría se anota «torcida» |
| Motas | Densidad máxima por dm², espesor de cada mota (µm) y rejilla de sitios (128 × 128, independiente de la resolución del mapa) |
| Escritorio | Grados por muesca de la rueda al girar la boquilla (30°) |

Los pesos de las motas (`penalizacion_defectos["mota"]` 0,2) y la agrupación por zona afectada (radio 3 cm, 1 por dm², al menos 2 motas) están en
`data/evaluacion/por_defecto.tres`. La tecla de coger la pistola en escritorio (G, contexto `"rutina"`) está en `data/controles/por_defecto.tres`.

## Los vasos medidores (`vasos/`, 25 nov 2026)

Uno por proporción **pintura : endurecedor** de las fichas (`vaso_2_1`, `vaso_3_1`, `vaso_4_1`, `vaso_5_1`) y uno graduado en ml (`vaso_graduado`) para los
productos sin endurecedor. En la mesa solo aparece el de la ficha del producto (`FichaVasoMedidor.para_producto`); sin proporción, o sin vaso para ella,
la mesa no se abre y dice por qué. Cada fichero lleva su forma, la unidad de tanda (`ml_por_tanda`, 100 ml), una regla de diluyente por tanda
(`reglas_diluyente_pct`, de 5 en 5 hasta lo que piden las fichas del vaso), la tolerancia de lectura (4 %, mínimo 4 ml) y la proporción que lleva impresa
(`rotulo_relacion`). Las alturas de las líneas salen del volumen con la forma real (`VasoMezcla.altura_de_ml`). Cómo se rotulan (letra, tamaños,
grosores, colores), en `por_defecto.tres`, «Rótulos de los vasos medidores»; el mínimo de legibilidad (0,75° a 78 cm), en `data/legibilidad/`.

| Vaso | Forma | Columnas de reglas | Separación entre rayas de 5 % en la tanda 1 |
|---|---|---|---|
| 2:1 (reglas hasta 40 %) | Ø 7,6 → 8,6 cm, 18,5 cm de alto (~0,95 l) | 2 | 1,6 mm |
| 3:1 (hasta 25 %) | Ø 7,6 → 8,6 cm, 14,5 cm (~0,75 l) | 1, como el dibujo | 1,4 mm |
| 4:1 (hasta 60 %) | Ø 8,6 → 9,6 cm, 17,5 cm (~1,14 l) | 3 | 1 mm |
| 5:1 (hasta 25 %) | Ø 7,6 → 8,6 cm, 16,5 cm (~0,85 l) | 2 (el 25 % de la tanda 4 cae justo en la línea de la 5) | 1,3 mm |
| Graduado (sin endurecedor) | Ø 9,4 → 12 cm, 13 cm (~1,15 l) | — (rayas cada 50 ml, número cada 100, hasta 700 ml) | — |

| Vaso | Tanda | Pintura (columna izquierda) | Endurecedor (columna derecha) | Diluyente (regla de esa tanda, justo encima de su línea de endurecedor) |
|---|---|---|---|---|
| 2:1 | 1 | 100 ml | 50 ml → línea a 150 ml | 7,5 ml por cada raya (5 %); hasta el 40 % (60 ml): raya más alta a 210 ml |
| 2:1 | 2 | 200 ml | 100 ml → línea a 300 ml | 15 ml por cada raya (5 %); hasta el 40 % (120 ml): raya más alta a 420 ml |
| 2:1 | 3 | 300 ml | 150 ml → línea a 450 ml | 22,5 ml por cada raya (5 %); hasta el 40 % (180 ml): raya más alta a 630 ml |
| 2:1 | 4 | 400 ml | 200 ml → línea a 600 ml | 30 ml por cada raya (5 %); hasta el 40 % (240 ml): raya más alta a 840 ml |
| 3:1 | 1 | 100 ml | 33,33 ml → línea a 133,33 ml | 6,67 ml por cada raya (5 %); hasta el 25 % (33,33 ml): raya más alta a 166,67 ml |
| 3:1 | 2 | 200 ml | 66,67 ml → línea a 266,67 ml | 13,33 ml por cada raya (5 %); hasta el 25 % (66,67 ml): raya más alta a 333,33 ml |
| 3:1 | 3 | 300 ml | 100 ml → línea a 400 ml | 20 ml por cada raya (5 %); hasta el 25 % (100 ml): raya más alta a 500 ml |
| 3:1 | 4 | 400 ml | 133,33 ml → línea a 533,33 ml | 26,67 ml por cada raya (5 %); hasta el 25 % (133,33 ml): raya más alta a 666,67 ml |
| 4:1 | 1 | 100 ml | 25 ml → línea a 125 ml | 6,25 ml por cada raya (5 %); hasta el 60 % (75 ml): raya más alta a 200 ml |
| 4:1 | 2 | 200 ml | 50 ml → línea a 250 ml | 12,5 ml por cada raya (5 %); hasta el 60 % (150 ml): raya más alta a 400 ml |
| 4:1 | 3 | 300 ml | 75 ml → línea a 375 ml | 18,75 ml por cada raya (5 %); hasta el 60 % (225 ml): raya más alta a 600 ml |
| 4:1 | 4 | 400 ml | 100 ml → línea a 500 ml | 25 ml por cada raya (5 %); hasta el 60 % (300 ml): raya más alta a 800 ml |
| 4:1 | 5 | 500 ml | 125 ml → línea a 625 ml | 31,25 ml por cada raya (5 %); hasta el 60 % (375 ml): raya más alta a 1000 ml |
| 5:1 | 1 | 100 ml | 20 ml → línea a 120 ml | 6 ml por cada raya (5 %); hasta el 25 % (30 ml): raya más alta a 150 ml |
| 5:1 | 2 | 200 ml | 40 ml → línea a 240 ml | 12 ml por cada raya (5 %); hasta el 25 % (60 ml): raya más alta a 300 ml |
| 5:1 | 3 | 300 ml | 60 ml → línea a 360 ml | 18 ml por cada raya (5 %); hasta el 25 % (90 ml): raya más alta a 450 ml |
| 5:1 | 4 | 400 ml | 80 ml → línea a 480 ml | 24 ml por cada raya (5 %); hasta el 25 % (120 ml): raya más alta a 600 ml |
| 5:1 | 5 | 500 ml | 100 ml → línea a 600 ml | 30 ml por cada raya (5 %); hasta el 25 % (150 ml): raya más alta a 750 ml |

Lo comprueban `tests/rutina/test_vasos_medidores.gd` (los datos frente al dibujo, que todas las fichas caben en la regla de su vaso, cada línea a la
altura de su volumen, que las reglas no se metan en la de la tanda siguiente, verter y leer el nivel, el vaso de cada ficha, la legibilidad, que nada
tape el nivel ni se pise, que lo que se lee quede de frente y la ayuda de Fácil) y `tests/rutina/test_misma_mezcla.gd`.

## Depósito de la pistola y guía (arreglos de la mezcla, 2.ª tanda)

El vaso ya no pasa solo al depósito: se vierte a mano en la boca de la taza (`capacidad_deposito_ml`, `radio_deposito_m`, `alto_deposito_m`). La boca está a
`boca_deposito_desde_boquilla_m` de la punta de la boquilla (con la pistola en la mano, de su telemetría) o a `boca_deposito_desde_agarre_m` de su agarre
(colgada); ambas se midieron en el modelo de la pistola (`assets/pistola/`): si se cambia el modelo, hay que volver a medirlas. La guía del cuadro está
en `guia_orden`, `guia_pasos`, `niveles_guia_completa` y `niveles_guia_titulo`.
