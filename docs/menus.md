# Menús: auditoría y navegación común

Todos los menús del simulador se manejan igual, con gafas y sin ellas:

- **Atrás** abajo a la izquierda (`‹ ATRÁS`) en todos los menús menos la portada, que es la
  raíz. Vuelve al menú anterior **sin perder lo elegido**. Si hay algo escrito sin aceptar
  (el nombre del alumno), el primer Atrás lo avisa y el segundo vuelve.
- **Aceptar** abajo a la derecha, en amarillo, donde hay una decisión (Siguiente, Empezar,
  Sí…). Es siempre el botón principal de la pantalla.
- **Todo a la vez, sin desplazar** (13 nov 2026): cada panel es lo bastante grande para que TODO su
  contenido se vea entero, también con los textos más largos. El desplazamiento (aviso amarillo
  `▼ MÁS ABAJO`) queda solo como red de seguridad: `tools/comprobar_menus.sh` (y `tools/check.sh`)
  fallan si alguna pantalla lo necesita, salvo las pocas documentadas en «Pantallas que no caben».
  Nunca se corta.
- **Mover el panel**: grip del mando libre, apuntando al panel con **cualquiera de los dos
  rayos** (antes solo valía el del mando libre). El menú de mano no se mueve: va en la muñeca.

Capturas de cada menú: [`capturas/menus/`](capturas/menus/) (se rehacen con
`tools/capturas.sh navegacion`; rehechas el 16 nov 2026, con los paneles ya agrandados y «Antes de pintar»).

## Botones y teclas

Todo está en `data/controles/por_defecto.tres` (nada fijo en el código). Con la pistola en
la mano derecha; si el alumno es zurdo, se espeja solo.

| Qué | Con un menú abierto | Pintando (sin menú) | En el ordenador |
|---|---|---|---|
| A (mano de la pistola) | **Aceptar** | Caudal − | Intro (en un menú) / 1 |
| B (mano de la pistola) | **Atrás** | Caudal + | Esc (en un menú) / 2 |
| Joystick de la pistola | **Desplazar listas** y ajustar el valor elegido | Girar la pieza | Z / X (girar) |
| Joystick del mando libre | Desplazar listas y ajustar el valor elegido | Igual (listas del panel apartado) | Flechas |
| Grip del mando libre | Coger el panel y moverlo | Igual | Rueda pulsada |
| Botón de menú (izquierdo) | Abre y cierra la pausa | Igual | Esc (sin menú) |
| X / Y (mando libre) | Menú de mano / ayudas | Igual | Tab / C |
| Rueda del ratón | — | — | Desplaza la lista bajo el ratón |

**Cuándo hay "un menú abierto":** la portada, cualquier paso del menú, resultados, el tutorial
(fuera del paso que se está pintando), la pausa y el menú de mano. **No** lo son la cuenta
atrás, el panel mientras se pinta, "evaluando" y "recuperando": ahí A/B siguen siendo el
caudal y el joystick de la pistola gira la pieza, como antes.

**Joysticks:** cada joystick mueve la lista que tiene debajo **su** rayo; si su rayo no apunta
a ningún panel, la del rayo del otro mando; y si ninguno apunta, la lista del menú que está
abierto. En el menú de mano, arriba/abajo elige fila e izquierda/derecha cambia su valor (con
los dos joysticks). En la portada, arriba/abajo cambia la opción resaltada y A entra en ella.

**Cómo se cambia:** cada acción de `data/controles/por_defecto.tres` tiene un `contexto`:
`""` (siempre), `"menu"` (solo con un menú abierto) o `"juego"` (solo pintando). Un mismo botón
puede estar en una acción de menú y otra de juego. Si se pone el mismo botón dos veces en el
mismo contexto, `tools/check.sh` falla y dice cuál.

## Auditoría (antes de este cambio → ahora)

"Antes" es lo que había en `main` el 11 nov 2026, comprobado leyendo el código y pasando la
comprobación de encaje al código antiguo; "ahora", lo que dice `tools/comprobar_menus.sh`.
Tamaño de panel: el del preset de las Pico (la maqueta es la misma en el PC; en las Pico los
paneles flotantes se dibujan al 75 % de píxeles).

| Menú | Atrás / Aceptar antes | Atrás / Aceptar ahora | ¿Cabía? → ahora | ¿Se desplaza? | Mandos que desplazan (antes → ahora) | ¿Se mueve? |
|---|---|---|---|---|---|---|
| Portada: menú principal (raíz) | — / — (Esc: salir) | — (B/Esc: ¿salir?) / **Entrar** en la opción resaltada | Sí → sí | No hace falta | Ninguno → los dos (cambian la opción) | Antes no → **sí** (grip, con gafas) |
| Portada: ajustes | Atrás / — | Atrás / — (se guardan solos) | Sí, **pero daba un error de script al abrirse** → sí, sin error | No hace falta | Ninguno → los dos | Antes no → **sí** |
| Portada: salir | Cancelar / Salir | Atrás (Cancelar) / Aceptar (Salir) | Sí → sí | No hace falta | — | Antes no → **sí** |
| Alumno (nombre y teclado) | **No** (solo «Menú» arriba) / Siguiente | Atrás (portada; avisa si hay nombre sin aceptar) / Siguiente | Sí → sí | Sí si hiciera falta | Libre con su rayo → los dos | Sí (grip libre) |
| Selección de pieza | Atrás / Siguiente | Atrás / Siguiente | Sí → sí | Lista de piezas, ficha y pantalla | Libre con su rayo → los dos | Sí |
| Trabajo (antes «Producto, modo, dificultad») | Atrás / Siguiente | Atrás / Siguiente: equipo | **No: Atrás y «Siguiente: equipo» quedaban fuera del panel, por abajo** → sí (y sigue sí tras el cambio del 16 nov: ver «El paso «¿Qué trabajo vas a hacer?»») | **Sí** (la columna de dificultad; aviso ▼) → no | Ninguno (no había lista) → los dos | Sí |
| Antes de pintar (antes «Equipo»: la rutina en 7 pasos, con la mesa de preparación) | Atrás / Empezar | Atrás / Empezar (entre capas: Atrás / Listo) | Sí → sí, en cada uno de los 7 pasos | No hace falta | Libre con su rayo → los dos | Sí |
| Práctica rápida | **No** / Empezar | Atrás (portada; avisa nombre sin aceptar) / Empezar | Sí → sí | Sí si hiciera falta | — → los dos | Sí |
| Recuperar intento | **No** / Continuar pintando | Atrás (portada; el intento sigue guardado) / Continuar pintando | Sí → sí | Sí si hiciera falta | — → los dos | Sí |
| Repetir sesiones (lista) | **No** («Ir a la práctica») / — | Atrás (portada; con una repetición abierta, la cierra) / — (se elige de la lista) | Sí → sí | Lista de prácticas | Libre con su rayo → los dos | Sí |
| Repetición abierta (lista o resultados) | «Volver a la lista/resultados» arriba | Igual + Atrás del pie la cierra | Sí → sí | Lista de defectos | Libre con su rayo → los dos | Sí |
| Tutorial: pasos | «Salir del tutorial» / Empezar paso | Atrás (Salir del tutorial) / Empezar paso | Sí → sí | Pasos, explicación y pantalla | Libre con su rayo → los dos | Sí |
| Tutorial: resultado del paso | «Ver los pasos» / Repetir o Siguiente | Atrás (Ver los pasos) / Siguiente paso (o Repetir) | Sí → sí | Explicación y pantalla | Libre con su rayo → los dos | Sí |
| Resultados e informe | **No** / Siguiente alumno | Atrás (a la preparación; con repetición abierta, la cierra) / Siguiente alumno | Sí, justo → sí | **Sí** (consejos y la pantalla; aviso ▼) | Libre con su rayo → los dos | Sí |
| Pausa | **No** (solo «Continuar» en la rejilla) / — | Atrás (= Continuar) / — | Sí → sí | Sí si hiciera falta | Ninguno → los dos | Sí |
| Pausa: ajustes | «Volver» / — | Atrás / — (se guardan solos) | Sí → sí | Sí si hiciera falta | Ninguno → los dos | Sí |
| Pausa: ¿seguro? | No, volver / Sí | Atrás (No, volver) / Aceptar (Sí) | Sí → sí | — | — | Sí |
| Menú de mano (aprendizaje) | **No** (solo X) / — | Atrás (Cerrar, arriba) / — | **No: se salía por la derecha (botón Pausa cortado)** → sí | Sí si hiciera falta (la fila elegida se pone a la vista) | Libre (filas) → los dos | No: va en la muñeca |
| Menú de mano (examen) | **No** / — | Atrás (Cerrar) / — | Sí → sí | Igual | Libre → los dos | No |

Pantallas que **no son menús** (no se han migrado; A/B y joystick siguen siendo de la pistola):
cuenta atrás (botón Cancelar), panel mientras se pinta (Cancelar intento / Terminar), tutorial
pintando (Salir del paso / Terminar), evaluando y recuperando (sin botones). La **ventana del
profesor** y la **vista de espectador** son ventanas del PC que se manejan con ratón: no están
en las gafas.

## Sin desplazar: tamaño de cada panel (13 nov 2026)

Con las gafas puestas, en algunas pantallas el contenido no cabía y había que desplazarlo. Ahora los
paneles se han agrandado hasta lo que se puede ver **sin girar la cabeza: unos 60° de ancho × 45° de alto
a su distancia** (la letra mide lo mismo que antes: se agranda el panel y los píxeles, no la escala), las
listas largas se reparten en columnas (piezas, trabajos, boquillas, tutorial, repeticiones) y los
resultados en tres zonas. Un panel que se agranda más allá de eso obligaría a mover la cabeza, así que
no se ha hecho.

| Panel | Antes | Ahora | Ojos → panel | Ocupa en la vista |
|---|---|---|---|---|
| Principal (alumno, pieza, trabajo, equipo, resultados, tutorial, editor…) | 1,0 × 0,625 m (1280 × 800 px) | **1,1 × 0,79 m** (1408 × 1011 px) | 0,96 m | 54,8° × 45,0° |
| Portada | 1,0 × 0,625 m | **1,2 × 0,78 m** (1536 × 998 px) | 1,12 m | 56,6° × 38,2° |
| Pausa | 0,72 × 0,54 m (1024 × 768 px) | **0,78 × 0,60 m** (1138 × 853 px) | 0,75 m | 54,5° × 43,6° |
| Menú de mano | 0,34 × 0,204 m (1000 × 600 px) | **0,34 × 0,316 m** (1000 × 930 px) | 0,40 m | 46° × 43° |
| Panel de la práctica (pintando) | ~0,55 × 0,40 m, lejos | **0,80 × 0,58 m**, cerca, a un lado | 0,79 m | 53° × 40° |

Para que quepa también se ha recortado un poco de «relleno»: la barra con el nombre de la cabina ya no
lleva el subtítulo «SIMULADOR · FP AERONÁUTICA · IES VALL D'ALBA» (sigue en la portada) y desaparece
mientras se pinta; los botones de opción son algo más bajos; la lista de **Repetir sesiones** enseña las
**8 más recientes** en dos columnas (cada una con quién, cuándo, nota y pieza); los resultados enseñan
hasta **4 defectos** como botón (el resto, con su causa, va en el informe); y en las boquillas el detalle
dice «Del producto» o «Chorrea antes» (desde el 16 nov, «Es la de la ficha» o «Descuelga antes»: ver «Antes de pintar»).

### El paso «¿Qué trabajo vas a hacer?» (16 nov 2026)

El paso 3 ya no junta producto, modo y dificultad en tres columnas: el alumno elige un **trabajo de taller**
(`data/trabajos/`) y el modo y la dificultad van en una **franja pequeña abajo**.

```
 ¿QUÉ TRABAJO VAS A HACER?
 FONDOS                                         ACABADOS
 [ Imprimación epoxi  (lo que pide la pieza) ]  [ Acabado monocapa (esmalte)          ]
 [ Anclaje                                   ]  [ Sistema aeronáutico completo        ]
 [ Aparejo                                   ]  [   4 capas · 145 µm: anclaje + …     ]
 ───────────────────────────────────────────────────────────────────────────────────
 MODO [Aprendizaje][Examen]                     DIFICULTAD [Fácil][Medio][Difícil]
 Aprendizaje: con ayudas, …                     Fácil: Tolerancias amplias para empezar…
 ‹ ATRÁS                  Alumno · Pieza                              SIGUIENTE: EQUIPO
```

- **Qué trabajos salen:** solo los que admite la pieza (un producto suelto, si está en sus
  `productos_permitidos`; un sistema, si lo están todas sus capas). **El que pide la pieza va el primero** de
  su columna y dice «Lo que pide la pieza». Sin cuatricapa y sin el sistema de 2 capas. Tabla pieza → trabajos:
  `tests/piezas/test_piezas_trabajos.gd` y `docs/propuesta-menus.md`.
- **Cuánto sitio ocupa** (maqueta de 1408 × 1011 px, letra en los mínimos de `data/legibilidad/`; no se ha
  reducido nada): la zona del contenido mide 642 px de alto.

  | Pieza (trabajos) | Contenido | Sobran |
  |---|---|---|
  | Panel plano / remachado (5: 3 fondos + 2 acabados) | 601 px | **41 px** |
  | Alerón / panel curvo de carenado (4: 1 fondo + 3 acabados) | 601 px | **41 px** |
  | Las demás piezas (2) | 355 px | 287 px |
  | *Una pieza que admitiera los 7 trabajos (no existe: sería una con `productos_permitidos` vacío)* | *762 px* | ***−120 px** (se desplazaría)* |

  Para que cupiera con 3 acabados, el detalle de **Tricapa** (la que más texto lleva) se ha acortado a una
  línea («3 capas · 87,5 µm: base + intermedia + barniz»), y se ha quitado la línea «Pieza … pide …», que
  repetía lo que ya dicen el botón marcado y el pie. Con 4 acabados en una pieza no cabe: la salida honesta
  sería partir el paso en dos (alternativa B de `docs/propuesta-menus.md`); no se ha reducido la letra.
- `tools/comprobar_menus.sh` comprueba el paso con la pieza que más fondos y con la que más acabados ofrece
  (ids `trabajo_fondos` y `trabajo_acabados`), y `tests/ui/test_pantalla_trabajo.gd`, con **cada** pieza.

### «Antes de pintar» (16 nov 2026)

El paso 4 ya no es «Prepara el equipo» (tres columnas de ajustes sin orden): es la **rutina previa** del libro
(apartado 6.2 de `docs/docente/base-libro.md`), en el mismo panel y sin coste de render nuevo.

```
 ANTES DE PINTAR · Imprimación epoxi 2K
 [ ·  1 LEE LA FICHA     ]   ┌──────────────────────────────────────────────┐
 [ ✓  2 BOQUILLA         ]   │ 4  PRESIÓN DE AIRE                           │
 [ ✓  3 VISCOSIDAD       ]   │ (manómetro)   [ − ]   2,0 bar   [ + ]        │
 [ ✓  4 PRESIÓN DE AIRE  ]   │               Imprimación epoxi 2K pide …    │
 [ ·  5 ABANICO          ]   └──────────────────────────────────────────────┘
 [ ·  6 MANO Y COLOR     ]
 [   SIGUIENTE PASO ›    ]
 ANTES DE EMPEZAR  [ ·  LIMPIAR LA PISTOLA ]  [ ·  DRENAR EL FILTRO DE AIRE ]
 Márcalos cuando los hagas: el simulador no los comprueba y no cuentan para la nota.
 ‹ ATRÁS                  (aviso en ámbar o «Falta marcar: …»)                EMPEZAR
```

- **Pasos y marcas** (`RutinaPrevia`, core/; todo sale de la ficha del producto): ✓ en verde si cumple
  (`boquillas_adecuadas_mm`, rango de presión, viscosidad), ⚠ en ámbar si no (se puede pintar igual), **·** si no hay nada que
  comparar (leer la ficha, abanico, mano y color). **Viscosidad:** el simulador aún no deja mezclar (fase 3d), así que el
  producto sale con la viscosidad de su ficha y el paso está bien siempre que la ficha la dé.
- **«Hecho»:** «Limpiar la pistola» (se vuelve a pedir con cada capa) y «Drenar el filtro de aire» (con cada sesión).
  No cuentan para la nota ni para nada más; Empezar nunca se bloquea.
- **Quién la pide:** el paso 4 del menú. La **práctica rápida** no la pide (su botón **Equipo** la abre, sin insistir con
  «Falta marcar»); el **modo feria** y el **tutorial** no pasan por aquí. En **examen**, sin pistas: se ve la ficha, no las
  marcas ni los avisos (todos los pasos con «·»; las boquillas no dicen «Descuelga antes»).
- **Entre capas:** el botón **Preparar el equipo** (bajo la lista de capas de `PantallaEntreCapas`) abre la misma pantalla con
  el producto de la capa elegida (título «Antes de pintar · … (capa 2 de 4)»); **Listo** y **Atrás** vuelven a las capas con
  la misma capa elegida, sin abandonar el sistema. En examen hace falta elegir capa antes (no viene elegida ninguna).
- **Ayuda de oreo** (solo aprendizaje; `AyudaOreo`, core/): pintando, a los 20 s sin pintura (`separacion_manos_s` de
  `data/ajustes_pintura/`: la mano anterior se da por terminada) y mientras no pase el `tiempo_oreo_s` del producto, el pie
  del panel de la práctica dice «Mano húmeda: espera 10 min antes de repasar» (entre «Cancelar intento» y «Dejar
  secar»; no hace crecer el panel). «Dejar secar» cuenta como tiempo.
- **Vocabulario del libro:** «Es la de la ficha» / «**Descuelga antes**» en las boquillas; «descuelgue (con caída)» y «falta de
  cubrición» en resultados, cobertura en directo, consejos e informe (el tutorial no se ha tocado).

**Cuánto sitio ocupa** (maqueta de 1408 × 1011 px, letra en los mínimos de `data/legibilidad/`; no se ha reducido ninguna
letra). Medido con `tools/comprobar_menus.sh` y las comprobaciones de `tests/ui/`:

| Pantalla | Zona | Contenido | Sobran |
|---|---|---|---|
| Antes de pintar (los 6 pasos, con la boquilla y la presión fuera de la ficha: el peor texto) | 642 px | 612 px | **30 px** |
| Página más alta de la derecha (1 «Lee la ficha», 411 px de 481) | 481 px | 411 px | 70 px |
| Entre capas, elegir la primera capa (aeronáutico, 4 capas, con «Preparar el equipo») | 680 px | 615 px | 65 px |
| Entre capas, después de la capa 1 (aeronáutico) | 680 px | 654 px | **26 px** |
| Antes de pintar entre capas | 680 px | 612 px | 68 px |

**Fase 3d, PR 3d-1 (16 nov 2026): 7 pasos.** Se añade el paso **3 «Mezcla»** (con la mesa de preparación; el 3 «Viscosidad» pasa a ser el 4, que
ahora se mide con la copa). Para que sigan cabiendo los 7 pasos, «Siguiente paso ›» y la franja de «hecho» a la vez, **la nota de debajo de la
franja de «hecho»** («Márcalos cuando los hagas: el simulador no los comprueba y no cuentan para la nota») **pasa al rótulo** («ANTES DE EMPEZAR ·
MÁRCALOS TÚ») **y al tooltip de cada botón**; los botones y la letra no cambian. En la práctica rápida, la fila de abajo lleva un cuarto
botón, **«Rutina»** («Practicar la rutina»). Pintando, con la rutina pedida, el pie lleva **«Rellenar»** (170 px) y, para que la línea de oreo
siga cabiendo en dos líneas, «Cancelar intento» pasa de 300 a 250 px, «Dejar secar» de 280 a 220 y «Terminar» de 330 a 270 (solo con «Rellenar»;
sin él, como antes). `tools/comprobar_menus.sh`: todas las pantallas caben y se leen (Antes de pintar 3,04° en botones; Pintando con
«Rellenar» y oreo 3,95°); la pantalla de resultados añade el apartado «Antes de pintar» dentro de su lista desplazable.

Para que quepan los 6 pasos a la vez: los botones de la lista y los de «hecho» miden **64 px de alto** (el mínimo para el
rayo, 2,99°–3,04° a 0,96 m) en lugar de los 87 px de un botón normal del tema (menos aire arriba y abajo, **misma letra**) y
el manómetro va **a la izquierda** del valor, no encima. «Preparar el equipo» va bajo las capas (en el pie ya no cabía con
«Empezar: …» y «Terminar y evaluar»). Para dejar sitio a la ayuda de oreo, el ancho mínimo de «Terminar» del panel de la
práctica pasa de 380 a 330 px (la letra no cambia). Con las gafas queda ver si 30 px de holgura bastan.

### Pantallas que no caben

Estas pantallas **no caben ni ocupando 60° × 45°** con la letra en los mínimos de
`data/legibilidad/`. No se han partido en pestañas ni páginas: siguen con desplazamiento como red de
seguridad. `tools/comprobar_menus.sh` las lista (`NO_CABEN` en `tests/ui/encaje_menus.gd`) y falla si
alguna pasa a caber sin quitarla de la lista.

| Pantalla | Qué contiene | Cuánto le falta (alto) |
|---|---|---|
| **Resultados e informe** | nota con sus 5 apartados; 8 cifras con semáforo; los 3 consejos; los descuentos de la nota (hasta 5, cada uno con su motivo); los defectos (hasta 4) con su causa; el resumen de ahorro; mapa de espesor sobre la pieza | ~890 px de la maqueta (se ven ~620 de ~1.500) |
| **Editor de fichas: productos** | los 17 campos de un producto (nombre, sólidos, espesores, oreo, repintado…), cada uno con valor, − / + y el valor original de `data/`; más la lista de productos | ~530 px |
| **Editor de fichas: pistolas** | los campos de una pistola (caudal, abanico, sigma, boquillas…); más la lista | ~60 px |
| **Editor de fichas: sistemas de capas** | 4 campos del sistema y 5 por cada capa (el aeronáutico lleva varias) | ~1.200 px |

El editor de fichas y los resultados son herramientas del profesor (se ven también en la ventana del PC,
donde desplazar no molesta). Si quieres que alguna quepa de verdad, la salida honesta es partirla en
pantallas distintas (por ejemplo, los defectos aparte de la nota): lo decides tú.

## El panel de la práctica (pintando)

Reloj, distancia / velocidad / ángulo con semáforo, el **mapa de calor en directo** con su leyenda (azul =
falta, gris = bien, rojo = sobra), «Dejar secar», «Terminar» (o «Terminar capa») y la capa actual, **todo
a la vez**. Va **al lado de la mano que no lleva la pistola, algo por debajo de la vista y girado hacia el
alumno**, a 0,75 m, a 42° de la dirección de la pieza, 0,25 m por debajo de los ojos, inclinado 20°. Se
mide desde los ojos y la dirección alumno → pieza, no desde hacia dónde mire la cabeza. La distancia, el
lado, la bajada, la inclinación y el ancho están en `data/panel_practica/por_defecto.tres` (con gafas y
sin ellas por separado; `PENDIENTE VALIDAR (Fede)`). El alumno lo puede coger con el grip y moverlo: se
queda donde lo deje. El mapa de calor es de **192 × 192** texels en el PC y **96 × 96** en las Pico
(`lado_mapa_panel_cobertura` en `data/calidad/`), dibujado en un cuadrado de 330 px de la maqueta
(~19 cm): ver `docs/rendimiento.md` para lo que cuesta.

## Legibilidad (12 nov 2026)

Con las gafas puestas, varios cuadros se veían al límite. Ahora todo es más grande (tema global en
`ui/estilo/tema_industrial.gd` y tamaños de los paneles) y hay **mínimos medidos**, no a ojo, en
`data/legibilidad/por_defecto.tres`. `tools/comprobar_menus.sh` y `tools/check.sh` los comprueban en
**todos los menús** (portada, pasos del menú, práctica rápida, resultados, tutorial, pausa y menú de
mano) con la **distancia real de cada panel a los ojos** y fallan si alguno no los cumple:

| Qué | Mínimo | Cómo se mide |
|---|---|---|
| Texto normal | **1°** de ángulo visual | altura de letra (tamaño de la fuente) |
| Títulos | **1,5°** | idem, etiquetas «Titulo» |
| Botones (con o sin texto) | **2,5°** de alto | alto del botón |
| Aire entre el texto y el borde de su cuadro | **5 %** | del lado menor del cuadro (botón, tarjeta o panel entero) |
| Nada se corta | — | el texto cabe en su botón o etiqueta; nada se sale del panel ni necesita scroll horizontal |

Distancia de los ojos al panel (con gafas): panel principal ≈ 0,96 m (alumno de 1,70 m de pie, panel en
su sitio del menú); portada 1,12 m; pausa 0,75 m; menú de mano 0,40 m (supuesta, con el brazo
flexionado: `PENDIENTE VALIDAR` con gafas). Paneles (tamaños de 13 nov 2026, ver arriba): principal 1,1 × 0,79 m
(1408 × 1011 px), portada 1,2 × 0,78 m (1536 × 998), pausa 0,78 × 0,60 m (1138 × 853), menú de mano
0,34 × 0,316 m (1000 × 930); el panel de la práctica, a 0,79 m.

Resultado del comprobador (el mínimo de cada columna entre todos los controles de ese menú):

| Menú | Ojos → panel | Texto (°) | Título (°) | Botón (°) |
|---|---|---|---|---|
| Portada (inicio, ajustes, salir) | 1,12 m | 1,04 | 1,99 | 2,95 |
| Alumno, pieza, trabajo, equipo, práctica rápida, recuperar, repeticiones, tutorial, resultados | 0,96 m | 1,22 | 2,34 | 2,99 |
| Pausa (inicio, ajustes, confirmar) | 0,75 m | 1,39 | 2,67 | 4,54 |
| Menú de mano | 0,40 m | 1,27 | — | 2,73 |

Antes de este cambio: texto de 0,75° en la portada (1,12 m) y 0,86° en el panel principal, y botones de
2,47° (portada) — por debajo de los mínimos.

## Lectura y rendimiento

- Tamaños (TemaIndustrial, 12 nov 2026): cuerpo de 30 px, texto pequeño de 26 px, botones de 64 px
  como mínimo (84 el pie). En el panel principal (1,0 m de ancho, 1280 px) una letra de cuerpo mide
  ≈ 2,3 cm; a 0,96 m son ≈ 1,4°. En la pausa (0,72 m a 0,75 m de los ojos) ≈ 1,6°.
- Las barras de desplazamiento pasan de 12 a 24 px para poder cogerlas con el rayo.
- Rendimiento: no se añade ningún panel ni SubViewport; el marco es un contenedor más dentro
  del panel que ya había, y los paneles se siguen redibujando a 36 Hz en las Pico
  (`frecuencia_panel_menu_hz`). Pendiente de comprobar con las gafas (72 FPS en los menús).

## Para mantenerlo

- Componente: `ui/comun/marco_menu.gd` (`MarcoMenu`). Una pantalla nueva hereda de él, pone lo
  suyo en `contenido` y dice qué hacen `poner_atras()` y `poner_aceptar()`.
- Quién lleva los mandos al menú: `InterfazSesion.atras() / aceptar() / desplazar()` en la
  práctica, `Portada` en la portada.
- Comprobación de encaje y legibilidad: `tools/comprobar_menus.sh` (usa `tests/ui/recorrido_menus.gd`,
  `tests/ui/encaje_menus.gd` y `tests/ui/legibilidad_menus.gd`). Tests: `tests/ui/test_navegacion_menus.gd`,
  `tests/ui/test_legibilidad_menus.gd` y `tests/ui/test_puntero_paneles.gd` (el rayo al centro de cada botón
  pulsa ese botón, en todos los menús).
