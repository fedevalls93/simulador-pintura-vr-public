# Ficha de práctica 1 — Panel plano: la pasada correcta

| | |
|---|---|
| **Nivel** | 1 de 3 (iniciación) |
| **Pieza** | *Panel plano de calibración*: chapa plana de 60 × 40 cm |
| **Producto** | *Imprimación epoxi 2K*: 20 µm secas (tolerancia 15–23 µm) |
| **Zonas críticas** | Bordes (franja de 3 cm alrededor de la chapa) |
| **Modo** | 2–3 intentos en *aprendizaje* y 1 en *examen* |
| **Tiempo de PC por alumno** | 15–20 minutos |
| **Antes** | Haber leído la [guía rápida del alumno](guia-rapida-alumno.md) |

## Objetivos

Al terminar, el alumno es capaz de:

1. Mantener la pistola a **15–20 cm** de la pieza y **perpendicular** (±10°) durante toda la pasada.
2. Mover la pistola a **velocidad constante**, la que marca la bola azul (con el equipo de serie y la
   imprimación epoxi, unos 0,59 m/s).
3. **Solapar** cada pasada con la anterior en torno al **50 %**.
4. Apretar y soltar el gatillo **siempre fuera** de la pieza.
5. Aplicar **una mano** de imprimación dentro de la tolerancia, **bordes incluidos**.
6. Leer su **mapa de espesor** y relacionar cada defecto con su causa.

## Antes de empezar (profesor)

- Con el grupo delante del panel del profesor, haz (o que haga un alumno aventajado) dos
  intentos rápidos: uno correcto y otro con errores a propósito (apretar el gatillo encima
  de la pieza, acercarse a 10 cm, pararse un segundo). Comparad los dos mapas de espesor.
- Explica el semáforo de los indicadores: verde = bien, ámbar = aceptable, rojo = mal.

## Desarrollo

**Intento 1 — Aprendizaje. Encontrar la distancia y la velocidad.**
Pinta todo el panel con pasadas horizontales, sin preocuparte todavía por el espesor.
Mira los indicadores del panel y busca que **distancia** y **velocidad** se mantengan en
verde de principio a fin de cada pasada.

**Intentos 2 y 3 — Aprendizaje. El panel completo.**

1. Colócate centrado delante del panel, con la pieza a la altura del pecho.
2. Primera pasada **arriba**, con la mitad del abanico por encima del borde superior.
3. Pasadas horizontales de lado a lado, empezando y acabando **fuera** de la chapa.
4. Baja cada pasada la mitad del abanico (50 % de solape): apunta el centro de la nueva
   pasada al borde inferior de la anterior.
5. Última pasada con la mitad del abanico por debajo del borde inferior. **Terminar**.
6. Lee los 3 consejos y el mapa de espesor. Apunta en el registro qué vas a cambiar.

> **Pista** (con los valores actuales del simulador, todavía provisionales): con la pistola de serie
> (boquilla de 1,3 mm, 2 bar), a 17,5 cm y con un 50 % de solape, **0,59 m/s** deja las **20 µm** del
> objetivo en una mano. Más despacio se carga la capa; más deprisa queda fina. La bola azul va a
> esa velocidad (y cambia si cambias el equipo).

**Intento 4 — Examen.** Lo mismo, sin ayudas en pantalla.

## Criterios de superación (intento de examen)

Propuesta: ajusta los números a tu criterio.

| # | Criterio | Para superar | Dónde se mira |
|---|---|---|---|
| 1 | Nota | **≥ 5 (apto)** y sin aviso *NOTA LIMITADA* | Pantalla de resultados |
| 2 | Espesor en tolerancia (15–23 µm) | ≥ 70 % de la pieza | Resultados: *En tolerancia* |
| 3 | Bordes sin cubrir | ≤ 5 % | Informe `.csv`: *zona Bordes (crítica)* → *sin cubrir* |
| 4 | Descuelgues | Ninguno | Resultados (consejos) o `.csv`: *defecto* |
| 5 | Distancia media | 15–20 cm (en verde) | Resultados: *Distancia media* |
| 6 | Velocidad media | dentro de la ventana de la velocidad correcta (en verde) | Resultados: *Velocidad media* («buena 0,59 m/s») |
| 7 | Ángulo medio | ≤ 10° | Resultados: *Ángulo medio* |
| 8 | Gatillo encima de la pieza | 0 veces (como mucho 2) | Resultados: *Gatillo en pieza* |

**Para "bien":** nota ≥ 7 y solape medio entre 35 % y 65 % (`.csv`: *técnica* → *solape medio*).

## Registro de intentos (lo rellena el alumno)

| Intento | Modo | Nota | En tolerancia | Distancia media | Velocidad media | Gatillo en pieza | ¿Qué cambio en el siguiente? |
|---|---|---|---|---|---|---|---|
| 1 | | | | | | | |
| 2 | | | | | | | |
| 3 | | | | | | | |
| 4 | | | | | | | |

## Preguntas de reflexión

1. ¿Por qué hay que apretar el gatillo **fuera** de la pieza y soltarlo también fuera? Si lo
   hiciste encima alguna vez, ¿qué se ve en el mapa de espesor en ese punto?
2. Si te alejas de 15 a 25 cm, ¿qué pasa con el espesor y con la eficiencia? ¿Adónde va la
   pintura que no llega a la pieza? ¿Cómo sería esa capa en la realidad?
3. La imprimación tiene un 59 % de sólidos en volumen (hoja técnica). ¿Cuántas micras **húmedas** hay que
   aplicar para tener 20 µm **secas**? ¿Por qué la especificación se da en seco?
4. ¿Qué diferencia hay entre *en tolerancia* y *uniformidad*? ¿Puede una pieza tener mucha
   superficie en tolerancia y poca uniformidad?
5. ¿Qué apartado de la nota te ha costado más puntos? ¿Qué cambiaste del intento 2 al 3 y
   qué efecto tuvo?
6. En un avión, ¿qué problemas puede dar una imprimación por debajo de 15 µm? ¿Y por
   encima de 23 µm? Búscalo en la ficha técnica de una imprimación epoxi aeronáutica.

## Notas para el profesor: errores típicos y cómo se ven

| Error | Cómo se ve en el resultado |
|---|---|
| Gira la muñeca en vez de mover el brazo | Gráfica de distancia en forma de "U" en cada pasada; distancia media con mucha variación (±); laterales finos (azules). |
| Aprieta o suelta el gatillo encima | *Gatillo en pieza* mayor que 0; manchas en los extremos de las pasadas. |
| Pasadas lentas o se para | Zonas rojas; descuelgue con causa "te paraste … s a … cm". |
| Solape escaso | Franjas azules horizontales entre pasadas; defecto "hueco entre pasadas". |
| Solape excesivo o repasa | Zonas rojas; "3 pasadas sobre la misma zona". |
| No cubre arriba y abajo | Bordes azules; aviso *NOTA LIMITADA* (nota máxima 4,5). |
| Lleva la pistola girada 90° | Franja estrecha, solape bajo y huecos. |

## Relación con tu programación

Módulo, resultados de aprendizaje y criterios de evaluación: complétalo según tu programación didáctica.
