# data/rutina/ — la mesa de preparación (fase 3d)

Aquí está **todo lo técnico** de la rutina física de preparación (la mesa con los botes, el vaso de mezcla con escalas, la copa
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
| Mesa y objetos | El sitio de cada objeto sobre la tapa (para quien tiene la pistola en la derecha; con la izquierda se espeja), el cuadro de la guía, el termómetro y el cronómetro (30 × 28 cm); medidas de latas, vaso y copa |
| Vertido | A qué inclinación empieza a caer una lata llena y una vacía, cuánto caudal da al inclinar más, tolerancia de puntería y vibración |
| Mezcla y viscosidad | Coeficientes de la ley de la viscosidad (diluyente, endurecedor, temperatura), rango de la temperatura del taller (15–25 °C), base mínima, y cómo se estima la pintura que pide la pieza |
| Objetos | Medidas de los botes (lata de 1 l, lata de 0,5 l, botella), del vaso de mezcla (tronco de cono), de sus escalas (ml y escalera de relaciones 1:1–5:1 con su parte), de la copa Ford 4 sobre trípode y del vaso de recogida; sitio del disolvente y del pulsador; textos de las etiquetas y nombres cortos de los productos |
| Copa de viscosidad | Distancia a la que la mano tapa el orificio, dónde está y qué alto tiene el **cronómetro grande** (va solo: arranca al soltar la copa llena y se para al vaciarse), segundos de sus avisos, gotas, y si los 100 ml vuelven solos a la mezcla (`devolver_copa_sola`) |
| Rendimiento de la mesa | Cada cuánto se avisa de los cambios y se reescriben los textos (0,1 s) y cada cuánto se repite la vibración (no son valores de pintura) |
| Escritorio | Altura de la mano del ratón sobre la mesa (hasta 55 cm: llega a la boca del depósito de la pistola), grados por muesca de la rueda (5°) y de Ctrl + rueda (15°, gira lo que se lleva) |
| Ayuda visual de Fácil | Se ilumina el escalón del vaso con la relación de la ficha y su marca de diluyente; sin escalón, volumen de mezcla sugerido; tolerancia |
| Niveles | Qué niveles llevan ayuda visual (`["facil"]`) y en cuáles no restan nota los defectos de la rutina (`["facil"]`; en examen restan siempre) |
| Nivel legible | El tono oscuro del líquido de la rutina (sea cual sea el color del producto), el color del anillo de nivel (normal y de «lleno»), del borde de las bocas y de la zona del orificio iluminada, y su grosor |
| Escalera de relaciones | La parte (70 ml), las relaciones (1 a 5), la regla de diluyente (5 a 30 %, con número en 10 y 20), las marcas extra de las fichas (2 : 1 con el 33,3 %, 4 : 1 con el 50 %), el alto de la letra y cuánto se aparta una ficha de una marca para «encajar» en ella |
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

## Escalas del vaso medidor: la escalera (2.ª tanda, con la foto de un vaso Mafer)

El vaso es un tronco de cono **alto y estrecho** (5,4 cm de diámetro en el fondo, 7,2 en la boca, 24 de alto: 753 ml hasta el borde; se derrama a partir de 700).
Las marcas no se ponen a ojo: la altura de cada una sale del volumen (`VasoMezcla.altura_de_ml`). La **escalera** usa una parte fija (`escalera_parte_ml`, 70 ml):
relación n : 1 → base hasta **n partes**, endurecedor hasta **n + 1 partes**, y la regla de diluyente a la derecha (marcas de `escalera_porcentajes`, con número en
`escalera_rotulados`, más las `escalera_extras_*`). Con los valores de hoy:

| Relación | Base (1.ª línea) | Base + endurecedor (2.ª línea) | Diluyente 5 % … 30 % |
|---|---|---|---|
| 1 : 1 | 70 ml | 140 ml | 147 … 182 ml |
| 2 : 1 | 140 ml | 210 ml | 220,5 … 273 ml (y el 33,3 % = 280 ml: el 2 : 1 : 1 del esmalte) |
| 3 : 1 | 210 ml | 280 ml | 294 … 364 ml |
| 4 : 1 | 280 ml | 350 ml | 367,5 … 455 ml (y el 50 % = 525 ml: el wash primer) |
| 5 : 1 | 350 ml | 420 ml | 441 … 546 ml |

Lo comprueban `tests/rutina/test_mezcla.gd` (el volumen hasta cada línea y que base ÷ endurecedor dé n) y `tests/rutina/test_escalas_vaso.gd` (los
escalones, la regla de diluyente, las marcas extra, que el volumen hasta cada marca sea el del rótulo, qué escalón pide cada ficha y que las marcas de 5 % queden a ≥ 3,5 mm).
Si se cambia la forma del vaso o la parte, las marcas se mueven solas (la última marca tiene que caber: `validar()` lo comprueba).

## Depósito de la pistola y guía (arreglos de la mezcla, 2.ª tanda)

El vaso ya no pasa solo al depósito: se vierte a mano en la boca de la taza (`capacidad_deposito_ml`, `radio_deposito_m`, `alto_deposito_m`). La boca está a
`boca_deposito_desde_boquilla_m` de la punta de la boquilla (con la pistola en la mano, de su telemetría) o a `boca_deposito_desde_agarre_m` de su agarre
(colgada); ambas se midieron en el modelo de la pistola (`assets/pistola/`): si se cambia el modelo, hay que volver a medirlas. La guía del cuadro está
en `guia_orden`, `guia_pasos`, `niveles_guia_completa` y `niveles_guia_titulo`.
