# Menús: auditoría y navegación común

Todos los menús del simulador se manejan igual, con gafas y sin ellas:

- **Atrás** abajo a la izquierda (`‹ ATRÁS`) en todos los menús menos la portada, que es la
  raíz, y el primer paso del asistente de la práctica (el nombre: allí se sale con «Menú principal», arriba).
  Vuelve al menú anterior **sin perder lo elegido**. Si hay algo escrito sin aceptar
  (el nombre del alumno en la entrada al tutorial), el primer Atrás lo avisa y el segundo vuelve.
- **Aceptar** abajo a la derecha, en amarillo, donde hay una decisión (Siguiente, Empezar,
  Sí…). Es siempre el botón principal de la pantalla.
- **Todo a la vez, sin desplazar** (13 nov 2026): cada panel es lo bastante grande para que TODO su
  contenido se vea entero, también con los textos más largos. El desplazamiento (aviso amarillo
  `▼ MÁS ABAJO`) queda solo como red de seguridad: `tools/comprobar_menus.sh` (y `tools/check.sh`)
  fallan si alguna pantalla lo necesita, salvo las pocas documentadas en «Pantallas que no caben».
  Nunca se corta.
- **Anclados a la pared** (18 nov 2026): todos los paneles (portada, menú, panel de la práctica, feria y
  pausa) nacen **acoplados a una pared de la cabina**, grandes y a la altura de los ojos, y no flotan delante
  del alumno. Se sueltan con el **grip del mando libre** (apuntando con **cualquiera de los dos rayos**) y
  se vuelven a acoplar al soltarlos cerca de su sitio o con «Volver a la pared»: ver «Menús anclados a la
  pared». El menú de mano no se suelta ni se acopla: va en la muñeca.

Capturas de cada menú: [`capturas/menus/`](capturas/menus/) (se rehacen con
`tools/capturas.sh navegacion`; ver «Asistente de la práctica» para las del 22 nov 2026).

## Asistente de la práctica (22 nov 2026)

**Qué es.** Al elegir **Práctica** en la portada, el alumno recorre **una decisión por pantalla**, en este orden
(lo diseñó Fede), y al final entra a jugar con todo ya elegido:

| Paso | Pantalla | Qué se elige | Siguiente se enciende… |
|---|---|---|---|
| 1 | Nombre | un nombre de la lista (orden alfabético) o «Nombre nuevo» con el teclado | con un nombre |
| 2 | Dificultad | Fácil / Medio / Difícil (`data/dificultad/`) y, en una fila pequeña, el modo (aprendizaje / examen) | ya: la dificultad por defecto de `data/sesion/` viene elegida |
| 3 | Pieza | las piezas de `data/piezas/`, con su nombre y un icono (su silueta a escala); se monta en el caballete; altura con − / + en el pie | con una pieza |
| 4 | Pintura | el sistema (monocapa, bicapa, tricapa, cuatricapa…) y el **color de cada capa que lo lleva** | con el sistema y el color de cada capa |
| 5 | Producto | el producto de cada capa: 1 capa = toda la pantalla, 2 = dos mitades, 3 = tres columnas, 4 = 2 × 2 | con un producto en cada capa (si una capa solo tiene uno, ya sale elegido) |
| 6 | Equipo | la pistola, la boquilla y la presión de partida | ya: la pistola de serie con su boquilla |
| 7 | Preparación | **Mezclar en la mesa** o **Ya preparada** (dos botones grandes; ver abajo) | ya: la última del alumno (uno nuevo, «mesa») |
| 8 | Resumen | una línea por paso (tocarla lleva a su pantalla y vuelve aquí) y **EMPEZAR** | cuando todo está elegido |

```
 [‹ MENÚ PRINCIPAL]  Elige la pintura y su color                         PASO 4 DE 8  ▬▬▬▬▬▬▬▬
 [ Monocapa · 1 capa ] [ Bicapa · 2 capas ] [ Tricapa · 3 capas ] [ Sistema aeronáutico… · 4 capas ]
 CAPA 1 · ANCLAJE    [Verde epoxi] [Gris imprimación] [Amarillo cromato]
                      Sin contraste con la pieza: gris imprimación.
 CAPA 2 · IMPRIMACIÓN …
 ‹ ATRÁS                        (lo que falta, en ámbar)                              SIGUIENTE
```

**Navegación común** (`AsistentePasos`, `ui/asistente/`): Atrás abajo a la izquierda (no en el paso 1) vuelve sin perder
nada; **Siguiente** amarillo abajo a la derecha (en el resumen, **Empezar**), apagado hasta que el paso está completo y
con lo que falta escrito en el pie; arriba a la izquierda, **‹ Menú principal** con **doble confirmación**: el primer
toque pregunta «¿Salir al menú principal?» y avisa de que se pierde lo elegido (nombre, dificultad, pieza, pintura,
productos, equipo y preparación); **Sí, salir** sale (segundo paso) y **Seguir aquí** (o Atrás, B, Esc) vuelve al paso. Arriba a la
derecha, «PASO 3 DE 8» y una fila de rayas (la del paso actual en amarillo). Desde el resumen, una línea lleva a su
paso y allí Siguiente («Al resumen») y Atrás vuelven al resumen; si el cambio deja un paso sin completar (otra pieza que no
admite la pintura elegida), Siguiente lleva a ese paso primero. Todo es un `MarcoMenu`: A/B, Intro/Esc y los joysticks
funcionan como en los demás menús; va en el panel `menu` del registro de anclaje (acoplado a la pared, se suelta con el
grip, etc.).

**Lo elegido se recuerda por alumno.** Al pulsar Empezar se guarda lo elegido (dificultad, modo, pieza, pintura y colores,
productos, pistola, boquilla, presión y preparación) con su nombre (`user://jugadores/jugadores.json`, `ConfiguracionSesion.ruta_jugadores`);
la próxima vez, al elegir su nombre, cada pantalla sale con lo suyo ya marcado, pero el alumno pasa por todas y las
confirma. Lo recordado que ya no vale (una pieza borrada, un color que ya no contrasta) se queda sin elegir.

**Al empezar** (`MenuSesion.empezar_practica()`): lo elegido pasa a `GestorSesion` (nombre, dificultad, modo, pieza;
con una sola capa, un **producto suelto** como antes, con su color; con varias, el sistema con el producto elegido para cada
capa, `seleccionar_sistema(id, productos)`, y un color por capa, `establecer_colores_capas()`; la pistola,
`seleccionar_pistola()`) y a la pistola de la escena (ficha, boquilla y presión). Después, el **flujo de juego de
siempre**: «Antes de pintar» (la mesa de preparación si se eligió «Mezclar en la mesa»; el abanico, la mano…) y su Empezar
(cuenta atrás, pintar, resultados). Atrás en «Antes de pintar» vuelve al resumen.

### Paso 7: preparación (25 nov 2026)

La mesa de preparación es **opcional** (Fede). Dos botones grandes:

- **Mezclar en la mesa**: lo de siempre. «Antes de pintar» abre la mesa del puesto de la pared: mezclar, medir la viscosidad con
  la copa, llenar y purgar la pistola, la prueba de abanico en el cartón y el trapo antiestático (`rutina/README.md`).
- **Ya preparada**: no se pasa por la mesa. La sesión arranca con la mezcla **correcta** del producto (la relación y el diluyente
  de su ficha, a la temperatura de las fichas: sale exactamente su viscosidad), la pistola **llena, limpia y purgada**, la boquilla
  limpia y la pieza **limpia y antiestática**. No sale ningún defecto de preparación. «Antes de pintar» sigue (boquilla, presión,
  abanico, mano y color) con la mezcla, la viscosidad, «limpiar la pistola» y el trapo antiestático ya hechos. Pintando,
  **«Rellenar»** vuelve a llenar el depósito al momento con la misma mezcla (sin ir a la mesa).

Las dos rellenan **el mismo estado** de la preparación (`EstadoRutina`, `core/tipos/`): «ya preparada» con
`EstadoRutina.preparar_perfecta()`, la mesa con lo que cuenta `rutina/`. La pistola, la pintura y la evaluación lo leen igual
venga de donde venga; solo el informe dice «pintura ya preparada». Lo elegido se recuerda por alumno; un alumno nuevo sale con
`preparacion_por_defecto` de `data/asistente/practica.tres` («mesa»). En el **modo feria** este paso no existe (la feria no
usa el asistente ni la preparación) y el **tutorial** tampoco la pide.

### Práctica rápida: el mismo asistente, más corto (25 nov 2026)

Antes era una pantalla aparte (nombre con teclado, la práctica del anterior, altura y los botones «Cambiar pieza», «Equipo»,
«Rutina» y «Tutorial»). Ahora es el **mismo asistente** (`AsistentePasos`) con `data/asistente/practica_rapida.tres`:

| Paso | Pantalla | Qué se elige |
|---|---|---|
| 1 | Nombre | la lista de nombres o «Nombre nuevo» (si el profesor lo ha escrito en su ventana, sale puesto) |
| 2 | Preparación | Mezclar en la mesa / Ya preparada (la última del alumno) |
| 3 | Resumen | sus dos líneas y, debajo, la **práctica del anterior** (pieza, pintura, dificultad, modo y equipo), la **altura** de la pieza con − / +, **Cambiar pieza** (al asistente completo, en la pieza) y **Tutorial** |

Sigue siendo rápida: la pieza, la pintura, los productos, el equipo, la dificultad y el modo son los del alumno anterior. Al
pulsar **Empezar**: con «Ya preparada», **a pintar ya** (como antes); con «Mezclar en la mesa», a «Antes de pintar» con la
mesa (Atrás vuelve a la práctica rápida). Decidido así: los botones «Equipo» y «Rutina» desaparecen (la rutina es ahora el
paso «Preparación»; el equipo se cambia en «Cambiar pieza» o con el menú de mano pintando). Los textos que no están en
`practica_rapida.tres` salen de `practica.tres` (`textos_de`).

### Paso 1: nombre y borrar un nombre

- **Lista** de los nombres usados, en **orden alfabético** (sin distinguir mayúsculas ni tildes: «Álvaro» va con la A),
  en tres columnas de botones grandes; caben 15 sin desplazar (con más, la lista se desplaza). **Nombre nuevo** abre el
  teclado en pantalla (`TecladoVirtual`, el de siempre; en el PC, el físico) y **Volver a la lista**, al lado del campo.
  La primera vez la lista empieza con los nombres del historial de intentos.
- **Mantener pulsado** un nombre (gatillo o clic, `segundos_pulsacion_larga` de `data/asistente/practica.tres`: 1 s)
  pregunta «¿Qué quieres borrar de «…»?» con tres botones:
  - **Solo de la lista**: el nombre deja de salir; sus informes, repeticiones, historial y resultados se quedan.
  - **Todos sus datos** (en rojo): además se borran sus intentos del historial (`user://historial/intentos.json`), su
    carpeta de informes (`user://informes/<nombre>/`: los JSON, CSV y PNG de cada intento y de cada sistema, su
    `historial.csv` y las repeticiones `.repeticion`, que se guardan junto a cada informe; también los informes que apunte
    el historial en otra carpeta), su progreso del tutorial (`user://tutorial/progreso.json`) y su intento a medias si lo
    hay. No se puede deshacer (`GestorSesion.borrar_jugador()`, `BorradoJugador`).
  - **Cancelar**: no cambia nada.
- **A futuro** (no está hecho): cargar una clase entera desde el PC o el APK. La lista es `ListaJugadores` (`core/jugadores/`),
  con `anadir()`, `listar()`, `contiene()`, `borrar()`, `recordar()` y `recuerdo()`: una carga de clase solo tendría que
  llamar a `anadir()` por cada nombre.
- En el **modo feria** no se piden nombres (no ha cambiado) y la **entrada al tutorial** sigue con su pantalla de nombre
  (`PantallaAlumno`, «Empezar tutorial»).

### Paso 4: pintura y la regla de contraste (Fede)

- **Sistemas** (`sistemas_pintura` de `data/asistente/practica.tres`, en ese orden): `capa_unica` («Monocapa», una sola
  capa de anclaje, imprimación epoxi, aparejo o esmalte: lo mismo que los antiguos trabajos de una capa), `bicapa`,
  `tricapa` y `aeronautico` (cuatricapa). Solo salen los que admite la pieza: cada capa tiene que tener algún producto que
  esté en sus `productos_permitidos`. El asistente admite hasta 4 capas (también para colores y productos).
- **Qué capas llevan color**: las de un producto que tapa (`opacidad_maxima` de su ficha ≥ `opacidad_minima_color`, 0,5):
  el barniz (0,06) y la intermedia perlada (0,35) no; lo dice una línea («Capa 2: transparente, no lleva color»). Los
  colores de cada capa son los de `data/colores/` que valen para sus productos (imprimación o acabado).
- **De dónde sale el color de la pieza.** No es fijo ni al azar: es lo que habrá debajo de la primera capa en la sesión
  (`AjustesPintura.fondo`): con **varias capas**, el aluminio desnudo (`color_metal` de `data/ajustes_pintura/`); con
  **una sola capa**, lo que hay debajo de ese producto (`capa_anterior_id` de su ficha): la imprimación epoxi bajo el
  esmalte o el aparejo, el aluminio bajo la imprimación o el anclaje. Para las demás capas, el color elegido para la de
  debajo (si es transparente, lo que se ve a través de ella).
- **Criterio**: hay contraste si la diferencia de color **ΔE (CIE76)** es de al menos **40** o la **relación de
  luminancias** (la de WCAG) de al menos **3** (`data/contraste_colores/por_defecto.tres`, `PENDIENTE VALIDAR (Fede)`). Con
  40: sobre la imprimación epoxi (verde amarillenta) no se pueden elegir el amarillo cromato (ΔE 13), el amarillo de
  seguridad (36) ni el verde epoxi (35); sobre el aluminio, ni el blanco (3) ni los dos grises (26 y 32).
- **Cómo se ve**: un color sin contraste sale **apagado (atenuado), nunca oculto**, y bajo la fila una nota corta dice por
  qué y cuáles: «Sin contraste con la pieza: blanco, gris aeronáutico.» o «Sin contraste con la capa de debajo: …».
- **Siempre queda al menos un color**: un color que dejaría sin ningún color con contraste a la capa de encima también sale
  apagado («Dejaría sin color con contraste la capa de encima»). Los tests lo comprueban con todas las piezas, sistemas
  y combinaciones de colores (`tests/eleccion/test_contraste_colores.gd`): con los datos de hoy, el verde epoxi en el
  anclaje del sistema aeronáutico dejaba la imprimación de encima sin ningún color.
- Al cambiar un color, los de las capas de encima que se quedan sin contraste se quitan, y en el paso 5 un producto que no
  admite el color de su capa (o, en la primera capa, que deja la pieza sin contraste con él) sale apagado con el motivo.

### Paso 5: productos por capas

Cada zona es la lista de productos que valen para esa capa con la pieza (`CapaSistema.producto_id` y sus
`productos_validos`, filtrados por los `productos_permitidos` de la pieza); el que pide la pieza dice «Lo pide la pieza».
Con un producto distinto del de partida, la capa pide el espesor y las manos de la ficha de ese producto
(`CapaSistema.con_producto`). Hoy solo la monocapa ofrece varios; los demás sistemas tienen uno por capa (sale elegido).

### Cuánto sitio ocupa (`tools/comprobar_menus.sh`, maqueta de 1408 × 1011 px, letra en los mínimos de `data/legibilidad/`)

La zona del contenido mide 626 px de alto (bajo el título con «Menú principal» y el progreso).

| Pantalla | Contenido | Sobran |
|---|---|---|
| 1 Nombre: lista de una clase de 15 | 599 px | 27 px |
| 1 Nombre nuevo (teclado) | 541 px | 85 px |
| 1 ¿Borrar un nombre? | 286 px | 340 px |
| 2 Dificultad (y modo) | 317 px | 309 px |
| 3 Pieza (las 9) | 396 px | 230 px |
| 4 Pintura, cuatricapa (4 capas con color y sus notas) | 619 px | **7 px** |
| 4 Pintura, una capa (9 colores en dos filas) | 297 px | 329 px |
| 5 Productos: 1 / 2 / 3 / 4 capas | 354 / 235 / 284 / 488 px | 272 / 391 / 342 / 138 px |
| 6 Equipo | 485 px | 141 px |
| 7 Preparación | dos botones con su explicación | de sobra |
| 8 Resumen (nombre y dificultad en la misma fila: `resumen_misma_fila`) | cabe | — |
| ¿Salir al menú principal? | 183 px | 443 px |

**La cuatricapa va justa** (7 px): para que quepa, los botones de color miden 74 px de alto (caben dos líneas, «Amarillo /
seguridad») y los de sistema 64 px (el mínimo para el rayo). Un sistema de 4 capas con más colores por capa (una fila de
muestras más) ya no cabría: la salida sería partir el paso en dos subpantallas (sistema y colores), que contarían como un
solo paso.

Todas caben sin desplazar y se leen; `tools/comprobar_menus.sh` comprueba también los casos de 1, 2, 3 y 4 capas del paso 5,
la lista de 15 nombres, el teclado, la pregunta de borrado y la confirmación de salida.

### Qué se ha reaprovechado y qué se ha eliminado

- **Reaprovechado**: el marco común (`MarcoMenu`, con `quitar_atras()` nuevo para el paso 1), el teclado en pantalla
  (`TecladoVirtual`), la altura de la pieza con − / +, las fichas de `data/` (piezas, dificultad, sistemas, productos,
  colores, pistolas), «Antes de pintar» (`PantallaEquipo`) como primera pantalla del juego, el panel `menu` del anclaje y
  todo el flujo de juego de `GestorSesion`. La lista de nombres empieza con los del historial.
- **Eliminado**: `PantallaPieza` (paso «Elige la pieza» con ficha y zonas críticas), `PantallaTrabajo` (paso «¿Qué
  trabajo vas a hacer?» con fondos, acabados, modo y dificultad), `FichaTrabajo` y `data/trabajos/` (los 7 trabajos: ahora
  son la capa única con sus 4 productos y los 3 sistemas), `Fichas.trabajo()`, `trabajos()` y `trabajos_de_pieza()`, los
  pasos de la cabecera del menú («1 ALUMNO 2 PIEZA 3 TRABAJO 4 EQUIPO») y el botón **Tutorial** de la pantalla del nombre
  (el tutorial se abre desde la portada y desde la práctica rápida, como antes). `PantallaAlumno` se queda solo para la
  entrada al tutorial. Los tests de esas pantallas (`test_pantalla_trabajo.gd`) se han quitado y la tabla pieza → trabajos
  es ahora pieza → pintura (`tests/piezas/test_piezas_sistemas.gd`).

### Cómo se añade un paso o un modo (con `data/`)

- **Cambiar el orden o quitar un paso**: la lista `pasos` de `data/asistente/practica.tres` (cada paso: `id`, `nombre` para
  el resumen y `titulo`). Los textos de las pantallas están en `textos`, en el mismo fichero.
- **Un paso nuevo**: una pantalla que herede de `PasoAsistente` (`ui/asistente/paso_asistente.gd`: `construir()`, `listo()`,
  `pista()`, opcionalmente `controles_pie()` y `confirmar()`), su id en `RegistroPasosAsistente` y en la lista `pasos`, y, si
  tiene que estar completo para empezar, su caso en `AsistentePasos.paso_completo()`.
- **Otro modo** (práctica rápida, recuperar…): un `data/asistente/<modo>.tres` con sus pasos y un `AsistentePasos.new(ficha,
  eleccion, contexto)` que escuche `terminado` y `salida_pedida`. Lo usan la práctica y la práctica rápida
  (`practica_rapida.tres`, con `textos_de = "practica"` para no repetir textos). En el contexto, `extra_resumen` pone algo
  debajo de las líneas del resumen (la práctica rápida, su `ResumenPracticaRapida`).
- **Dos líneas cortas del resumen en la misma fila**: su id en `resumen_misma_fila` (hoy, «dificultad» va con el nombre).
- **Otro sistema en el paso 4**: su id en `sistemas_pintura`; **otro producto para una capa**: en `productos_validos` de esa
  capa en `data/sistemas/` (y en `productos_permitidos` de las piezas que lo admitan).

## Menús anclados a la pared (18 nov 2026)

**Problema:** con las gafas, los menús quedaban flotando delante del alumno y molestaban; cada panel nacía
en el aire, a una distancia fija, y cada uno se colocaba a su manera. **Ahora** hay **un solo componente**
(`AnclajePanel`, `ui/anclaje/`) que llevan todos los paneles de menú sin excepción, y se comportan igual.

### Cómo se comportan (igual en todos, con mando y con ratón)

1. **Acoplado por defecto.** El panel está pegado a una pared de la cabina, a la altura de los ojos, de
   frente al alumno que mira la pared. Se ve **grande**: el panel se agranda con la distancia real a la
   pared para verse con el mismo ángulo visual que a la distancia donde se validó (0,96 m el principal, 0,75
   la pausa…). Cuesta lo mismo que antes: la imagen del panel (`SubViewport`) tiene la misma resolución;
   solo cambia el tamaño del rectángulo.
2. **Desacoplar.** Con el grip del mando libre (el gesto de siempre) apuntando al panel, y **moviendo la mano**
   (6 cm: un toque sin querer no lo suelta), el panel se suelta de la pared, **viene hacia la mano** (a 1 m,
   con su tamaño de panel suelto) y se lleva donde se quiera.
3. **Acoplar.** Al llevarlo cerca de su zona de la pared lo atrae un **imán suave** (desde 1,4 m, hasta el 60 %
   del camino) y a menos de 0,9 m sale el aviso amarillo **«SE ACOPLARÁ AQUÍ»** (un marco translúcido en la
   pared). Al soltar el grip ahí, se pega solo con su orientación. Si se suelta más lejos, se queda donde está.
   Mientras está suelto sale bajo el panel el botón **«Volver a la pared»**, que lo devuelve de golpe.
4. **Un panel soltado se queda donde lo dejó** el alumno, también al cambiar de pantalla (por ejemplo, al empezar a
   pintar), hasta que pulse «Volver a la pared» o entre un **alumno nuevo** (entonces todos vuelven a la pared:
   el panel soltado era para la altura del anterior). Un panel acoplado, al cambiar de pantalla, va a su sitio
   nuevo de la pared (el panel de la práctica tiene el suyo).
5. **Pausa.** Al quitarse las gafas y volver a ponérselas (y al recentrar el espacio), la pausa sale **acoplada a su
   sitio de la pared**. Si esa pared no está a la vista (más de 70° entre la mirada y su zona), aparece **delante
   del alumno**, suelta, y se acopla al soltarla o con «Volver a la pared». El botón de menú del mando y Atrás
   cierran la pausa sin apuntar. La pausa vuelve siempre a su sitio de la pared al abrirse, aunque el alumno la
   hubiera soltado; mientras está abierta, el panel principal se aparta.
6. **Escritorio.** Lo mismo con el ratón: la rueda pulsada sobre el panel y arrastrar lo suelta; soltarla cerca de
   su sitio lo acopla; **doble clic de la rueda** sobre el panel o el botón «Volver a la pared» lo devuelven a la
   pared. El mismo código decide el resultado con el mando y con el ratón (`AnclajePanel`: quien lo usa solo le
   da la mano o el rayo del ratón).
7. **El rayo acierta en paneles lejanos y sueltos.** Los acoplados están a unos 2,1 m de los ojos, dentro del
   alcance del rayo (4 m). `tests/ui/test_puntero_paneles.gd` lanza, para cada panel del registro acoplado y
   suelto, un rayo al centro de cada botón y comprueba que se pulsa ese botón y no otro (también «Volver a la
   pared»); `tests/ui/test_pausa_gafas_puntero.gd`, lo mismo con la pausa tras perder y recuperar el foco y
   tras recentrar el espacio.

### Qué pared y dónde

Se eligió la pared **derecha** (vista desde donde empieza el alumno mirando a la pieza), a 1,97 m de él, con el
centro del panel **0,6 m por delante** de él a lo largo de la pared (1,4 m de la ficha de cada panel menos el
**retroceso común de 0,8 m**, `retroceso_paneles_m`: antes estaban 1,4 m por delante, a ~55° de la mirada de
frente; ahora quedan a ~73°, hay que girar más la cabeza) y 0,34 m
por debajo de los ojos (así los paneles, que miden ~1,7 m de alto, caben bajo el chaflán del techo, que empieza a
2,2 m). Razones: no queda detrás de la pieza ni del caballete (comprobado con las 10 piezas); el puesto de
preparación está en la pared contraria (la izquierda, bajo el cartel de titulaciones), que además lleva la puerta de
personal y el panel de mandos de la cabina (`docs/colocacion-cabina.md`). Los datos: `data/anclaje_paneles/por_defecto.tres` (una entrada
por panel, con una pared por defecto común; cada panel puede llevar la suya). Con `tools/comprobar_menus.sh`:

| Panel | Pantallas | Ojos → panel | Tamaño en la pared | Texto / título / botón (°) | Se ve |
|---|---|---|---|---|---|
| `portada` | menú principal, ajustes, modo feria, salir | 2,09 m | 2,24 × 1,45 m | 1,04 / 2,00 / 2,96 | centro y 100 % |
| `menu` | asistente de la práctica (8 pasos), antes de pintar, práctica rápida, recuperar, repeticiones, resultados, tutorial, editor | 2,09 m | 2,03 × 1,46 m | 1,03 / 1,98 / 2,54 | centro y 100 % |
| `practica` | pintando (reloj, ayudas, cobertura en directo) | 2,09 m | 2,01 × 1,44 m | 1,02 / 1,96 / 3,33 | centro y 100 % |
| `feria` | espera, mano, tutorial, reto, evaluando, resultado | 2,09 m | 2,03 × 1,46 m | `tests/feria/test_legibilidad_feria.gd` | centro y 100 % |
| `pausa` | inicio, ajustes, confirmar | 2,09 m | 1,63 × 1,25 m | 1,02 / 1,96 / 3,34 | centro y 100 % |
| *(menú de mano)* | *fuera del registro* | *0,40 m (muñeca)* | *0,34 × 0,316 m* | *1,27 / — / 2,73* | *no se ancla* |

«Se ve» es lo que no tapan la pieza, el caballete ni el puesto de preparación vistos desde los ojos de un alumno de
pie, con cada pieza y la pistola en cualquiera de las dos manos; con el retroceso de 0,8 m ya no se pierde ningún rincón (antes, uno bajo detrás de
el alerón). Los mínimos son los de `data/legibilidad/` (texto 1°, título 1,5°, botón 2,5°), ya
medidos con la distancia real a la pared. **Los márgenes son pequeños** (texto a 1,03° frente al mínimo de 1°, los
botones de «Antes de pintar» a 2,54° frente a 2,5°): los tamaños no se pueden reducir más sin incumplir los
mínimos; si con las gafas se leen justos, el camino es acercar la pared (`adelante_m` menor, más de lado) o subir
`factor_tamano`, mirando que quepa bajo el techo (`tools/comprobar_menus.sh` lo comprueba).

### Cómo se cambia

Todo está en `data/anclaje_paneles/por_defecto.tres` (`PENDIENTE VALIDAR (Fede)`, con las gafas puestas):

| Qué | Campo |
|---|---|
| Pared por defecto, y la de cada panel (`izquierda`, `derecha`, `fondo`, `entrada`) | `pared_por_defecto`, `pared` de cada panel |
| **Cuánto se retrasan todos los paneles** hacia donde empieza el alumno (un solo valor; hoy 0,8 m) | `retroceso_paneles_m` |
| Cuánto se adelanta cada panel a lo largo de la pared (desde donde empieza el alumno, antes del retroceso) y su altura respecto a los ojos | `adelante_m`, `altura_sobre_ojos_m` |
| Tamaño acoplado: distancia y escala de referencia (legibilidad) y multiplicador | `distancia_ref_m`, `escala_ref`, `factor_tamano` |
| Radio donde se pega al soltarlo, radio y fuerza del imán, cuánto hay que mover la mano para soltarlo, a qué distancia viene a la mano | `radio_acople_m`, `radio_iman_m`, `fuerza_iman`, `umbral_desacople_m`, `distancia_al_coger_m` |
| **Qué pasa con un panel soltado al cambiar de pantalla**: `mantener_suelto` (se queda; **elegida**) o `acoplar` (cada pantalla nueva nace en la pared) | `regla_cambio_de_pantalla` |
| Si un alumno nuevo devuelve los paneles a la pared | `acoplar_con_alumno_nuevo` |
| Cuándo la pausa sale delante (ángulo máximo entre la mirada y la pared; 80° desde el retroceso de los menús) y a qué distancia | `angulo_pared_visible_max_grados`, `distancia_delante_vr_m`, `distancia_delante_escritorio_m`, `bajada_delante_m` |

La regla «mantener suelto» es la más cómoda: si el alumno ha puesto el panel donde le va bien, no tiene que
recolocarlo en cada pantalla. Quien prefiera que cada pantalla nazca en la pared, cambia una línea.

### Para mantenerlo

- **Componente:** `ui/anclaje/anclaje_panel.gd` (`AnclajePanel`). Un panel nuevo lo recibe con
  `AnclajePanel.instalar(panel, config, id, proveedor_de_contexto)` y se apunta en `RegistroPaneles.IDS`
  (`ui/anclaje/registro_paneles.gd`) y en `data/anclaje_paneles/`. La lógica pura (paredes, sitio, tamaño,
  imán, qué es «a la vista») está en `CalculoAnclaje` y se prueba en headless
  (`tests/ui/test_calculo_anclaje.gd`).
- **Registro único:** `tests/ui/test_anclaje_paneles.gd` recorre todos los `PanelMenu3D` de una partida y **falla
  si aparece uno sin el componente**. El único panel que queda fuera, a propósito, es el **menú de mano** (el
  de la muñeca: manómetro, caudal, abanico y lectura en vivo): nace en la muñeca y funciona como antes
  (`agarrable = false`). El «asa» del botón «Volver a la pared» (un panelito del propio componente) tampoco
  cuenta como panel de menú.
- **Qué panel es el principal ahora:** `InterfazSesion` le dice al componente si el panel principal hace de
  `menu`, `practica` (mientras se pinta) o `feria` (`establecer_modo_feria()`); la portada lleva su propio panel
  `portada`. Ningún panel se coloca por su cuenta: se borró la colocación antigua (marcadores `PosicionMenu` y
  `PosicionPintando`, `distancia_pausa_*`, la geometría de la portada y `data/panel_practica/` salvo el mapa).
- **Portada sin gafas:** la cámara cinematográfica, con el menú a la vista, se queda mirando el panel de la
  pared (`vista_menu`, `data/portada/`: `mirada_menu_hacia_pieza`, `retroceso_vista_menu_m`).

## Botones y teclas

Todo está en `data/controles/por_defecto.tres` (nada fijo en el código). Con la pistola en
la mano derecha; si el alumno es zurdo, se espeja solo.

| Qué | Con un menú abierto | Pintando (sin menú) | En el ordenador |
|---|---|---|---|
| A (mano de la pistola) | **Aceptar** | Caudal − | Intro (en un menú) / 1 |
| B (mano de la pistola) | **Atrás** | Caudal + | Esc (en un menú) / 2 |
| Joystick de la pistola | **Desplazar listas** y ajustar el valor elegido | Girar la pieza | Z / X (girar) |
| Joystick del mando libre | Desplazar listas y ajustar el valor elegido | Igual (listas del panel apartado) | Flechas |
| Grip del mando libre | Soltar el panel de la pared y llevarlo; soltarlo cerca de su sitio lo acopla | Igual | Rueda pulsada (doble clic: «Volver a la pared») |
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
paneles flotantes se dibujan al 75 % de píxeles). La columna «¿Se mueve?» es la de antes del 18 nov: ahora
todos los paneles menos el menú de mano están anclados a la pared y se sueltan con el grip.

| Menú | Atrás / Aceptar antes | Atrás / Aceptar ahora | ¿Cabía? → ahora | ¿Se desplaza? | Mandos que desplazan (antes → ahora) | ¿Se mueve? |
|---|---|---|---|---|---|---|
| Portada: menú principal (raíz) | — / — (Esc: salir) | — (B/Esc: ¿salir?) / **Entrar** en la opción resaltada | Sí → sí | No hace falta | Ninguno → los dos (cambian la opción) | Antes no → **sí** (grip, con gafas) |
| Portada: ajustes | Atrás / — | Atrás / — (se guardan solos) | Sí, **pero daba un error de script al abrirse** → sí, sin error | No hace falta | Ninguno → los dos | Antes no → **sí** |
| Portada: salir | Cancelar / Salir | Atrás (Cancelar) / Aceptar (Salir) | Sí → sí | No hace falta | — | Antes no → **sí** |
| Portada: ¿activar el modo feria? (nuevo) | — / — | Atrás (No) / Aceptar (Sí) | Sí | No hace falta | — | Sí (como todos) |
| Alumno, pieza y trabajo (sustituidos el 22 nov 2026 por el **asistente de la práctica**, 8 pasos desde el 25 nov: ver arriba) | — | Paso 1 sin Atrás («Menú principal» arriba, con doble confirmación); pasos 2–8: Atrás / Siguiente (Empezar en el resumen) | Sí, los 8 pasos y sus variantes (`tools/comprobar_menus.sh`) | No hace falta (la lista de nombres, con más de 15) | Los dos | Sí |
| Nombre para el tutorial (desde la portada) | — | Atrás (portada; avisa si hay nombre sin aceptar) / Empezar tutorial | Sí | Sí si hiciera falta | Los dos | Sí |
| Antes de pintar (antes «Equipo»: la rutina en 7 pasos, con la mesa de preparación) | Atrás / Empezar | Atrás / Empezar (entre capas: Atrás / Listo) | Sí → sí, en cada uno de los 7 pasos | No hace falta | Libre con su rayo → los dos | Sí |
| Práctica rápida (desde el 25 nov 2026, el asistente con 3 pasos) | **No** / Empezar | Paso 1 sin Atrás («Menú principal» arriba); pasos 2–3: Atrás / Siguiente (Empezar en el resumen) | Sí → sí | No hace falta | — → los dos | Sí |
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

Las medidas de abajo son las del panel **suelto** (a la distancia donde se validó la legibilidad); acoplado a la
pared se agranda para ocupar lo mismo en la vista desde allí (ver «Menús anclados a la pared»).

| Panel | Antes | Ahora | Ojos → panel | Ocupa en la vista |
|---|---|---|---|---|
| Principal (asistente de la práctica, antes de pintar, resultados, tutorial, editor…) | 1,0 × 0,625 m (1280 × 800 px) | **1,1 × 0,79 m** (1408 × 1011 px) | 0,96 m | 54,8° × 45,0° |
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

### El paso «¿Qué trabajo vas a hacer?» (16 nov 2026 – 22 nov 2026)

Sustituido por los pasos «Pintura» y «Producto» del asistente de la práctica (ver «Asistente de la práctica», arriba): los
7 trabajos de `data/trabajos/` (3 fondos y el esmalte de una capa, bicapa, tricapa y el sistema aeronáutico) se pueden
seguir pintando todos (la capa única con sus 4 productos y los 3 sistemas). El modo y la dificultad, que iban en su franja
de abajo, están ahora en el paso «Dificultad».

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
- **Quién la pide:** «Empezar» del asistente de la práctica (desde el 22 nov 2026; antes, el paso 4 del menú) y, desde el 25 nov 2026, el
  de la práctica rápida con «Mezclar en la mesa». (Hasta el 25 nov, la **práctica rápida** no la pedía: su botón
  **Equipo** la abría, sin insistir con «Falta marcar».) El **modo feria** y el **tutorial** no pasan por aquí. En **examen**, sin pistas: se ve la ficha, no las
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
a la vez**. Va, como todos los paneles, **anclado a la pared de la cabina** (panel `practica` de
`data/anclaje_paneles/`: mismo sitio que el menú, algo más pequeño). El alumno lo puede soltar con el grip y
llevarlo donde le vaya bien; se queda donde lo deje (ver «Menús anclados a la pared»). El mapa de calor es de
**192 × 192** texels en el PC y **96 × 96** en las Pico (`lado_mapa_panel_cobertura` en `data/calidad/`),
dibujado en un cuadrado de 330 px de la maqueta (`data/panel_practica/`, `lado_mapa_px`): ver
`docs/rendimiento.md` para lo que cuesta.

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

Distancia de los ojos al panel (con gafas): **desde el 18 nov 2026 es la real a la pared**: de los ojos del
alumno de 1,70 m de pie en su sitio de la cabina (1,59 m de altura) al centro del panel acoplado, **2,09 m** (2,44 m antes del retroceso de 0,8 m)
para todos los paneles anclados (ver «Menús anclados a la pared»); el panel acoplado se agranda en proporción
(`distancia_ref_m` y `factor_tamano` de `data/anclaje_paneles/`) y el comprobador mide con esa distancia y esa
escala. Menú de mano 0,40 m (supuesta, con el brazo flexionado: `PENDIENTE VALIDAR` con gafas). Tamaños de los
paneles sueltos (13 nov 2026, ver arriba): principal 1,1 × 0,79 m (1408 × 1011 px), portada 1,2 × 0,78 m
(1536 × 998), pausa 0,78 × 0,60 m (1138 × 853), menú de mano 0,34 × 0,316 m (1000 × 930); el panel de la
práctica, 0,8 m de ancho.

Resultado del comprobador (el mínimo de cada columna entre todos los controles de ese menú):

| Menú | Ojos → panel | Texto (°) | Título (°) | Botón (°) |
|---|---|---|---|---|
| Portada (inicio, ajustes, salir) | 2,09 m | 1,04 | 2,00 | 2,96 |
| Asistente de la práctica, antes de pintar, práctica rápida, recuperar, repeticiones, tutorial, resultados | 2,09 m | 1,03 | 1,98 | 2,54 |
| Panel de la práctica (pintando) | 2,09 m | 1,02 | 1,96 | 3,33 |
| Pausa (inicio, ajustes, confirmar) | 2,09 m | 1,02 | 1,96 | 3,34 |
| Menú de mano | 0,40 m | 1,27 | — | 2,73 |

Antes del 12 nov: texto de 0,75° en la portada (1,12 m) y 0,86° en el panel principal, y botones de
2,47° (portada) — por debajo de los mínimos. Antes del anclaje (13 nov): panel principal a 0,96 m con texto de
1,22° y botones de 2,99°; portada a 1,12 m (1,04°); pausa a 0,75 m (1,39°). Con la pared a 2,09 m (2,44 m antes del retroceso) el margen es
más estrecho (ver «Menús anclados a la pared»).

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
