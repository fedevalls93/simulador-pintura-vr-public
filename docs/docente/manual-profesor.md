# Manual del profesor

Cómo usar el simulador de pintura en clase: preparar una práctica, llevar el registro de
los alumnos, leer la nota y el informe, usar el panel del profesor y cambiar los valores
técnicos sin tocar el código.

> **Antes de nada.** Casi todos los valores técnicos (espesores, distancias, pesos de la
> nota…) son **provisionales** hasta que los revises en
> [valores-pendientes-validar.md](valores-pendientes-validar.md). Mientras tanto, usa la
> nota del simulador como **dato orientativo** (evaluación formativa), no como nota oficial.
> Además, el simulador solo se ha probado sin gafas: lo que haya que comprobar con ellas
> está en [../pruebas-pendientes-gafas.md](../pruebas-pendientes-gafas.md).

---

## Índice

1. [Qué hace el simulador y qué no](#1-qué-hace-el-simulador-y-qué-no)
2. [Preparar una práctica](#2-preparar-una-práctica)
3. [Desarrollo de una práctica, pantalla a pantalla](#3-desarrollo-de-una-práctica-pantalla-a-pantalla)
4. [Gestionar a los alumnos](#4-gestionar-a-los-alumnos)
5. [El panel del profesor](#5-el-panel-del-profesor)
6. [Leer el resultado, la nota y el informe](#6-leer-el-resultado-la-nota-y-el-informe)
7. [Cambiar valores técnicos en `data/` sin tocar el código](#7-cambiar-valores-técnicos-en-data-sin-tocar-el-código)
8. [Problemas frecuentes](#8-problemas-frecuentes)
9. [Lo que todavía no hace](#9-lo-que-todavía-no-hace)

---

## 1. Qué hace el simulador y qué no

- El alumno pinta una pieza en una cabina virtual con una pistola HVLP de gravedad. Al
  terminar, el simulador **mide** lo que ha hecho y le pone una nota de 0 a 10.
- Todo sale del **mapa de espesor**: el simulador sabe cuántas micras de pintura hay en
  cada punto de la pieza (en cuadraditos de unos 2,5 mm para evaluar). Lo que se ve, los
  defectos y la nota salen de ahí.
- Además graba la **técnica**: distancia, velocidad, ángulo, solape entre pasadas y dónde
  se aprieta y se suelta el gatillo.
- **No** sustituye a la práctica con pistola real: no hay viscosidad ni mezcla de
  componentes. Sí hay **preparación del equipo** (boquilla, presión de aire y abanico, con
  sus efectos en la pintura) y **manos** con su tiempo de oreo. Sirve para entrenar y medir
  la **técnica de aplicación**.
- En el PC trabaja **un alumno a la vez**. La segunda gafa, con el simulador instalado
  dentro (APK), sirve para practicar sin PC (ver [apartado 4.6](#46-la-segunda-gafa-apk)).

## 2. Preparar una práctica

### 2.1 Elegir qué van a hacer

Hay tres fichas de práctica, de menos a más difícil:

| Ficha | Pieza | Producto | Qué se trabaja |
|---|---|---|---|
| [1](ficha-1-panel-plano.md) | Panel plano de calibración (60 × 40 cm) | Imprimación epoxi 2K, 20 µm | Distancia, velocidad, ángulo, solape y gatillo fuera de la pieza. |
| [2](ficha-2-panel-carenado.md) | Panel curvo de carenado (70 × 50 cm) | Esmalte monocapa 2K, 60 µm | Seguir una superficie curva y dar varias manos sin descolgar. |
| [3](ficha-3-panel-remachado.md) | Panel con pestañas, nervio y remaches (45 × 50 cm) | Imprimación epoxi 2K, 20 µm | Orden de pintado y zonas críticas: bordes, pestañas, nervio y remaches. |

Cada ficha trae objetivos, criterios de superación y preguntas de reflexión. La
[guía rápida del alumno](guia-rapida-alumno.md) cabe en una página: conviene imprimirla y
dejarla junto al PC.

### 2.2 Elegir el modo

Al empezar cada intento se elige un modo. **La nota se calcula igual en los dos**; solo
cambian las ayudas.

| | Aprendizaje | Examen |
|---|---|---|
| Zonas críticas marcadas en color en la pieza | Sí (rellenas en la cuenta atrás, solo el contorno al pintar) | No |
| Distancia, velocidad y ángulo en directo en el panel del alumno | Sí, con semáforo | No |
| Cono de pulverización visible | Sí (el joystick lo apaga y lo enciende) | No, y no se puede encender |
| Guías del tutorial sobre la pieza (anillo de distancia, línea de la siguiente pasada) | Sí (se pueden quitar en `data/tutorial/`) | No |
| Sin gafas: distancia, ángulo y velocidad en el texto de la pantalla | Sí | No |
| El modo queda en el historial y en los ficheros del informe | Sí | Sí |

En examen el alumno **no puede volver a encender ninguna ayuda**: ni el cono con el
joystick (o la tecla C sin gafas), ni las medidas en pantalla. Al volver al menú o a los
resultados las ayudas vuelven a estar disponibles.

Además del aprendizaje y el examen está el **tutorial para principiantes** (botón
**Tutorial** en la pantalla del nombre): cuatro pasos guiados que se superan uno a uno.
Ver [../tutorial.md](../tutorial.md).

Propuesta de uso: 2–3 intentos en aprendizaje y uno final en examen.

### 2.2 bis Niveles de dificultad: fácil, medio y difícil

En el mismo paso que el modo se elige el **nivel de dificultad**. El nivel **no cambia la
pintura** (se deposita y descuelga igual); cambia **con qué tolerancias se juzga**: lo que
es "correcto" en distancia, velocidad, ángulo, solape y espesor, y cuánto restan los
defectos y los descuelgues con caída. Sale en la pantalla de resultados, en el historial y en el informe
(`dificultad`).

| | Fácil | Medio | Difícil |
|---|---|---|---|
| Distancia óptima / aceptable | 8–17 / 6–23 cm | 10–15 / 8–20 cm | 10–15 / 9–18 cm |
| Velocidad óptima | velocidad correcta ± 45 % | velocidad correcta ± 44 % | velocidad correcta ± 20 % |
| Ángulo máximo | 15° | 14,5° | 7° |
| Solape: margen por debajo / por encima del 50 % | 25 / 30 puntos | 25 / 30 puntos | 10 / 12 puntos |
| Tolerancia de espesor | 2 × la de la ficha | 1,77 × la de la ficha | la de la ficha (taller real) |
| Lo que resta la falta de uniformidad | × 0,4 | × 0,401 | × 1 |
| Lo que restan defectos y descuelgues con caída | × 0,6 | × 0,6 | × 1,4 |
| Mancha mínima que cuenta como defecto | 4 cm² | 4 cm² | 1 cm² |
| Descuelgue con caída más corto que cuenta | 10 mm | 10 mm | 3 mm |

Todos son provisionales (**PENDIENTE VALIDAR**) y están en `data/dificultad/facil.tres`,
`medio.tres` y `dificil.tres`. Propuesta: fácil para el primer día, medio para el curso y
difícil para el examen final. **El menú empieza en Fácil** y **el tutorial se evalúa siempre con
Fácil**, elijan lo que elijan (`dificultad_por_defecto` y `dificultad_tutorial` en
`data/sesion/por_defecto.tres`).

**La velocidad óptima no es un número fijo.** Es la **velocidad correcta** de esa práctica ± un
porcentaje del nivel. La velocidad correcta es la que, con el equipo que lleva el alumno
(producto, boquilla, caudal, abanico y presión), deposita el espesor objetivo del producto en una
mano. Con la pistola de serie sale entre 0,30 y 0,60 m/s según el producto (el esmalte de dos
manos, 0,37 m/s; la imprimación epoxi, 0,60 m/s). Si el alumno cambia la boquilla, el caudal, el
abanico o la presión (menú de mano o paso *Equipo*), se recalcula al momento: la bola guía del
tutorial y de las ayudas, la ventana de la nota, los textos de ayuda y el informe usan la misma.
En el panel del alumno se ve como «buena 0,37 m/s» y en el informe, en la técnica
(«velocidad correcta con este equipo»). Detalle: [evaluación](../evaluacion.md).

**Cómo puntúa cada nivel a quien sigue la guía y a un principiante** (prácticas simuladas con el
motor de pintura, `tests/calibracion/test_practicas_guiadas.gd`, con la nota revisada en la Fase 2):
quien sigue la bola guía y las líneas (buena técnica) saca **8,3–9,7 en Fácil, 7,9–9,5 en Medio y
6,0–7,9 en Difícil** (con 15–20 cm: 9,1–9,7 · 8,3–9,6 · 7,3–8,8); un principiante decente que no las sigue
(práctica razonable) saca de media **5,5–5,9 en Fácil y 5,0–5,5 en Medio** (con 15–20 cm: 7,2–7,5 y 5,2–5,8; en Difícil 1–2 con 10–15 cm). Medio se suavizó el 15 nov 2026 para que el principiante no baje de 5. Las
prácticas del principiante que dejan un borde con falta de cubrición se quedan en 4,5 (tope por zona crítica).
Una mano perfecta con la epoxi saca 9,9; demasiado rápida, 5,6; demasiado cerca y parándose 1,5 s,
2,3; demasiado lejos, 4,8 (`tests/calibracion/test_casos_nota.gd`). Son simulaciones con
imperfecciones inventadas por Claude: sirven para comparar niveles, no sustituyen tu criterio con
alumnos reales.

### 2.2 ter Tipo de mano: normal o capa fina

En el paso **Equipo**, debajo del color, se elige la **MANO**:

- **Normal:** la mano de siempre. Se evalúa contra el espesor de la pieza (o del producto) y el
  producto se da en las manos de su hoja técnica (la epoxi, una; el esmalte, dos).
- **Capa fina** (mano de niebla o capa abierta): **una mano ligera** con su propio objetivo, más bajo
  (epoxi 8 µm, de 6 a 10; esmalte 12; barniz 15; base 4; aparejo 12). Se evalúa **contra ese
  objetivo**, la bola guía va más deprisa (hay que poner menos pintura) y la nota sale con «· CAPA
  FINA». El wash primer no se da en capa fina (ya es una mano fina) y su botón sale apagado.

Una mano normal no se evalúa como capa fina ni al revés: si el alumno elige una y da la otra, el
espesor queda fuera de tolerancia (resta en *espesor*) y el informe lo avisa («El espesor medio
(20 µm) es el de una mano normal, no el de una capa fina (6–10 µm)»). El tipo de mano sale en la
pantalla de resultados, en el informe (`tipo_mano`) y en el historial. El tutorial es siempre de
mano normal. El descuelgue **no** cambia con el tipo de mano (es física: una capa fina descuelga
igual si se carga). Los objetivos son estimados (**PENDIENTE VALIDAR**, `capa_fina_*` en
`data/productos/`).

### 2.2 quater Húmedo, seco y lo que se ve

- **Húmedo y seco.** La pistola deja película **húmeda**; durante el **oreo** de cada producto
  (`tiempo_oreo_s`: epoxi 10 min, barniz 3 min, esmalte 15 min…) se evapora el disolvente y queda la
  **seca** = húmeda × sólidos en volumen. En la pieza se ve: recién pintado brilla y el relieve es
  más marcado; al orear pierde el brillo húmedo y el relieve baja. **La nota usa el seco**; el
  **descuelgue**, el húmedo (es la película que todavía puede caer). El informe da los dos.
- **Transparencia (poder cubriente).** Una capa fina **deja ver el fondo**: el aluminio o la capa
  anterior del sistema (bajo el barniz se ve la base azul; bajo el aparejo, la epoxi; bajo la base, el
  aparejo). Cada producto tapa del todo con un espesor seco (`espesor_cubricion_total_um`) y el
  barniz no tapa nunca (es transparente). El informe dice el **% de la pieza que aún deja ver el
  fondo**. Es solo mezcla de color: en las Pico no cuesta nada.

### 2.2 quinquies Sistemas de pintado (varias capas)

En el paso **Pintura** del asistente de la práctica el alumno elige el **sistema**: *Monocapa* (una sola capa:
anclaje, imprimación epoxi, aparejo o esmalte, que elige en el paso **Producto**), *Bicapa*, *Tricapa* o *Sistema
aeronáutico completo* (cuatricapa), y el **color de cada capa** que lo lleva (regla de contraste: ver
`docs/menus.md`). Un sistema es una lista **ordenada** de capas que se pintan una encima de otra. Los sistemas de varias
capas que hay (`data/sistemas/`) son estos cuatro, y **el de 2 capas (Monocapa: imprimación + esmalte) no se ofrece**
por ahora (la «Monocapa» del asistente es `capa_unica`, una sola capa):

| Sistema | Capas (de abajo arriba) | Espesor total |
|---|---|---|
| Monocapa | imprimación epoxi (1 mano, 20 µm) → esmalte monocapa (2 manos, 60 µm) | 80 µm (66–99) |
| Bicapa | base de color (2 manos, 17,5 µm) → barniz 2K (2 manos, 55 µm) | 72,5 µm (65–80) |
| Tricapa | base de color → capa intermedia perlada (2 manos, 15 µm) → barniz 2K | 87,5 µm (77–98) |
| Aeronáutico completo | anclaje / wash primer (1 mano, 8 µm) → imprimación epoxi → aparejo 2K (2 manos, 57 µm) → acabado de poliuretano | 145 µm (110–185) |

Cada capa tiene su **producto**, sus **manos** y su **espesor seco objetivo y tolerancia**. Cuánto hay que
dejar secar es **del producto** (su ventana de repintado, más abajo). Los valores de partida son los de la
hoja técnica de cada producto; todos llevan la marca **PENDIENTE VALIDAR (Fede)**.

**Qué pintura le sale al alumno con cada pieza:** solo los sistemas cuyas capas tienen algún producto que la pieza
admita (`productos_permitidos`), y en el paso **Producto**, el que **pide la pieza** dice «Lo pide la pieza». La tabla
pieza → pintura la fija un test (`tests/piezas/test_piezas_sistemas.gd`). El **modo** y la **dificultad** se eligen
en el paso **Dificultad**.

**Cómo se pinta (capa a capa):**

1. Al empezar sale la pantalla **entre capas**: las capas del sistema y **Dejar secar**. El alumno **elige la
   capa** que va a pintar (en aprendizaje viene marcada «LA SIGUIENTE»; en examen, no).
2. Pinta la capa como una práctica normal (cuenta atrás, pintar). Arriba, y en el **menú de mano**, se lee
   la capa y la mano: «Capa 1 de 2 · Base bicapa (color) · mano 1 de 2».
3. Al acabar una mano, **Dejar secar** (en el panel o en el menú de mano) y elige cuánto (abajo). La
   siguiente pintura que llega a la pieza es la mano 2.
4. **Terminar capa**: se evalúa esa capa (con su espesor) y se vuelve a la pantalla entre capas, donde se
   deja secar la capa antes de pintar encima.
5. Al terminar la última capa (o con **Terminar y evaluar**, si se deja alguna sin aplicar) se evalúa el
   sistema entero y salen los **resultados del sistema**.

**Dejar secar: no hay esperas reales.** No hay ningún reloj de espera en ningún modo. Al terminar una mano o
una capa, el alumno abre **Dejar secar** y elige el tiempo de una **lista fija** (`data/secado/`: 5 min, 10,
15, 30, 1 h, 2 h, 5 h, 8 h, 24 h y 7 días): en las gafas se elige con el rayo o con el joystick, sin teclear
números. Al confirmar, el tiempo **salta de golpe**: la pintura de la pieza seca lo que toca (pasa de húmeda a
seca, deja de brillar húmeda y deja de poder descolgar) y la práctica sigue. Se puede dejar secar varias veces
seguidas (se suma). También con un **producto suelto** (entre manos), aunque ahí no se evalúa la ventana: solo
seca la pintura.

**La ventana de repintado de cada producto** (`data/productos/`, con su fuente):

| Producto | Entre manos (mínimo = oreo) | Antes de pintar encima | Máximo de repintado |
|---|---|---|---|
| Anclaje (wash primer) | 5 min | 30 min | sin máximo |
| Imprimación epoxi | 10 min | 5 h | **48 h** (hoja técnica) |
| Aparejo 2K | 15 min | 2 h | **24 h** (hoja técnica) |
| Base de color / intermedia perlada | 5 min | 15 min | sin máximo |
| Barniz 2K | 3 min | 3 min | sin máximo |
| Esmalte de poliuretano | 15 min | 15 min | sin máximo |

Entre manos, la ventana va del oreo al máximo de repintado; antes de pintar la capa siguiente, del mínimo de
repintado al máximo. Sin máximo, solo se mira el mínimo.

**Lo que se detecta como error (con su causa y sus números en el informe):**

| Error | Ejemplo de lo que dice el informe |
|---|---|
| Capa fuera de orden | «Aplicaste «Barniz 2K» antes que «Base bicapa (color)» (capa 1 de 2, que va debajo): la base da el color y el barniz la protege…» |
| Secado corto (menos del mínimo) | ««Aparejo 2K» sobre «Imprimación epoxi 2K»: dejaste secar 10 min; la ficha de «Imprimación epoxi 2K» pide entre 5 h y 48 h: disolvente atrapado: riesgo de levantado, hervido y descuelgue.» |
| Secado largo (más del máximo) | ««Aparejo 2K» sobre «Imprimación epoxi 2K»: dejaste secar 7 días; la ficha… pide entre 5 h y 48 h: mala adherencia: pasado el máximo de repintado hay que lijar…» |
| Capa sin aplicar | «No aplicaste «Barniz 2K» (capa 2 de 2): …» |
| Manos de menos | «Terminaste «Barniz 2K» con 1 mano de 2.» (aviso: el espesor ya lo cuenta) |

Dentro de la ventana no pasa nada. Las causas están en `data/evaluacion_sistemas/` (`causa_secado_corto`,
`causa_secado_largo`). En **Fácil** los errores de orden y de secado **solo avisan** (salen en el informe, no
restan); en **Medio** restan la mitad y en **Difícil**, entero (`factor_penalizacion_orden_tiempos` en
`data/dificultad/`). Además, una mano sobre la anterior aún húmeda descuelga de verdad (la física de la Fase 2).

**La ayuda que ve el alumno al dejar secar** (`data/secado/`, `ayuda_por_dificultad` y `ayuda_examen`):

| Nivel | Qué ve |
|---|---|
| Fácil | La **ventana recomendada**: «Recomendado: deja secar entre 5 h y 48 h (antes de pintar encima de «Imprimación epoxi 2K»).» |
| Medio | Un botón **Hoja técnica** con el espesor, las manos, el oreo y la ventana de repintado del producto. No se le dice qué opción elegir: tiene que leerla. |
| Difícil | Nada. |
| Examen (cualquier nivel) | Nada. |

**La nota del sistema** (`data/evaluacion_sistemas/por_defecto.tres`):

- **Capas (70 %):** la media (ponderada por el peso de cada capa) de la nota normal de cada capa, cada una
  contra **su** espesor. Una capa sin aplicar tiene un 0.
- **Conjunto (30 %):** el **espesor total** (la suma del espesor seco de todas las capas en cada punto de la
  pieza) frente al del sistema: 70 % la superficie con el total en tolerancia y 30 % su uniformidad.
- **Menos los errores de orden y de secado:** orden 1,5 puntos, secado fuera de la ventana antes de la capa
  siguiente 1, entre manos 0,5, capa sin aplicar 2 (en Difícil; × 0,5 en Medio; 0 en Fácil).

Resultados: nota global, cada capa (nota, espesor medio, tolerancia, manos dadas), el conjunto y los errores.
Con **Ver** se pinta sobre la pieza el **mapa de calor de cada capa**; con **Espesor**, el del conjunto.
Informes: cada capa tiene su informe normal y el sistema, el suyo (`sistema_<sistema>_<pieza>_<fecha>.json /
.csv / .png` y un PNG por capa) en la carpeta del alumno, con lo dejado secar cada vez. El historial guarda una
línea por sistema (con el total dejado secar).

**Cómo ajustar las ventanas y la lista de tiempos.** Lo más fácil es el **editor de fichas** (apartado 7.5):
pestaña **Productos** → cada producto tiene «Oreo entre manos (mínimo)», «Repintado: tiempo mínimo antes de pintar
encima» y «Repintado: tiempo máximo (0 = sin máximo)», en horas; pestaña **Secado** → la lista de tiempos y la
ayuda de cada nivel. Si prefieres los ficheros: `tiempo_oreo_s`, `tiempo_repintado_min_s` y
`tiempo_repintado_max_s` (en segundos) en `data/productos/<producto>.tres`, y `tiempos_s` y
`ayuda_por_dificultad` en `data/secado/por_defecto.tres`.

### 2.3 Cuánto dura

Con los valores actuales, pintar el panel plano entero lleva **menos de un minuto**. Con
los menús y la lectura de resultados, cada intento ocupa unos **3–5 minutos**. Un alumno
que hace 3 intentos de aprendizaje y uno de examen necesita unos **15–20 minutos** de PC.

Como solo pinta uno a la vez, organiza la sesión en rotación: mientras uno pinta, el
resto puede mirar el panel del profesor (aprenden mucho viendo los errores de otros),
contestar las preguntas de reflexión de la ficha o practicar con la segunda gafa.

### 2.4 Antes de que llegue el grupo

1. **Gafas cargadas** y espuma facial limpia (límpiala también entre alumnos).
2. **Cable USB-C de datos** conectado a un puerto USB 3 del PC (el azul o marcado "SS").
3. En el PC, abre **PICO Business Streaming**; en las gafas, **Business Streaming** →
   conexión **USB**. Debe verse SteamVR dentro de las gafas.
4. Abre **SimuladorPinturaVR.exe** (acceso directo del Escritorio). Detalle y solución de
   problemas en [../instalacion-pc.md](../instalacion-pc.md).
5. Comprueba que aparece la **ventana del profesor** en el monitor del PC. Si no la ves,
   pulsa **F2** con la ventana del simulador seleccionada.
6. Deja libre el espacio alrededor del alumno (como mínimo, lo que alcanzan sus brazos
   estirados) y revisa el **límite de seguridad** de las gafas.

## 3. Desarrollo de una práctica, pantalla a pantalla

Con las gafas puestas, el alumno ve la cabina, la pieza en un caballete delante y un
**panel de menú a su izquierda**. Los menús se manejan **desde dentro de las gafas**:
se apunta con el mando (sale un rayo amarillo) y se pulsa con el gatillo. Desde el PC solo
se puede cancelar el intento (ver [apartado 5](#5-el-panel-del-profesor)).

Las capturas de cada pantalla están en [../capturas/](../capturas/) (son del modo
escritorio, pero las pantallas son las mismas).

| Paso | Pantalla | Qué se hace |
|---|---|---|
| 1–3 | **Asistente de la práctica** ([nombre](../capturas/menu-1-alumno.png), [pieza](../capturas/menu-2-pieza.png), [pintura](../capturas/menu-3-pintura.png)) | Una decisión por pantalla, con **Siguiente** (amarillo) y **‹ Atrás**: **Nombre** (tocar uno de la lista, en orden alfabético, o «Nombre nuevo» con el teclado; **mantener pulsado** un nombre pregunta si borrarlo solo de la lista o con todos sus datos) → **Dificultad** (y el modo, aprendizaje o examen) → **Pieza** (aparece montada en el caballete; **− / +** la suben o bajan) → **Pintura** (sistema y color de cada capa; los colores sin contraste con la pieza o con la capa de debajo salen apagados) → **Producto** (uno por capa) → **Equipo** (pistola, boquilla y presión) → **Resumen** (tocar una línea para cambiarla) y **Empezar**. Arriba a la izquierda, **Menú principal** pide confirmación (se pierde lo elegido). Lo elegido se recuerda para la próxima vez de cada alumno. Detalle: `docs/menus.md`. |
| 4 | **Antes de pintar** | La **rutina previa del libro**, en 6 pasos numerados: **1 Lee la ficha** (espesor, manos, oreo, repintado, boquillas, presión y viscosidad del producto) → **2 Boquilla** → **3 Viscosidad** → **4 Presión de aire** (manómetro con el rango del producto en verde) → **5 Abanico** → **6 Mano y color**. Cada paso lleva una marca: **✓ en verde** si cumple la ficha, **⚠** si no (se puede pintar igual: sale el defecto), **·** si no hay nada que comparar. Abajo, **«Limpiar la pistola»** y **«Drenar el filtro de aire»** para marcar a mano (el simulador no puede comprobarlos; **no cuentan para la nota**; son provisionales). Son los mismos valores que el menú de mano. **Empezar** nunca se bloquea. En **examen** se ve la ficha pero no hay marcas ni avisos. La **práctica rápida** no la pide (su botón **Equipo** la abre si se quiere practicar) y el **modo feria** tampoco. |
| 5 | **Cuenta atrás** (3 s) | El alumno se prepara. En aprendizaje, las zonas críticas se ven en color sobre la pieza. **Cancelar** vuelve al menú sin guardar nada. |
| 6 | **Pintando** ([captura](../capturas/menu-4-pintando.png)) | El panel se aparta a un lado y se hace pequeño. Arriba, el reloj. En aprendizaje, los indicadores de distancia, velocidad y ángulo y el **panel de cobertura** (ver abajo). **Terminar** cuando acabe; **Cancelar intento** lo anula (queda en el historial como *cancelado*, sin nota). |
| 7 | **Evaluando…** | Unos segundos. Si en 15 s no hay nota, salen los resultados *sin nota* y el intento queda en el historial así. |
| 8 | **Resultados** ([captura](../capturas/menu-5-resultados.png)) | Nota, apartados, métricas y 3 consejos. Sobre la pieza se alternan el acabado y el mapa de espesor (ver [apartado 6](#6-leer-el-resultado-la-nota-y-el-informe)). |

**Preparar el equipo, qué pasa con cada cosa** (valores provisionales en `data/`):

- **Boquilla:** más grande = **más caudal** (con 1,7 mm sale un 71 % más que con la de serie
  de 1,3 mm). Si no es de las que pide la hoja técnica del producto, la película **descuelga
  antes** (con el 60 % del espesor); el botón lo dice («Descuelga antes»). El informe dice qué boquilla se usó y si era adecuada.
- **Presión:** por debajo del rango del producto, mala atomización: **piel de naranja** y la
  pintura llega más húmeda; por encima, **pulverizado seco** (mate, arenoso) y más rebote
  (menos eficiencia). El manómetro marca en verde el rango del producto. El informe dice la
  presión media y si estaba en rango.
- **Abanico:** cerrarlo estrecha la franja y carga más pintura en ella.
- **Viscosidad:** el producto sale mezclado con la de su ficha (la mezcla con vaso y copa llegará con la fase 3d de
  `docs/propuesta-menus.md`).
- **Entre capas de un sistema**, el botón **Preparar el equipo** abre esta misma pantalla con el producto de la capa
  elegida: se puede cambiar la boquilla (el aparejo pide 1,4 mm y el acabado, otras), la presión, el abanico y el
  color antes de empezar la capa siguiente.
- **Ayuda de oreo** (solo aprendizaje): pintando, mientras la mano anterior sigue húmeda, el panel avisa «Mano húmeda:
  espera 10 min antes de repasar» (el `tiempo_oreo_s` de la ficha del producto). Con «Dejar secar» o esperando
  desaparece. Si se repasa en húmedo y descuelga, el informe lo dice: «repasaste sin esperar el oreo (10 min en este
  producto)».
- Con **práctica rápida**, el siguiente alumno ve el equipo en un resumen y lo cambia con el
  botón **Equipo**. Al cambiar de alumno los pomos vuelven a los de serie.

**Panel de cobertura en directo** (solo en aprendizaje; nunca en examen): mientras se
pinta, en el panel apartado sale un **mapa de calor pequeño** de la pieza (los mismos
colores que el de resultados), el **espesor seco medio frente al objetivo**, el % en
tolerancia, falta de cubrición y con exceso, y los **defectos que van apareciendo** (descuelgues con caída,
riesgo de descuelgue). Se actualiza cada 1,5 s con un mapa reducido (no en cada imagen:
no frena las gafas). Se apaga con `panel_cobertura = false` en `data/sesion/por_defecto.tres`.

Desde **Resultados**:

- **Siguiente alumno** (el botón grande): deja la misma pieza, producto, modo y altura y
  solo pide el nombre del siguiente. Ahí mismo hay **Cambiar pieza** (pieza, producto o modo) y
  **Tutorial**.
- **Repetir:** otro intento con la misma pieza, producto y modo.
- **Cambiar pieza:** vuelve al paso 2 con el mismo alumno.
- **Repetición** y la lista de **defectos**: vuelven a enseñar la práctica con una pistola
  azul; al tocar un defecto, la repetición va a ese momento. Ver [../repeticion.md](../repeticion.md).

El informe se guarda **solo** al terminar la evaluación: no hay que pulsar nada.

**Si el alumno se quita las gafas, se desconectan o el mando se queda sin señal**, la
práctica se pone **EN PAUSA** (el reloj se para) y sigue sola cuando todo vuelve; la pistola
no pinta hasta que se suelta el gatillo. **Si el simulador se cierra de golpe** a mitad de
una práctica, al abrirlo otra vez ofrece *Continuar pintando*, *Ver la nota de lo pintado*
o *Descartar*.

**Si la escena queda torcida o desplazada** al ponerse las gafas, recentra la vista con el
botón de inicio del mando (mantenerlo pulsado). Está pendiente de comprobar con el
simulador.

## 4. Gestionar a los alumnos

### 4.1 Cómo identifica el simulador a cada alumno

No hay usuarios ni contraseñas: **el alumno es el nombre que se escribe** en el paso 1
(máximo 40 letras).

- Para la carpeta de informes no cuentan las mayúsculas ni las tildes: "María José Núñez"
  y "maria jose nunez" van a la misma carpeta.
- Pero sí cuentan las palabras: "María Núñez" y "María José Núñez" son **dos alumnos
  distintos**, y el filtro del panel del profesor tampoco los junta.

**Recomendación:** acordad un formato desde el primer día (por ejemplo, *Nombre Apellido1
Apellido2*) y pedid que, a partir del segundo día, cada alumno se elija de la lista
**Recientes** en vez de volver a escribirse. Si hay dos alumnos con el mismo nombre,
añadid la inicial del segundo apellido.

### 4.2 Qué se guarda y dónde

Todo está en la **carpeta de datos** del simulador. La forma más fácil de abrirla: botón
**Carpeta de datos** del panel del profesor. A mano:

- **PC (Windows):** `%APPDATA%\Godot\app_userdata\Simulador de pintura VR — IES Vall d'Alba\`
  (pegar la ruta en la barra del Explorador).
- **Mac:** `~/Library/Application Support/Godot/app_userdata/Simulador de pintura VR — IES Vall d'Alba/`
  (Finder → *Ir → Ir a la carpeta…*).

Dentro hay:

```
historial/
  intentos.json        ← lo que enseña el panel del profesor (todos los alumnos, máx. 1000 intentos)
informes/
  maria_jose_nunez/
    historial.csv      ← una fila por intento evaluado de esta alumna (para Excel)
    intento_001_panel_plano_20261104_102030.json
    intento_001_panel_plano_20261104_102030.csv
    intento_001_panel_plano_20261104_102030.png
    intento_001_panel_plano_20261104_102030.repeticion   ← la grabación para verla otra vez
  …
tutorial/
  progreso.json        ← qué pasos del tutorial ha superado cada alumno
recuperacion/          ← el intento en curso (se borra solo al terminar; no tocar)
```

- `historial/intentos.json` guarda **todos** los intentos (también los cancelados y los
  que salieron sin nota), con su **modo**. Cuando pasa de 1000 intentos se borran los más
  antiguos.
- `informes/<alumno>/` guarda solo los intentos **evaluados** y no se borra nunca solo.

### 4.3 Seguir la evolución de un alumno

Abre `informes/<alumno>/historial.csv` con doble clic: Excel lo abre bien (usa `;` y coma
decimal). Cada fila es un intento con: número, fecha, pieza, producto, nota, nivel,
espesor medio, % en tolerancia, % de falta de cubrición, % sobrecargado, distancia, velocidad,
ángulo y solape medios, eficiencia, pintura gastada, número de defectos, nombre del
informe y **modo** (aprendizaje, examen o tutorial). Si el fichero venía de una versión
anterior, las filas antiguas quedan con el modo en blanco. Con la columna **nota** se hace en un momento un gráfico de la evolución.

### 4.4 Copias de seguridad

Al final de cada sesión (o al menos cada semana), copia la carpeta de datos entera a un
pendrive o a la unidad del departamento. Si se reinstala el simulador, la carpeta de datos
**no** se borra (está fuera de `C:\SimuladorPinturaVR`), pero si se formatea el PC, sí.

Los nombres y las notas son **datos personales del alumnado**: guárdalos solo en equipos y
unidades del centro.

### 4.5 Borrar datos

- **De un alumno:** borra su carpeta de `informes/`. Sus intentos seguirán en el historial
  del panel del profesor (está en `historial/intentos.json`); si también hay que quitarlos
  de ahí, pídeselo a Claude (es un fichero de texto, pero fácil de estropear a mano).
- **De todo un curso:** con el simulador cerrado, mueve las carpetas `informes/` e
  `historial/` a una copia de seguridad. Al abrir el simulador empieza de cero.

### 4.6 La segunda gafa (APK)

La gafa con el simulador instalado dentro funciona sin PC y es igual por dentro, pero:

- **No tiene panel del profesor** (no hay monitor).
- Los informes y el historial se guardan **dentro de la gafa**. Para pasarlos al Mac, con
  la gafa conectada por cable: `tools/sacar_informes_gafas.sh` (paso a paso en
  [../informes-gafas.md](../informes-gafas.md)).
- Va con calidad reducida (mapa de pintura más basto).

Por eso: **la segunda gafa, para practicar; el PC, para los intentos que cuentan.**

## 5. El panel del profesor

Es una ventana aparte que sale en el monitor del PC (en la segunda pantalla, si la hay).
No aparece en la gafa con APK. **F2** la oculta o la vuelve a enseñar; **F3** enseña u
oculta el contador de FPS. Captura: [../capturas/panel-profesor.png](../capturas/panel-profesor.png).

### 5.1 Barra de arriba

- **Estado:** EN EL MENÚ · CUENTA ATRÁS · PINTANDO (en amarillo) · EVALUANDO · RESULTADOS.
- **Contexto:** alumno · pieza · producto · modo.
- **Reloj:** tiempo pintando del intento actual.
- **Cancelar intento:** solo se puede pulsar en la cuenta atrás o mientras pinta. Si pinta,
  el intento queda en el historial como *cancelado*, sin nota ni informe. Úsalo si el
  alumno se marea, se enreda con el cable o se ha equivocado de pieza o de modo.
- **Carpeta de datos:** abre la carpeta de informes e historial (apartado 4.2).
- **Proyectar (F4):** abre una **vista de espectador** en otra ventana, para el proyector
  de clase: **lo que ve el alumno** (suavizado, para que no maree) o, con **Cámara** (o la
  tecla **C** en esa ventana), **la cabina desde fuera** (el alumno, la pistola y la pieza).
  **F11** la pone a pantalla completa; **F4** la cierra. Solo en el PC (no en la gafa con
  APK). Dibuja 30 imágenes por segundo a 1280 × 720 y solo gasta mientras está abierta
  (`data/calidad/pc_alta.tres`); con ella abierta, comprueba que las gafas siguen a 90 FPS.
- **Terminar y evaluar**, **Cancelar intento** y **Reiniciar puesto (F10)**: para actuar desde
  el PC si las gafas o los mandos fallan. *Reiniciar puesto* vuelve al menú desde cualquier
  pantalla (la tecla **F10** hace lo mismo).
- **Siguiente alumno → Preparar:** escribe aquí el nombre del siguiente mientras el anterior
  se quita las gafas; al alumno solo le queda pulsar **Empezar**.

### 5.2 En directo (izquierda)

- **Vista de la cabina** desde detrás del alumno: la pieza, la pistola, el cono (si está
  encendido) y la pintura apareciendo.
- **Ocho indicadores.** La barrita de color de la izquierda es un semáforo: **verde** =
  óptimo, **ámbar** = aceptable, **rojo** = fuera de rango, **gris** = sin dato.

  | Indicador | Qué dice |
  |---|---|
  | Distancia | Boquilla–pieza ahora mismo (— si no apunta a la pieza). |
  | Velocidad | Velocidad de la pistola ahora mismo. |
  | Ángulo | Inclinación respecto a la perpendicular de la pieza. |
  | Gatillo | ABIERTO / cerrado, y tiempo total con pintura saliendo. |
  | Emitida | Mililitros que han salido por la boquilla. |
  | Depositada | Mililitros que han llegado a la pieza. |
  | Eficiencia | Depositada / emitida. El resto es niebla (overspray). |
  | Gatillo sobre pieza | Veces que ha apretado o soltado el gatillo **encima** de la pieza (debe ser 0). |

- **Gráfica de distancia de los últimos 10 s**, con la franja óptima (10–15 cm) y la
  aceptable (8–20 cm) dibujadas. Una línea plana dentro de la franja es buena técnica; los
  "arcos" en cada pasada delatan que el alumno gira la muñeca en vez de mover el brazo.

**Uso en aprendizaje:** puedes corregir en voz alta mientras pinta ("estás a 25", "más
despacio"). **En examen:** no le digas nada; mira y apunta.

### 5.3 Historial de intentos (derecha)

- Tabla con **fecha, alumno, pieza, modo y nota** (los más recientes arriba). La nota sale
  en verde (≥ 7), ámbar (≥ 5) o rojo (< 5). Los cancelados salen como *cancelado*.
- **Filtrar por alumno o pieza:** escribe parte del nombre ("nuñez", "remach"…).
- Al **tocar una fila**, abajo sale el detalle: alumno, pieza y producto; modo, estado,
  duración y nota; espesor medio, % en tolerancia, eficiencia y número de defectos; el
  identificador de la sesión y la **ruta exacta de su informe**.
- **Ver repetición:** abre la grabación del intento elegido. Mientras dura, sus controles
  sustituyen a los indicadores en directo.

## 6. Leer el resultado, la nota y el informe

La explicación técnica completa de cada medida está en [../evaluacion.md](../evaluacion.md).
Aquí va lo necesario para leerlo y explicárselo al alumno.

### 6.1 La pantalla de resultados (lo que ve el alumno)

[Captura](../capturas/menu-5-resultados.png). De izquierda a derecha:

- **Nota** grande sobre 10 (verde ≥ 7, ámbar ≥ 5, rojo < 5) y el modo.
- **Cinco barras**, una por apartado de la nota (abajo se explica cada uno).
- **Ocho métricas** (con semáforo el espesor medio, la técnica y el gatillo): espesor medio (con el rango pedido), % en tolerancia
  (con la variación ±), % de falta de cubrición (con el % de exceso), distancia media (± variación),
  velocidad media, ángulo medio, eficiencia (con los ml gastados) y gatillo en pieza
  (arranques · paradas encima de la pieza).
- **NOTA LIMITADA** (en ámbar, solo si pasa): explica por qué la nota es más baja de lo que
  dicen las barras (zona crítica con falta de cubrición, ver 6.3).
- **Descuelgues con caída** (en rojo, solo si las hay): cuántas, la más larga y los **puntos que han
  restado** (apartado 6.2).
- **Equipo** (en ámbar, solo si no era el del producto): boquilla o presión fuera de lo que
  pide la hoja técnica.
- **Tipo de mano** (en ámbar, solo si no cuadra): «El espesor medio… es el de una capa fina, no el
  de una mano normal» (o al revés).
- **PARA MEJORAR:** las 3 cosas que más nota le han costado, en frases para el alumno.
- **DÓNDE SE HAN PERDIDO LOS PUNTOS:** los 5 descuentos mayores con su motivo
  («−1,2 técnica (velocidad): solo el 40 % del tiempo a la velocidad buena…»). En el CSV están todos.
- **AHORRO FRENTE A PINTAR DE VERDAD:** tiempo, pintura, euros y gramos de COV que habría
  costado la misma práctica en la cabina real (apartado 6.6 bis).
- **Sobre la propia pieza** se alternan cada 4 s el **acabado** y el **mapa de espesor**:
  **azul** = falta pintura (oscuro = falta de cubrición), **gris claro** = bien, **rojo** = sobra
  (oscuro = descuelgue). Los botones **Acabado** / **Espesor** dejan fija una de las dos.

### 6.2 Cómo se calcula la nota

Cinco apartados, cada uno de 0 a 100 %:

| Apartado | Qué mide | Peso actual |
|---|---|---|
| **Espesor** | % de la pieza dentro de la tolerancia (de la mano elegida: normal o capa fina). Las zonas importantes (bordes, remaches…) pesan más. | 30 % (antes 35 %) |
| **Uniformidad** | Lo parecido que es el espesor de un sitio a otro. 100 % = igual en todas partes. | 15 % (antes 20 %) |
| **Técnica** | Distancia (30 %), velocidad (25 %), ángulo (15 %), solape (20 %) y gatillo fuera de la pieza (10 %). | 35 % (antes 25 %) |
| **Eficiencia** | Pintura que llega a la pieza. Puntúa entera con el 65 % de lo máximo de la pistola (≈ 42 %: en una pieza real las pasadas salen por los lados). | 10 % |
| **Defectos** | 100 % menos lo que resta cada defecto (más si es grande, grave o en zona importante). | 10 % |

**Nota = 10 × (0,30 × espesor + 0,15 × uniformidad + 0,35 × técnica + 0,10 × eficiencia + 0,10 × defectos) − descuelgues con caída**

**Qué ha cambiado en la nota (Fase 2, noviembre 2026).** El espesor y la uniformidad pesan menos
(la falta de uniformidad ya resta en *espesor*) y la técnica más; la eficiencia ya no castiga lo que cae fuera por los lados de la pieza
(antes una técnica perfecta perdía ahí 0,4 puntos); los descuelgues con caída restan algo menos (0,1 por cm y
2 puntos como mucho); el descuelgue se mira en la película húmeda (más fácil en vertical y con
productos poco viscosos) y, si ha caído, resta solo como descuelgue con caída (no dos veces); hay dos defectos nuevos (**piel de naranja** y **pulverizado seco**); y
cada descuento sale con su motivo. Con esto una práctica razonable sale entre 5 y 8 y una buena
técnica pasa del 8.

**Descuelgues con caída.** Un descuelgue con caída es pintura que **ha descolgado de verdad** (la que se ve caer en
la pieza). Cada una resta **0,3 puntos más 0,1 por cada cm
que cae**, con un máximo de **2 puntos** entre todas (× el factor del nivel de dificultad:
0,6 en fácil, 1,4 en difícil). Las de menos de 5 mm no cuentan (10 mm en fácil, 3 mm en
difícil). Cada descuelgue con caída sale en los defectos con su causa (*te paraste 1,5 s a 12 cm*,
*pasada demasiado lenta*, *boquilla de 2,0 mm, no adecuada para…*, *presión baja*…).
Valores en `data/evaluacion/por_defecto.tres` (`puntos_chorrera`, `puntos_chorrera_por_cm`,
`puntos_chorreras_maximo`, `longitud_minima_chorrera_m`), PENDIENTE VALIDAR.

**Solape.** Se mide entre cada pasada y la anterior **paralela** de la misma mano (un repaso
vertical del borde en medio ya no deja sin medir la pasada siguiente). Una pareja de
pasadas cuenta como perfecta si su solape está dentro del **margen** del nivel de
dificultad alrededor del 50 %: el margen por encima es algo mayor que el de por debajo
(pasadas un poco más juntas cargan más pero no dejan rayas; más separadas, sí).

| Nota | Nivel |
|---|---|
| menos de 5 | no apto |
| de 5 a 6,99 | apto |
| de 7 a 8,99 | bien |
| 9 o más | excelente |

**Ejemplo.** Un alumno saca: espesor 90 %, uniformidad 70 %, técnica 85 %, eficiencia
85 %, defectos 100 %.
Nota = 10 × (0,30 × 0,90 + 0,15 × 0,70 + 0,35 × 0,85 + 0,10 × 0,85 + 0,10 × 1)
= 10 × (0,27 + 0,105 + 0,2975 + 0,085 + 0,1) = **8,6 → bien**. En resultados, «dónde se han perdido
los puntos» diría: −0,5 técnica (repartido entre sus partes), −0,45 uniformidad, −0,3 espesor y
−0,15 eficiencia, cada uno con su motivo.

### 6.3 El tope por zona crítica

Algunas zonas de cada pieza son **críticas** (en las tres piezas, los bordes; en el panel
remachado, también el nervio y los remaches). Si una zona crítica queda **más de un 5 %
con falta de cubrición**, la nota se queda como mucho en **4,5 (no apto)**, aunque el resto esté bien.
Es lo que pasaría en un taller: un borde sin imprimación es un punto de corrosión.

**Ejemplo real** (es la captura de resultados): técnica del 97 %, espesor del 81 %… pero los
bordes y pestañas del panel remachado quedaron un 50 % de falta de cubrición. Por las barras le
habrían correspondido unos 6; la nota se limita a **4,5** y sale el aviso *NOTA LIMITADA*.

### 6.4 Defectos y sus causas

El simulador busca manchas de al menos 2 cm² (según el nivel) de seis tipos; y además las
**descuelgues con caída** (apartado 6.2). Todo se calcula al terminar la mano. Cada tipo tiene su umbral en
`data/evaluacion/por_defecto.tres` (PENDIENTE VALIDAR):

| Defecto | Cuándo sale | Lo que resta (severidad máxima, zona de peso 1) |
|---|---|---|
| **Descuelgue** | La película **húmeda** de una mano pasó de 2 × su húmeda objetivo (en vertical; tumbada hace falta más y con un producto poco viscoso, menos). | 0,5 del apartado *defectos* |
| **Exceso de espesor** | Seco por encima del máximo. | 0,2 |
| **Falta de espesor** | Seco por debajo del mínimo. | 0,2 |
| **Zona con falta de cubrición** | Seco por debajo del 10 % del objetivo. | 0,4 |
| **Piel de naranja** | La mitad de la pintura de la zona salió a más de 25 cm, a más de 1,5 × la velocidad correcta o con la presión por debajo del mínimo del producto. | 0,15 |
| **Pulverizado seco** | La mitad de la película de la zona llegó seca (lejos o con mucha presión). | 0,25 |

Para cada una mira qué hacía la pistola al pasar por encima y da la causa más probable:

- "Descuelgue en toda la chapa: te paraste 1,5 s a 12 cm"
- "Descuelgue…: pasada a 10 cm y 0,30 m/s (demasiado cerca); producto poco viscoso (14 s en copa Ford 4)"
- "Exceso de espesor: 3 pasadas sobre la misma zona (demasiado solape)"
- "Zona sin cubrir en bordes…: alarga las pasadas hasta salir de la pieza"
- "Falta de espesor: pasada demasiado rápida (0,90 m/s)"
- "Piel de naranja: pistola lejos (29 cm): la pintura no se extiende" / "presión baja (1,2 bar; el producto pide 2,0–2,5): mala atomización"
- "Pulverizado seco: pistola demasiado lejos (36 cm): las gotas llegan secas" / "presión alta (3,4 bar…)"

Son la mejor herramienta para la conversación con el alumno después del intento: el
número del defecto coincide con el círculo numerado del PNG.

### 6.5 Los ficheros del informe

Cada intento evaluado deja tres ficheros en `informes/<alumno>/` (y una fila en su
`historial.csv`):

| Fichero | Para qué |
|---|---|
| **`.png`** | Mapa de calor de la pieza con la leyenda en µm y los defectos numerados con un círculo. Es lo más rápido de mirar y de enseñar. |
| **`.csv`** | Todos los datos, para Excel. Cuatro columnas: *apartado*, *dato*, *valor*, *unidad*. |
| **`.json`** | Los mismos datos, para programas. No hace falta abrirlo. |

Cómo está ordenado el `.csv` (columna *apartado*):

1. **identificación:** alumno, intento, fecha, pieza, producto, pistola, criterios,
   **dificultad**, sesión y duración.
2. **nota:** nota, nivel, *nota limitada* (si pasa) y la puntuación de cada apartado y de
   cada parte de la técnica.
3. **especificación:** espesor objetivo, tolerancia y los umbrales de "falta de cubrición" y de descuelgue.
4. **espesor:** medio, desviación, mínimo, máximo y los % (en tolerancia, falta de cubrición, bajo
   espesor, sobrecargado, descuelgue).
5. **zona …** (una por zona, con "(crítica)" si lo es): peso, % del área de la pieza, espesores y %.
   Aquí se ve, por ejemplo, si el problema estaba en los remaches o en toda la chapa.
6. **técnica:** tiempos, distancia, velocidad, ángulo (medias, variación y % del tiempo en
   rango), número de pasadas y de **manos**, solape y arranques/paradas del gatillo (total y
   encima de la pieza).
7. **pasada 1, 2, 3…:** una línea por pasada con su mano, tiempo, longitud, distancia,
   velocidad, ángulo y solape con la anterior **de la misma mano**. Muy útil para enseñar al
   alumno *qué* pasada falló.
8. **consumo:** pintura emitida y depositada (ml) y eficiencia.
9. **descuelgues con caída:** número, la más larga (cm) y puntos restados.
10. **equipo:** boquilla (y si era adecuada), presión media (y si estaba en el rango del
    producto) y % de la pieza con pulverizado seco.
11. **ahorro:** tiempo, pintura, disolvente, coste y COV de la práctica real equivalente.
12. **defecto 1, 2…** con su causa y su gravedad, y **recomendación 1, 2, 3**.

El `historial.csv` de cada alumno tiene también las columnas `dificultad`, `chorreras`,
`puntos_chorreras`, `coste_ahorrado_eur` y `cov_ahorrado_g`.

El apartado **identificación** dice también el **modo** del intento: *aprendizaje (con
ayudas)*, *examen (sin ayudas)* o *tutorial*. El JSON lo lleva en el campo `modo`.

**Cómo separa el simulador las manos:** una pasada empieza una mano nueva si llega tras
20 s o más sin pintar, o si vuelve hacia atrás más de una franja (el alumno sube otra vez
al principio de la pieza). El solape solo se mide entre pasadas de la misma mano. Los dos
valores están en `data/evaluacion/por_defecto.tres` (`pausa_nueva_mano_s` y
`retroceso_nueva_mano_franjas`).

### 6.6 bis Resumen de ahorro

Al terminar, el alumno ve lo que **se ha ahorrado** haciendo la práctica en el simulador
frente a hacerla en la cabina real:

- **Tiempo:** preparación (15 min) + lo que ha pintado + limpieza (10 min).
- **Pintura:** la gastada, pero como mínimo lo que se mezcla para una práctica (150 ml: lo
  que sobra se tira).
- **Coste:** pintura × su precio + disolvente de limpieza (200 ml × 6 €/l) + consumibles
  (pieza, enmascarado, filtros, EPI: 4 €).
- **COV:** gramos de compuestos orgánicos volátiles que no se han emitido (pintura × sus
  g/l + disolvente × 850 g/l).

Precio y COV de cada pintura: `data/productos/` (`precio_eur_litro`, `cov_g_l`); el resto:
`data/ahorro/por_defecto.tres`. Todo **PENDIENTE VALIDAR** (pon los de vuestro proveedor).
Sale en la pantalla de resultados, en el informe y en el historial de cada alumno (útil
para justificar el simulador en la memoria del curso: basta con sumar la columna).

### 6.6 Cómo usar la nota para evaluar

- La nota es un **dato objetivo** sobre la técnica y el resultado, pero **la calificación
  la decides tú**: puedes combinarla con la observación, las preguntas de reflexión y la
  práctica con pistola real.
- Los criterios de superación de cada ficha usan valores concretos del informe (por
  ejemplo, "0 veces el gatillo sobre la pieza"): así el alumno sabe qué tiene que mejorar.
- Mientras los valores sigan marcados como pendientes de validar, úsala como evaluación
  formativa.

## 7. Cambiar valores técnicos en `data/` sin tocar el código

Todos los números técnicos están en **fichas de texto** en la carpeta `data/` del proyecto
(en el Mac). Se pueden cambiar sin saber programar. Lo que **no** se puede hacer es
cambiarlos en el PC del aula: allí van "empaquetados" dentro del simulador, así que después
de cambiarlos hay que **volver a generar** la versión de Windows (y la de las gafas).

### 7.1 Qué fichero cambia qué

| Quiero cambiar… | Fichero | Campos |
|---|---|---|
| Espesor objetivo y tolerancia de un producto | `data/productos/imprimacion_epoxi.tres`, `acabado_poliuretano.tres` | `espesor_seco_objetivo_um`, `espesor_seco_min_um`, `espesor_seco_max_um` |
| Sólidos en volumen de un producto | el mismo | `solidos_volumen_pct` |
| Una especificación distinta solo para una pieza | `data/piezas/<pieza>.tres` | `espesor_seco_objetivo_um`, `_min_um`, `_max_um` (0 = usar los del producto) |
| Producto recomendado y productos permitidos de una pieza | `data/piezas/<pieza>.tres` | `producto_id`, `productos_permitidos` |
| Caudal, abanico y eficiencia de la pistola | `data/pistolas/hvlp_gravedad_1_3.tres` | `caudal_maximo_ml_min`, `anchura_abanico_m`… |
| Gatillo y reguladores (A/B y menú de mano) | `data/ajustes_pistola/por_defecto.tres` | `umbral_apertura_pintura`, `paso_regulacion_caudal`… |
| Distancia, velocidad (anchura de la ventana en %), ángulo, solape, tolerancia de espesor, uniformidad y defectos de cada **nivel de dificultad** | `data/dificultad/facil.tres`, `medio.tres`, `dificil.tres` | `distancia_optima_min_m`, `velocidad_tolerancia_pct`, `solape_tolerancia_inferior_pct`, `factor_tolerancia_espesor`, `factor_penalizacion_uniformidad`… |
| Nivel con el que empieza el menú y nivel del tutorial | `data/sesion/por_defecto.tres` | `dificultad_por_defecto`, `dificultad_tutorial` |
| Lo que restan los descuelgues con caída | `data/evaluacion/por_defecto.tres` | `puntos_chorrera`, `puntos_chorrera_por_cm`, `puntos_chorreras_maximo` |
| Boquillas adecuadas, rango de presión, precio y COV de un producto | `data/productos/<producto>.tres` | `boquillas_adecuadas_mm`, `presion_minima_bar`, `presion_maxima_bar`, `precio_eur_litro`, `cov_g_l` |
| Boquillas que se pueden montar y cuánto caudal dan | `data/pistolas/hvlp_gravedad_1_3.tres` | `boquillas_disponibles_mm`, `exponente_caudal_boquilla` |
| Cuánto antes descuelga con una boquilla inadecuada | `data/ajustes_pintura/por_defecto.tres` | `factor_descuelgue_boquilla_inadecuada` |
| Manos, oreo entre manos y viscosidad de un producto | `data/productos/<producto>.tres` | `manos_recomendadas`, `tiempo_oreo_s`, `viscosidad_ford4_s` |
| Cuánto tapa un producto y qué se ve debajo | `data/productos/<producto>.tres` | `espesor_cubricion_total_um`, `opacidad_maxima`, `capa_anterior_id`, `aspecto_seco` |
| Objetivo y tolerancia de la capa fina | `data/productos/<producto>.tres` | `capa_fina_objetivo_um`, `capa_fina_min_um`, `capa_fina_max_um` (0 = no se da en capa fina) |
| Cuánto influyen la viscosidad y la inclinación en el descuelgue; forma de la curva de cubrición | `data/ajustes_pintura/por_defecto.tres` | `viscosidad_referencia_ford4_s`, `exponente_viscosidad_descuelgue`, `exponente_pendiente_descuelgue`, `forma_curva_cubricion` |
| Cuándo hay piel de naranja o pulverizado seco | `data/evaluacion/por_defecto.tres` | `piel_naranja_*`, `pulverizado_seco_*` |
| Eficiencia que puntúa entera | `data/evaluacion/por_defecto.tres` | `fraccion_eficiencia_buena` |
| Tiempo, mezcla mínima, disolvente y consumibles de una práctica real (ahorro) | `data/ahorro/por_defecto.tres` | `minutos_preparacion`, `volumen_minimo_mezcla_ml`… |
| Panel de cobertura en directo (encendido, cada cuánto, tamaño del mapa si el preset no lo dice) | `data/sesion/por_defecto.tres` | `panel_cobertura`, `intervalo_panel_cobertura_s`, `lado_mapa_panel_cobertura` |
| Finura del mapa de calor en directo en el PC y en las Pico | `data/calidad/pc_alta.tres`, `data/calidad/pico_standalone.tres` | `lado_mapa_panel_cobertura` |
| Dónde está cada panel de menú (la pared, cuánto se adelanta, la altura, el tamaño), el imán y qué pasa al cambiar de pantalla | `data/anclaje_paneles/por_defecto.tres` | `pared_por_defecto`, `retroceso_paneles_m` (cuánto se retrasan todos los menús; 0,8 m), `adelante_m`, `altura_sobre_ojos_m`, `factor_tamano`, `radio_acople_m`, `radio_iman_m`, `regla_cambio_de_pantalla` |
| Textos, sitio, tamaño y colores del cartel de titulaciones de la pared izquierda | `data/cabina/cartel.tres` | `titulo`, `titulaciones`, `posicion_x_m`, `altura_centro_m`, `tamano_m`, `color_*` |
| Dónde está el puesto de preparación (mesa, gancho, cubo, probeta) respecto a la pared y al cartel | `data/rutina/por_defecto.tres` | `distancia_pared_mesa_m`, `desplazamiento_cartel_m`, `altura_mesa_m`, `posicion_gancho_m`, `sitio_filtro_m` |
| Cuánto mide el mapa de calor en directo del panel de la práctica | `data/panel_practica/por_defecto.tres` | `lado_mapa_px` |
| Vista de espectador (imágenes por segundo, resolución, suavizado) | `data/calidad/pc_alta.tres` | `frecuencia_vista_espectador_hz`, `resolucion_vista_espectador`, `suavizado_vista_espectador_s` |
| Pesos de la nota, niveles, tope por zona crítica, lo que resta cada defecto | `data/evaluacion/por_defecto.tres` | `peso_espesor`, `umbral_apto`, `nota_tope_zona_critica`… |
| Peso de cada zona, si es crítica, y el consejo que lee el alumno | `data/piezas/<pieza>.tres` | dentro de cada zona: `peso`, `critica`, `consejo` |
| Cuenta atrás, tiempo máximo de pintura, alturas del caballete | `data/sesion/por_defecto.tres` | `segundos_cuenta_atras`, `duracion_maxima_s`, `altura_soporte_*` |
| Aspecto de la pintura (brillo, piel de naranja, descuelgues) | `data/ajustes_pintura/por_defecto.tres` | ver cada línea (son ajustes visuales) |
| Capas de un sistema (producto, manos, espesor, peso, por qué va antes) y espesor total | `data/sistemas/<sistema>.tres` | en cada capa: `producto_id`, `manos`, `espesor_seco_*`, `peso`, `motivo_orden`; y `espesor_total_*` (0 = la suma) |
| Ventana de repintado de un producto (mínimo y máximo antes de pintar encima) | `data/productos/<producto>.tres` | `tiempo_repintado_min_s`, `tiempo_repintado_max_s` (0 = sin máximo); entre manos, desde `tiempo_oreo_s` |
| Tiempos de «Dejar secar» y la ayuda de cada nivel | `data/secado/por_defecto.tres` | `tiempos_s`, `ayuda_por_dificultad`, `ayuda_examen` |
| Pesos de la nota de un sistema, lo que resta cada error de orden y de secado, causas | `data/evaluacion_sistemas/por_defecto.tres` | `peso_capas`, `peso_conjunto`, `puntos_error_orden`, `puntos_secado_capas`, `puntos_secado_manos`, `causa_secado_*` |
| Si los errores de orden y de secado restan en cada nivel | `data/dificultad/<nivel>.tres` | `factor_penalizacion_orden_tiempos` (0 = solo avisa) |
| Qué valores salen en el editor de fichas y sus rangos razonables | `data/editor/por_defecto.tres` | `campos_producto`, `campos_pistola`, `campos_sistema`, `campos_capa` |
| Paso «Bordes primero» del tutorial | `data/tutorial/por_defecto.tres` | `anchura_franja_bordes_m`, `fraccion_contorno_minima`… |

**Más fácil:** productos, pistolas y sistemas se pueden cambiar desde el propio simulador con el **editor de
fichas** (apartado 7.5), sin tocar estos ficheros y sin volver a generar el simulador.

La lista completa de los valores pendientes de revisar, con lo que significa cada uno, está
en [valores-pendientes-validar.md](valores-pendientes-validar.md).

### 7.2 Reglas para editar sin romper nada

1. **Edita con un editor de texto**, nunca guardando desde Godot (Godot borra los
   comentarios y con ellos las marcas *PENDIENTE VALIDAR*). Sirven **VS Code** o **TextEdit**.
   Con TextEdit: menú *Edición → Sustituciones* y **desactiva "Comillas inteligentes"**;
   si no, al escribir un consejo cambia `"` por `“ ”` y el fichero deja de valer.
2. **Punto decimal:** `0.15`, nunca `0,15`.
3. **Cambia solo el número** que hay después del `=`. No cambies el nombre del campo ni
   borres líneas.
4. Las líneas que empiezan por `;` son **comentarios**: no hacen nada. Si cambias un valor,
   actualiza también su comentario (y quita "PENDIENTE VALIDAR (Fede)" si ya lo has validado).
5. **Mira la unidad al final del nombre del campo:**

   | Termina en | Unidad | Ejemplo |
   |---|---|---|
   | `_m` | metros | 15 cm → `0.15` |
   | `_cm2` | centímetros cuadrados | `2.0` |
   | `_um` | micras | `20.0` |
   | `_s` | segundos | `3.0` |
   | `_m_s` | metros por segundo | `0.45` |
   | `_ml_min` | mililitros por minuto | `200.0` |
   | `_grados` | grados | `10.0` |
   | `_pct` | porcentaje de 0 a 100 | 50 % → `50.0` |

   **Cuidado:** los pesos, las eficiencias y las fracciones van **de 0 a 1**, aunque se
   lean como porcentaje: 35 % → `0.35`; 65 % → `0.65`.
6. Los pesos de la nota (`peso_espesor` … `peso_defectos`) no tienen por qué sumar 1: el
   simulador los reparte en proporción. Pero si suman 1 se leen mejor como porcentaje.

### 7.3 Paso a paso

1. En el Mac, trae la última versión con **GitHub Desktop** (*Fetch origin* → *Pull origin*).
2. Abre el fichero `.tres` con el editor de texto y cambia el valor.
3. En el Terminal, dentro de la carpeta del proyecto:

   ```bash
   tools/check.sh
   ```

   Tiene que acabar en **TODO CORRECTO** (tarda alrededor de un minuto).
4. Pruébalo en **modo escritorio** (Godot → ▶). Detalle en [../como-ejecutar.md](../como-ejecutar.md).
5. Sube el cambio con GitHub Desktop, como el resto del proyecto (una rama y un Pull
   Request): *Current branch → New branch* (por ejemplo `ajuste-distancia-optima`), escribe
   un resumen claro (*"Distancia óptima 18–22 cm"*) y pulsa *Commit*; después *Publish
   branch* y *Create Pull Request*. Si no te aclaras, pásale el cambio a Claude y lo sube él.
6. **Vuelve a generar el simulador** para llevarlo al aula:
   - PC: `export/exportar_windows.sh` y copia el zip al PC ([../instalacion-pc.md](../instalacion-pc.md), apartados 1 y 3).
   - Gafas: `export/exportar_android.sh` y `export/instalar_apk.sh` ([../instalacion-mac.md](../instalacion-mac.md), pasos 6 y 7).

**Si `tools/check.sh` dice FALLO:**

- Si el mensaje nombra la ficha y dice qué no cuadra (por ejemplo *"Distancias: debe
  cumplirse 0 < aceptable_min ≤ óptima_min ≤ óptima_max ≤ aceptable_max"*), corrige el valor.
- Si falla otra cosa, puede que un test esperase el valor antiguo: copia todo el texto del
  Terminal y pásaselo a Claude.
- Para deshacer el cambio: en GitHub Desktop, clic derecho sobre el fichero → *Discard changes*.

### 7.4 Recetas frecuentes

**Cambiar la tolerancia de la imprimación a 18–28 µm.** En
`data/productos/imprimacion_epoxi.tres`:

```
espesor_seco_min_um = 18.0
espesor_seco_max_um = 28.0
```

El objetivo (`espesor_seco_objetivo_um`) tiene que quedar dentro del rango.

**Poner un tiempo máximo de pintura (por ejemplo, 5 minutos).** En
`data/sesion/por_defecto.tres`: `duracion_maxima_s = 300.0`. Al llegar al tiempo, el intento
termina solo y se evalúa. Afecta a **todos** los intentos, también a los de aprendizaje
(`0.0` = sin límite).

**Dar más peso a la técnica que al resultado.** En `data/evaluacion/por_defecto.tres`, por
ejemplo: `peso_espesor = 0.25`, `peso_tecnica = 0.35` (el resto igual).

**Hacer más exigente el tope por zona crítica.** En el mismo fichero:
`porcentaje_sin_cubrir_zona_critica = 2.0` (tope si queda más de un 2 % de falta de cubrición) o
`nota_tope_zona_critica = 4.0`. Para quitar el tope: `aplicar_tope_zona_critica = false`.

**Cambiar el consejo que lee el alumno en una zona.** En `data/piezas/<pieza>.tres`, cada
zona tiene una línea `consejo = "…"`. Cambia el texto entre comillas rectas.

**Unos criterios más duros solo para el examen final.** Sin tocar los de práctica:

1. Copia `data/evaluacion/por_defecto.tres` como `data/evaluacion/examen.tres`. Dentro,
   cambia `id = "examen"` y `nombre = "Criterios de examen"`, y ajusta lo que quieras.
2. Copia la pieza, por ejemplo `data/piezas/panel_plano.tres` como
   `data/piezas/panel_plano_examen.tres`. Dentro, cambia `id = "panel_plano_examen"`,
   `nombre = "Panel plano — examen"` y `criterios_evaluacion_id = "examen"`.
3. `tools/check.sh`. La pieza nueva aparece sola en la lista del paso 2 del menú.

(El nombre del fichero, sin `.tres`, tiene que ser igual que su `id`.) Ventaja añadida: como
la pieza se llama distinto, los intentos de examen se distinguen en `informes/` también
por el nombre de la pieza (además de por el modo, que va en el informe).

### 7.5 Editor de fichas (sin tocar `data/`)

Para cambiar **productos (también su ventana de repintado), pistolas (el equipo), sistemas de pintado y
«Dejar secar»** (la lista de tiempos y la ayuda de cada nivel) sin abrir ficheros ni volver a generar el
simulador:

- **En el PC:** panel del profesor → **Editor de fichas** (se abre en otra ventana del monitor).
- **En las gafas** (sobre todo la segunda gafa, sin PC): en el menú, botón **Fichas** de la cabecera. Los
  valores se cambian con **− / +**. **En modo examen no sale**: el alumno no puede tocar los valores con los
  que se le evalúa.
- Con una práctica o un sistema en marcha no se puede abrir (ni desde el PC): primero termina o cancela.

Cómo se usa:

1. Arriba, **Productos · Pistolas · Sistemas · Secado**. A la izquierda, las fichas (★ = tiene cambios tuyos).
2. A la derecha, los valores que se pueden cambiar, con su unidad (el oreo en **minutos**, la ventana de
   repintado en **horas**, el abanico en **cm**). En el PC se puede escribir el número (con coma o punto) y
   pulsar Intro; en las gafas, − / +. Lo que has cambiado sale en amarillo y debajo, en pequeño, el valor de
   `data/` («data/: 5»).
   - **Ventana de repintado** (pestaña Productos): «Repintado: tiempo mínimo antes de pintar encima» y
     «Repintado: tiempo máximo (0 = sin máximo)». El mínimo no puede ser mayor que el máximo y los dos han de
     ser positivos (el máximo, 0 si no hay).
   - **Secado**: la **lista de tiempos** de «Dejar secar» se escribe en el PC separada por «;» (por ejemplo
     «5 min; 15 min; 1 h; 5 h; 24 h; 7 d»; vale `s`, `min`, `h` y `d`), de menor a mayor y sin repetir; en las
     gafas solo se ve. La **ayuda de cada nivel** (ventana recomendada, hoja técnica o sin ayuda) y la de
     **examen** se cambian con − / + en los dos.
3. **Guardar** (Aceptar). Antes de guardar se comprueba:
   - que cada valor está en un **rango razonable** (p. ej. sólidos 5–100 %, oreo 0,5–120 min; los rangos
     están en `data/editor/por_defecto.tres`), y
   - que la ficha **cuadra** (mínimo ≤ objetivo ≤ máximo, nombre no vacío, presiones en orden, ventana de
     repintado con el mínimo por debajo del máximo, lista de tiempos ordenada…).
   Si algo falla **no se guarda nada** y dice qué y por qué, p. ej. «“Sólidos en volumen” debe estar entre 5
   y 100 % (has puesto 150)». Salir con cambios sin guardar pide confirmación (Atrás dos veces).
4. Los cambios valen **desde la siguiente práctica** (la que esté en el menú ya los recoge).

Botones de abajo:

| Botón | Qué hace |
|---|---|
| **Restaurar ficha** | Vuelve a los valores de `data/` en la ficha elegida. |
| **Restaurar todo** | Vuelve a los valores de `data/` en todas. |
| **Exportar** | Escribe todos tus cambios en un JSON (`…/fichas/fichas_editadas.json`, la ruta exacta sale en pantalla). Sirve para copiarlos a la otra gafa o al otro PC, o como copia de seguridad. |
| **Importar** | Lee ese mismo fichero y, **si todo es válido**, sustituye a tus cambios. Si hay un solo error, no cambia nada y lo dice. |

Dónde se guardan: en la carpeta de datos del simulador (`user://fichas/sobrescrituras.json`; en el PC,
**Carpeta de datos** del panel del profesor → `fichas`). **Los ficheros de `data/` no se tocan nunca**: si
algo sale mal, **Restaurar todo** y vuelves a los valores del proyecto. Para llevar los cambios a otra
máquina: **Exportar**, copiar `fichas_editadas.json` a la carpeta `fichas` de la otra y allí **Importar**.

Qué no se puede cambiar desde el editor (se cambia en `data/`, apartado 7.1): los colores, las boquillas
de cada producto, los textos de las causas de cada capa, los criterios de evaluación y la dificultad.

## 8. Problemas frecuentes

| Qué pasa | Qué hacer |
|---|---|
| El simulador arranca en "modo escritorio" con las gafas puestas | La conexión de las gafas no está lista. Ver [../instalacion-pc.md](../instalacion-pc.md), apartado final. |
| No veo la ventana del profesor | Pulsa **F2** con la ventana del simulador seleccionada. Mira también en la otra pantalla. |
| Al pulsar un botón del menú sale pintura | No debería: mientras el rayo de la mano de la pistola apunta al panel, el gatillo no pinta. Apúntalo para Claude. |
| Resultados *sin nota* | La evaluación tardó más de 15 s. El intento queda en el historial sin nota. Repite; si pasa a menudo, apúntalo con el texto de la consola. |
| La nota parece injusta | Mira el `.csv` del intento (apartados *nota* y *zona…*). Si el criterio no te convence, cambia el valor (apartado 7) o apúntalo en la tabla de valores pendientes. |
| El panel dice **EN PAUSA** | Las gafas se han quitado o desconectado, o el mando de la pistola no tiene señal. Sigue solo al arreglarlo. Si no se arregla, termina o cancela el intento desde el panel del profesor. |
| Algo se ha quedado colgado | **Reiniciar puesto (F10)** en el panel del profesor: vuelve al menú. |
| Va a tirones | **F3** enseña los FPS (deben estar cerca de 90). Apunta el número y pásaselo a Claude. |
| El alumno es zurdo | De momento la pistola va en la mano derecha. Cambiarla es un ajuste de la escena: pídeselo a Claude. |

## 9. Lo que todavía no hace

Para que no te pille por sorpresa en clase:

- **No se ha probado con las gafas.** La lista de comprobaciones está en
  [../pruebas-pendientes-gafas.md](../pruebas-pendientes-gafas.md).
- **Valores provisionales:** ver [valores-pendientes-validar.md](valores-pendientes-validar.md).
- **El pulverizado seco no resta nota** (el informe dice qué % de la pieza lo tiene, en
  *equipo*). La segunda mano prematura sí resta si llega a descolgar (descuelgues con caída).
- **Las pruebas de rendimiento de esta tanda son sin gafas**: los tirones que quedan se
  miden con la línea `[rendimiento]` de las gafas (ver [../rendimiento.md](../rendimiento.md)).
- **Las manos se separan por la pausa o por volver al principio** (apartado 6.5). Si un
  alumno da la segunda mano de abajo arriba sin parar, la primera pasada de esa mano puede
  contar como un solape muy alto con la última de la anterior.
- **Sin informe en PDF** (previsto para más adelante) y sin cambio de mano de la pistola
  desde el menú.
- **Sistemas de pintado:** si el programa se cierra a mitad de un sistema, al volver no se recupera el
  sistema: las capas ya terminadas tienen su informe normal y, si se cerró pintando una capa, se ofrece
  recuperar esa capa como una práctica suelta. Y lo que se ve **debajo** de cada capa es el color de la capa anterior entero, aunque esa
  capa hubiera quedado con huecos (la nota sí lo sabe: el conjunto suma el espesor real de cada capa).
