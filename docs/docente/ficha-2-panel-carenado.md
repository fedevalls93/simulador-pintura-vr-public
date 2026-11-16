# Ficha de práctica 2 — Carenado: seguir la curva y dar varias manos

| | |
|---|---|
| **Nivel** | 2 de 3 (intermedio) |
| **Pieza** | *Panel curvo de carenado*: chapa de 70 × 50 cm con doble curvatura suave, abombada hacia el alumno |
| **Producto** | *Esmalte monocapa 2K*: 60 µm secas (tolerancia 51–76 µm) |
| **Zonas críticas** | Bordes (franja de 3 cm alrededor de la chapa) |
| **Modo** | 2–3 intentos en *aprendizaje* y 1 en *examen* |
| **Tiempo de PC por alumno** | 20–25 minutos |
| **Antes** | Haber superado la [ficha 1](ficha-1-panel-plano.md) |

## Objetivos

Al terminar, el alumno es capaz de:

1. **Seguir una superficie curva** con la pistola, manteniendo la distancia (10–15 cm) y
   el ángulo (±10°) también en los extremos.
2. **Construir el espesor en varias manos** hasta llegar a la especificación, sin descolgar.
3. Mantener la **uniformidad** del espesor en toda la pieza.
4. Explicar por qué la distancia y el ángulo cambian el espesor que llega a la pieza.

## La pieza en números

La chapa está curvada en las dos direcciones (radio de 1,2 m en horizontal y de 2 m en
vertical) y el centro es lo que más se acerca al alumno.

- Los extremos izquierdo y derecho están **unos 5 cm más atrás** que el centro, y la
  chapa allí está **girada unos 17°**.
- Si el alumno mueve la pistola en línea recta a 15 cm del centro, en los extremos llega a
  **unos 20 cm y 17° de inclinación**: fuera del ángulo máximo (10°) y en el límite de la
  distancia óptima.
- Por eso la pasada tiene que **ser curva**, como la pieza: el brazo dibuja un arco
  paralelo a la chapa y la muñeca gira para que la pistola siga perpendicular.

## Antes de empezar (profesor)

- Recuerda la diferencia entre **mano** (pasar por toda la pieza una vez, de arriba abajo)
  y **pasada** (cruzar la pieza de lado a lado una vez).
- Explica que en el taller entre mano y mano se respeta el **tiempo de oreo** que dice la
  ficha técnica del producto, y que el simulador **todavía no lo tiene en cuenta** (solo
  cambia el aspecto, de húmedo a seco). En el simulador las manos se pueden dar seguidas.

## Desarrollo

**Intento 1 — Aprendizaje. Una sola mano, mirando el ángulo.**
Pinta la pieza una sola vez, con pasadas horizontales siguiendo la curva. Fíjate en el
indicador de **ángulo**: tiene que seguir en verde al llegar a los extremos. Al terminar,
mira el mapa de espesor: ¿dónde ha llegado menos pintura?

**Intentos 2 y 3 — Aprendizaje. Hasta el espesor pedido.**

1. Primera mano completa, de arriba abajo, con pasadas horizontales curvas y 50 % de solape.
2. Segunda mano, igual. Si hace falta, una tercera.
3. Opcional: una mano **cruzada** (pasadas verticales). Para ello gira la pistola 90° sobre
   su eje para que el abanico quede tumbado, atravesado a la pasada.
4. **Terminar**. Compara el espesor medio con el pedido (51–76 µm).

> **Pista** (con los valores actuales del simulador, todavía provisionales): una mano a
> 12,5 cm y 0,43 m/s (boquilla de 1,4 mm) con un 50 % de solape deja unas **30 µm** secas de
> esmalte: **hacen falta 2 manos** para los 60 µm. Con la boquilla de serie (1,3 mm) la velocidad
> correcta es de 0,37 m/s (la que marca la bola azul). Si te paras un segundo a 15 cm, en ese
> punto aparece un descuelgue seguro.

**Intento 4 — Examen.** Lo mismo, sin ayudas en pantalla.

## Criterios de superación (intento de examen)

Propuesta: ajusta los números a tu criterio.

| # | Criterio | Para superar | Dónde se mira |
|---|---|---|---|
| 1 | Nota | **≥ 5 (apto)** y sin aviso *NOTA LIMITADA* | Pantalla de resultados |
| 2 | Espesor en tolerancia (51–76 µm) | ≥ 60 % de la pieza | Resultados: *En tolerancia* |
| 3 | Descuelgues | Ninguno | Resultados (consejos) o `.csv`: *defecto* |
| 4 | Ángulo | Medio ≤ 10° y ≥ 80 % del tiempo con ángulo correcto | Resultados: *Ángulo medio*; `.csv`: *técnica* → *tiempo con ángulo correcto* |
| 5 | Distancia constante | Variación ≤ ± 2,5 cm | Resultados: el ± de *Distancia media* |
| 6 | Bordes sin cubrir | ≤ 5 % | `.csv`: *zona Bordes (crítica)* → *sin cubrir* |
| 7 | Gatillo encima de la pieza | Como mucho 2 veces | Resultados: *Gatillo en pieza* |

**Para "bien":** nota ≥ 7 y uniformidad ≥ 60 % (barra *Uniformidad* de la pantalla de resultados).

**Sobre el solape:** al pasar de una mano a la siguiente, el simulador compara la última
pasada de una mano con la primera de la otra, y ese par sale con un solape fuera de rango.
Es normal que el solape medio baje un poco en esta práctica; no lo uses como criterio. En
el `.csv`, las líneas *pasada 1, 2, 3…* dicen el solape de cada una.

## Registro de intentos (lo rellena el alumno)

| Intento | Modo | Manos | Nota | Espesor medio | En tolerancia | Ángulo medio | Distancia (±) | ¿Qué cambio en el siguiente? |
|---|---|---|---|---|---|---|---|---|
| 1 | | | | | | | | |
| 2 | | | | | | | | |
| 3 | | | | | | | | |
| 4 | | | | | | | | |

## Preguntas de reflexión

1. Si mueves la pistola en línea recta delante del carenado, ¿a qué distancia y con qué
   ángulo llegas a los extremos? ¿Qué se veía en el mapa de espesor en los laterales?
2. Al pasar de 15 a 20 cm, el abanico se abre y la misma pintura se reparte en más
   superficie. Calcula cuánto baja el espesor (pista: el área del abanico crece con el
   cuadrado de la distancia). ¿Qué influye más en el espesor, 5 cm de distancia o 17° de ángulo?
3. El esmalte tiene un 55 % de sólidos. ¿Cuántas micras **húmedas** hay que aplicar para
   tener 60 µm **secas**? ¿Por qué se aplica en varias manos y no en una sola muy cargada?
4. ¿Qué es el **tiempo de oreo** entre manos? ¿Qué pasa en la realidad si no se respeta?
   ¿Cómo trabajarías en el taller lo que aquí has hecho de seguido?
5. ¿En qué se diferencia un **descuelgue** de un **exceso de espesor**? ¿Cuál es más grave
   en una capa de acabado y por qué?
6. Compara tu eficiencia con la de la ficha 1. ¿Ha cambiado? ¿Por qué?

## Notas para el profesor: errores típicos y cómo se ven

| Error | Cómo se ve en el resultado |
|---|---|
| Pasada recta, sin seguir la curva | Laterales más finos (azules); ángulo medio alto; en la gráfica de distancia, la línea sube al final de cada pasada. |
| Se acerca para "llegar antes" al espesor | Descuelgues en el centro; distancia media por debajo de 15 cm. |
| Repasa zonas sueltas en vez de dar manos completas | Manchas rojas; "3 pasadas sobre la misma zona"; uniformidad baja. |
| Se queda corto de manos | Espesor medio por debajo de 50 µm; consejo "la capa ha quedado fina". |
| Pierde los bordes al dar la vuelta a la curva | Bordes azules; aviso *NOTA LIMITADA*. |

## Relación con tu programación

Módulo, resultados de aprendizaje y criterios de evaluación: complétalo según tu programación didáctica.
