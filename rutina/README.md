# rutina/ — la mesa de preparación y los gestos de la rutina física (fase 3d)

**Responsabilidad:** que el alumno **prepare la pintura con las manos** antes de pintar, en un puesto de preparación pegado a la pared izquierda de la cabina (bajo el cartel de titulaciones), y que
lo que haga (cuánto vierte de cada lata, qué mide con la copa) cuente de verdad en la pintura. Diseño completo en
[`docs/propuesta-fase-3d.md`](../docs/propuesta-fase-3d.md); este es el **PR 3d-1** (la mesa, «Mezclar» y «Medir la viscosidad con
la copa»). Purgar, limpiar, probeta, filtro de aire, colar y desengrasar llegan en los PR 3d-2 y 3d-3.

**La mesa es opcional** (25 nov 2026): en el paso «Preparación» del asistente el alumno elige **Mezclar en la mesa** (todo lo de
este README) o **Ya preparada** (sin mesa: ver «Preparación opcional», al final).

No decide qué pasa con la pintura: **cuenta** lo que hace el alumno y lo cuenta por señales. `GestorSesion` (core/) lo convierte en
viscosidad, depósito y defectos. Tampoco sabe de gafas ni de ratón: recibe las manos como `EntradaMano` (`core/tipos/`) de quien se
las dé (el rig de `xr/`, que las fabrica con los mandos o con el ratón), así que **el mismo código decide el resultado con los dos
manejos**.

## Dónde está el puesto

Un solo bloque pegado a la **pared izquierda** de la cabina, **debajo del cartel de titulaciones**: la mesa (con el cubo de purga y el cartón de
pruebas encima), el gancho de la pistola (sobre un poste hasta el suelo) y el sitio reservado del filtro de aire (PR 3d-3). El alumno prepara la mezcla
**de cara al cartel**. Su sitio sale de la pared y del cartel (`Cabina.obtener_punto_cartel()`), no del caballete, y de `data/rutina/`
(`distancia_pared_mesa_m`, `desplazamiento_cartel_m`, `altura_mesa_m`, `posicion_gancho_m`, `sitio_filtro_m`…). Con la pistola en la otra mano el
puesto **no cambia de pared**: solo se espeja el orden de los objetos sobre la mesa y el lado del gancho. Medidas, distancias a la pieza y a la
zona de juego: [`docs/colocacion-cabina.md`](../docs/colocacion-cabina.md). **Rellenar** pintando abre la mesa igual y avisa en el panel de la práctica de
que hay que ir al puesto de la pared (`textos.aviso_relleno`).

## Qué hace el alumno

| Paso | Con los mandos (Pico) | Con ratón y teclado |
|---|---|---|
| **Coger** un bote, el vaso de mezcla, el de recogida o un trapo | Botón de **agarre** (squeeze) con la mano cerca; se suelta soltando (con histéresis); lo soltado vuelve solo a su sitio | **Clic izquierdo** sobre el objeto; otro clic lo suelta |
| **Verter** (bote sobre el vaso; vaso sobre la copa; vaso de recogida sobre el de mezcla) | **Inclinar la muñeca**: cuánto cae depende del ángulo y del tiempo; un recipiente más vacío pide más inclinación; el mando vibra | **Rueda** inclina (5° por muesca); **Mayús + rueda** sube y baja la mano |
| **Tapar el orificio** de la copa (sobre su trípode) | La mano libre justo debajo del orificio (a menos de 4 cm) | **T** (tapa / destapa) |
| **Llenar la copa** | Con el orificio tapado, verter el vaso en la copa hasta que **rebose por el canal** | Clic en el vaso, rueda sobre la copa |
| **Llenar el depósito de la pistola** | Con la pistola colgada del gancho (o en la mano), **verter el vaso** en la boca de su depósito: el mismo gesto de inclinar la muñeca; lo que no cabe o cae fuera se derrama | Clic en el vaso, **rueda** para inclinar sobre el depósito (Mayús + rueda para subir la mano a su boca) |
| **Medir** | **Soltar la mano** del orificio con la copa llena hasta rebosar: el cronómetro (grande, de pie sobre la copa) **arranca solo** y **se para solo** al vaciarse. El gatillo no interviene. Soltar sin llenarla no mide («Llena la copa hasta que rebose»); volver a tapar mientras mide la anula («Medición anulada, vuelve a llenar»). No vale si se sigue vertiendo mientras mide | **T** otra vez (destapa) |
| **Devolver** los 100 ml | Volcar el vaso de recogida en el de mezcla (si no, se descuentan de la mezcla; `devolver_copa_sola` en `data/rutina/`) | Clic en el vaso de recogida, rueda sobre el vaso |
| **Empezar la mezcla de nuevo** | Pulsador de la mesa: bajar el mando sobre la seta, o agarre/gatillo junto a ella, o rayo + gatillo | Clic sobre la seta o **R** |

La temperatura del taller (al azar entre 15 y 25 °C en cada intento) se ve en el **termómetro** del cuadro de la mesa.

## Cómo está hecho

| Fichero | Qué es |
|---|---|
| `controlador_rutina.gd` | `ControladorRutina` (Node3D): la mesa, sus objetos y el bucle de gestos. `abrir()` / `cerrar()` / `procesar()` (los tests le dan gestos sintéticos) |
| `agarre_objetos.gd` | `AgarreObjetos`: coger y soltar sin física (umbral con histéresis, radio, desfase de la mano, vuelta al sitio) |
| `vertido.gd` | `Vertido`: inclinación → caudal; punto por donde sale el líquido |
| `vaso_mezcla.gd` | `VasoMezcla`: un recipiente con mezcla (vaso de mezcla, copa, vaso de recogida): ml de cada componente, derrame, y nivel a partir del volumen con su **forma real** (tramos de tronco de cono) |
| `modelos_mesa.gd` | `ModelosMesa`: las formas (botes con tapa y asa, botellas, vaso con escalas (escalera de relaciones y regla de diluyente), copa Ford 4 con trípode, pulsador, soporte de la pistola, niveles con su anillo, avisos de la copa, nivel del depósito) y sus textos |
| `escalas_vaso.gd` | `EscalasVaso`: la escalera del vaso (relaciones 1 : 1 a 5 : 1 con la base a n partes, el endurecedor a n + 1 y la regla de diluyente), sus alturas a partir de la forma real del vaso y qué escalón pide cada ficha |
| `fuente_segmentos.gd` | `FuenteSegmentos`: letras de segmentos (como una calculadora) para rotular las escalas con 4–14 triángulos por cifra (con la fuente del sistema cuestan 20–30) |
| `guia_rutina.gd` | `GuiaRutina`: en qué paso está el alumno, deducido de lo que ya ha hecho (la guía del cuadro de la mesa) |
| `liquido_vaso.gdshader` | El líquido del vaso cónico: ensancha el cilindro con el nivel (un parámetro por instancia, sin tocar el material) |
| `modelo_mezcla.gd` | `ModeloMezcla`: de la mezcla a una **viscosidad** (ley de dilución, endurecedor y temperatura) |
| `copa_viscosidad.gd` | `CopaViscosidad`: máquina de estados de la copa sobre su trípode (orificio tapado, llenado hasta rebosar, al soltar llena el cronómetro arranca solo, se para solo al vaciarse; soltar a medias o volver a tapar avisan por `aviso_pedido`) |
| `carton_pruebas.gd` | `CartonPruebas`: el cartón de la prueba de abanico (una `FichaPieza` de `data/rutina/carton_pruebas.tres`), pintado con `SuperficiePintable` de paint/; cuenta las pruebas (distancia, ángulo, ml) y si la mancha sale torcida |
| `trapo_antiestatico.gd` | `TrapoAntiestatico`: lo que cubre el trapo antiestático de la cara de la pieza (puntos de su malla), con la misma regla de contacto que el trapo de la pistola |
| `colocacion_puesto.gd` | `ColocacionPuesto`: lógica pura de **dónde está el puesto** (marco a partir de la pared y del cartel, sitio del gancho y del filtro, lo que ocupa en el suelo, de pie y alcance de cada mano); la usan `core/principal.gd` y los tests |
| `mallas_simples.gd` | `MallasSimples`: junta cajas, cilindros, rectángulos y textos (enrollados en un cilindro si hace falta) en una sola malla con color por vértice |

En otros módulos (la interfaz pública de cada uno, no sus nodos):

- `core/tipos/`: `ConfiguracionRutina` (la ficha), `EstadoRutina` (lo que pasó en el intento), `EntradaMano`.
- `core/gestor_sesion.gd`: pide la mesa (`pedir_mesa`), recibe lo que cuenta (`registrar_mezcla`, `registrar_medida`), decide quién pide la
  rutina (`rutina_pedida`), «Rellenar» (`abrir_relleno` / `cerrar_relleno`) y manda el estado a gun/, paint/ y evaluation/
  (`EventBus.rutina_aplicada`).
- `xr/`: `RigAlumno.entrada_mano()` (mandos o ratón), `xr/manos_escritorio.gd` (el adaptador del ratón; con el trapo antiestático, la mano va
  pegada a la pieza: `consulta_punto_frotado`).
- `pieces/` y `paint/`: el cartón de pruebas se genera con `CatalogoPiezas.generar()` y se pinta con `SuperficiePintable` (su interfaz pública:
  `inicializar`, `depositar`, `reiniciar`), sin escuchar el bus: solo mientras la mesa está abierta.
- `gun/`: depósito de la pistola (`establecer_deposito_ml`, `establecer_colgada`) y su **barra de nivel** (`BarraNivelDeposito`, que sustituye al anillo
  que la mesa dibujaba en la boca de la taza); lo que el alumno vierte en él llega por `EstadoRutina.deposito_ml` al empezar y por
  `EventBus.deposito_rellenado` al rellenar; con la mesa abierta, la barra enseña lo vertido (`deposito_cambiado` → `Pistola.mostrar_nivel_mesa`).
- `paint/` y `evaluation/`: la viscosidad de la mezcla entra en el modelo de viscosidad que ya había; causas y defectos en el informe.
- `core/principal.gd`: conecta todo (la mesa se ve/oculta con `GestorSesion.mesa_cambiada`, la pistola cuelga del gancho, el rig da
  las manos, la cámara de escritorio se acerca a la mesa). Calcula el marco del puesto con `ColocacionPuesto.marco(cabina.obtener_punto_cartel(), …)`.

## Qué pasa con lo que hace el alumno

- **Viscosidad de la mezcla** = la de la ficha × ley de dilución × endurecedor × temperatura (`data/rutina/README.md`). Con la mezcla de la
  ficha a 20 °C, exactamente la de la ficha (error cero → ningún defecto).
- **Mucho diluyente** (pocos segundos de copa): el umbral de descuelgue baja con el modelo de hoy (`AjustesPintura.factor_viscosidad_descuelgue`):
  descuelga antes, proporcional al error. **Poco diluyente o frío** (más segundos que el máximo de la ficha): más piel de naranja
  (`AjustesPintura.factor_viscosidad_piel_naranja`, en el dibujo y en el detector). La causa sale en el informe con el vocabulario del libro:
  *«la mezcla estaba muy diluida (11,2 s de copa; la ficha pide 12–16 s): descuelga antes»*, *«viscosidad alta (19,4 s; …): mala atomización»*.
- **Endurecedor** mal dosificado: cambia un poco la viscosidad y sale **solo como aviso** en el informe (no se dibuja).
- **Llenar el depósito**: el vaso **ya no pasa solo** al depósito de la pistola: el alumno lo vierte a mano. **Solo lo que llega a la taza es pintura
  disponible**; lo que no cabe (600 ml) o cae fuera es **derrame**; lo que queda en el vaso se ve y se anota (*«te sobraron X ml en el vaso»*). Sin llenarlo,
  la pistola echa **solo aire**; si se llena de menos, se acaba antes → zonas sin cubrir con la causa *«te quedaste sin pintura: echaste X ml en el
  depósito y la pieza pedía unos Y ml»*. **«Rellenar»** abre la mesa pintando, con el reloj en marcha, y usa el mismo gesto (solo cabe lo que falta).
- **Niveles:** Fácil con ayuda visual (marca de la relación en el vaso, cifras, zona verde del cronómetro) y sin restar nota; Medio sin ayuda y
  con la nota suavizada por `data/dificultad/`; Difícil y examen, sin ayudas.
- El modo feria y el tutorial **no piden la rutina**: el equipo sale como dice la ficha. La práctica rápida lleva el paso «Preparación» de su asistente.

## El nivel se lee siempre (arreglos de la mesa, 18 nov 2026, 2.ª tanda)

Con pintura blanca no se veía hasta dónde llegaba el líquido. Ahora, **sea cual sea el color del producto**:

- el líquido de la rutina (vaso, copa, vaso de recogida y el chorro) es **gris azulado oscuro** (`color_liquido` de `data/rutina/`);
  el color del producto sigue en la etiqueta del bote, en la mancha del cartón y en el chorro de la purga. Es **opaco**, no translúcido: la mesa solo
  admite un objeto con transparencia a la vez (el vidrio del vaso);
- un **anillo fino** sobre la superficie (amarillo; **verde con la copa llena**) y el **borde de las bocas marcado** (vaso, copa y su canal
  del rebosadero y vaso de recogida). El **depósito de la pistola** ya no lleva anillo en su boca (quedaba como un círculo suelto junto a la
  pistola): lo enseña la **barra de nivel** de la pistola (gun/), pegada a la taza y paralela a su eje, verde, amarilla o roja (umbrales en
  `data/ajustes_pistola/`), también pintando. El **chorro** que la llena cae **vertical** (la del mundo) y **dentro de su boca** aunque la pistola
  esté inclinada;
- en la copa, la **zona del orificio se ilumina** mientras una mano lo tapa y, **llena, se ve el exceso en el canal** y el hilo que cae a la bandeja con el
  mismo tono. Las mallas de cada estado están hechas de antes y solo se cambia de una a otra (nada se rehace en el fotograma).

## El vaso medidor: la escalera de relaciones y la regla de diluyente

Es el diseño de los vasos medidores de taller con escalera (Mafer, Würth, Novol). **Una parte fija** (70 ml: la del segundo componente, el endurecedor) y las
relaciones **1 : 1 a 5 : 1**. Para la relación *n* : 1, la **base** (primer componente) se vierte hasta la línea de **n partes** (el número de la izquierda) y el
**endurecedor** (segundo componente) hasta la de **n + 1 partes** (el número de la derecha); la línea del segundo componente de una relación es la del primero de
la siguiente: los escalones de una escalera, así que se aprende **contando** (3 : 1 = base hasta el 3, endurecedor hasta el 3 de la derecha: 210 → 280 ml). A la
derecha de cada relación, la **regla de diluyente** («medición para diluyente»): marcas cada 5 % (de 5 a 30 %) del volumen base + endurecedor desde la línea del
segundo componente, con número en el 10 y el 20 y marcas **extra** para las fichas que piden otro %: 2 : 1 con el 33,3 % (el 2 : 1 : 1 del esmalte) y 4 : 1 con el
50 % (el wash primer). Más la **escala de ml** (cada 50, números cada 100).

Las alturas salen del volumen en función de la altura del vaso (`VasoMezcla.altura_de_ml`), no a ojo: la escalera vale para cualquier forma de vaso. Todo está
en `data/rutina/` (`PENDIENTE VALIDAR (Fede)`) y va sobre tiras de papel claro (se lee con el líquido oscuro detrás). El vaso es **alto y estrecho** (Ø 5,4 → 7,2 cm,
24 cm de alto, 700 ml) para que las marcas de 5 % queden a ≥ 3,5 mm (con el vaso de antes eran 2 mm y no se leían). Los números son de segmentos
(`FuenteSegmentos`) para no gastar triángulos. **En Fácil** se ilumina el escalón de la ficha y su marca de diluyente (amarillo; verde al llegar a la marca que
toca); en **Medio, Difícil y examen**, nada: solo lo impreso. Las bases sin endurecedor usan la escala de ml.

## Coger la pistola: que se vea y se entienda

- **Bola en cada mando** (1,2 cm, translúcida por tramado): azul sin nada al alcance, **verde con algo al alcance de esa mano**, y el mando da **un pulso corto**
  al pasar a tenerlo; con un objeto en la mano se oculta. Sin gafas solo lleva bola la mano del ratón.
- **Zona de agarre de la pistola**: la pistola colgada se coge a **15 cm** de su punto (`radio_agarre_pistola_m`, el doble que los demás objetos) y esa
  zona se ve como una esfera tenue alrededor del gancho, **más clara cuando la mano que puede cogerla está dentro**. Sin gafas no se dibuja.
- **Cartel sobre el gancho**: *«Mano de la pistola: DERECHA — acércala al gancho y aprieta el agarre»* (con gafas) o *«Pistola: pulsa la tecla G»* (sin ellas);
  el gancho y el cartel cambian de lado con la mano de la pistola. Con la otra mano, apretar el agarre junto a la pistola avisa en el mismo cartel
  *«¡Con esa mano no! La pistola se coge con la mano DERECHA»* durante 3 s y vibra el mando de esa mano.
- La pistola **cuelga con la taza hacia arriba** (antes, con la boquilla hacia abajo): así se llena el depósito colgada. El gancho está a 50 cm del centro de la
  mesa del puesto de la pared, a 95 cm de altura (antes 1,15 m): desde donde se trabaja (1,70 m), la mano de la pistola llega a él y a la boca de la taza con el
  alcance de data/rutina/ (`tests/rutina/test_rutina_escena.gd`, con `ColocacionPuesto`).
- **Arreglo**: coger la pistola con el mando la volvía a colgar al instante (cambiar el anclaje del rig dispara «colgar si hace falta», que no miraba si
  estaba en la mano). `core/principal.gd` ya no la cuelga mientras la lleva una mano.

## La guía del cuadro de la mesa

El cuadro (30 × 28 cm, al fondo de la mesa; no pasa de la altura del de antes para no tapar los paneles de la pared) dice **en qué paso estás y qué toca**: un título corto y una línea de qué hacer. **No es una lista de casillas**:
el paso se **deduce de lo que ya has hecho** (`GuiaRutina`: mezclar → viscosidad → [ajustar] → llenar el depósito → purgar → prueba de abanico → [limpiar
la boquilla] → trapo antiestático → listo; el primero que falta), sin pulsar nada, y **no bloquea ni obliga a un orden**. **Fácil**: título y qué hacer; **Medio**: solo el título;
**Difícil y examen**: sin guía. Los textos están en `data/rutina/` (`guia_pasos`).

## Presupuesto de dibujo (Pico: Android, Mobile, sin post-procesado pesado)

Mallas sencillas fusionadas (color por vértice), materiales sin sombreado, sin texturas (salvo el cartón de pruebas, que pinta paint/), luces, sombras, partículas ni
fluidos (los niveles son discos y bandas, y el chorro es un solo cilindro compartido). **Un solo objeto con transparencia** (el vidrio del vaso de
mezcla): las bolas de las manos y la zona de agarre de la pistola van en **un solo multimalla** con transparencia por tramado (pasada opaca); los textos 3D
también. Peor caso medido (`tests/rendimiento/test_coste_escena_pico.gd`, 25 nov 2026, con el cartón, el trapo antiestático, su pulsador y la barra de nivel
de la pistola): **18 mallas más** que el menú de hoy (tope 18), **2.999 triángulos más** (tope 3.000), **7 materiales más** (tope 7) y **11 textos 3D** (tope 11:
la guía, el cartel del gancho, el cronómetro, el cartel de «Cartón nuevo»…). Para caber, el cartón es una malla de 48 triángulos (la pintura va por
texels), el pulsador «Cartón nuevo» es uno sencillo (la mitad de triángulos) y la barra de nivel es una sola malla con un material. Para caber hubo que quitar el número de serie de la copa y la línea
«PINTURA» de la etiqueta del bote, y los rótulos del vaso son de segmentos; el líquido del vaso de recogida va en la malla del propio vaso (una por escalón de nivel). En cada fotograma solo se mueven mallas: lo que cambia se avisa y se escribe en los textos como
mucho 10 veces por segundo (`periodo_avisos_mesa_s`) y la vibración se repite cada 0,1 s (`docs/rendimiento.md`, «Mesa: coger y verter»). **Pintando no se dibuja nada**: la mesa se oculta al empezar
la cuenta atrás. Lo vigila `tests/rendimiento/test_coste_escena_pico.gd`; las medidas, en `docs/rendimiento.md`.

La mesa se construye con código (mallas simples), **no está horneada en la malla de la cabina** como decía la propuesta (no hay Blender en este
entorno): hornearla en la cabina es una mejora posterior que dejaría el coste de dibujo de la mesa aún más bajo.

## Preparación opcional, copa automática, trapo antiestático, cartón de pruebas y barra de nivel (PR A, 25 nov 2026)

**La mesa es opcional.** Paso «Preparación» del asistente (`docs/menus.md`): **Mezclar en la mesa** (todo lo de arriba) o **Ya preparada**. Con «Ya
preparada» la mesa no se abre y el intento empieza con una **preparación perfecta**: la mezcla de la ficha (relación y diluyente recomendado) a la
temperatura de las fichas (sale exactamente su viscosidad), medida con la copa, el depósito **lleno** con ella, la pistola **limpia y purgada**, la boquilla
limpia, la prueba de abanico hecha y la pieza **limpia y antiestática**: ningún defecto de preparación. **Todo el estado de la preparación está en un único
sitio**, `EstadoRutina` (`core/tipos/`): la mesa lo rellena con lo que cuenta `rutina/` y «Ya preparada», con `EstadoRutina.preparar_perfecta()`; gun/,
paint/ y evaluation/ lo leen sin saber de dónde viene (solo el informe lo dice). Pintando, **«Rellenar»** con la pintura ya preparada repone el depósito
lleno al momento: `EstadoRutina.reponer_deposito()` (el punto de reposición que usará «Repetir con la misma mezcla» en el PR B).

**Copa Ford automática** (`CopaViscosidad`): tapar con la mano libre → verter hasta que rebose → **soltar**: el cronómetro arranca solo y se para solo
al vaciarse la copa (el tiempo es el del modelo de viscosidad de siempre: `ModeloMezcla`, temperatura y proporción; la física no ha cambiado). El gatillo
no interviene. Se ve **grande** (5 cm de cifra, `alto_letra_cronometro_m`) de pie sobre la copa, amarillo mientras corre.

**Trapo antiestático** (amarillo, en la tapa junto al trapo con disolvente): se coge y se pasa por la cara de la pieza hasta cubrir el 80 %
(`cobertura_antiestatico`, medido en 300 puntos de la cara, a 6 cm del trapo). Es el **último paso** de la guía y entra en la lista de «hecho» de «Antes de
pintar» (se marca solo). **Sin pasarlo, la pieza lleva polvo**: se suma una carga de 0,3 (`polvo_sin_antiestatico`) al modelo de motas que ya existía
(`EstadoRutina.carga_suciedad`), que no baja al pintar; la causa del informe lo dice («pieza sin pasar el trapo antiestático»). Sin gafas: clic en el
trapo, la mano se pega a la pieza donde apunta el ratón y se arrastra.

**Cartón de pruebas** (sustituye a la probeta de papel): una pieza plana de 40 × 30 cm de `data/rutina/carton_pruebas.tres` (una `FichaPieza`, fuera de
`data/piezas/` para que no salga en el asistente), de pie al fondo de la mesa, que se pinta con el **mismo sistema de pintura** que la pieza
(`SuperficiePintable` de paint/, con la asimetría de la boquilla sucia): se ve el tamaño y la forma real del abanico a la distancia a la que se dispara.
Es opcional y el pulsador **«Cartón nuevo»** lo deja en blanco. Solo se pinta mientras la mesa está abierta (al cerrarla se libera: pintando la pieza no
cuesta nada; al abrirla se hornea su geometría, 256 × 256 texels, unos 50 ms). Se ha **borrado** la probeta (`probeta_abanico.gd`: su rejilla de
64 × 32, el cálculo en otro hilo y su textura). La «mancha torcida» del informe sale ahora de la asimetría de la boquilla (`desviacion_mancha_torcida`).

## Probarlo sin gafas

`docs/como-ejecutar.md`: ▶ de `core/principal.tscn`, elegir alumno, pieza, pintura y equipo y, en «Preparación», **Mezclar en la mesa**; en **«Antes de pintar»** aparece la mesa y la cámara
se acerca a ella. Coger una lata (clic), inclinarla con la rueda sobre el vaso, Mayús + rueda para subirla…

## Tests

`tests/rutina/`: ficha y datos, vertido, mezcla y viscosidad, agarre, copa, controlador con gestos sintéticos (también con el adaptador del
ratón), depósito de la pistola, consecuencias en pintura e informe, flujo de la sesión y escena principal; y, de los arreglos de la 2.ª tanda,
`test_escalas_vaso.gd`, `test_nivel_legible.gd`, `test_coger_pistola.gd`, `test_deposito_fisico.gd` y `test_guia_rutina.gd`; de la preparación opcional,
`test_preparacion_opcional.gd` («ya preparada» = preparación perfecta, reposición, trapo antiestático, chorro vertical, cartón) y `tests/test_barra_nivel_deposito.gd` (con `gestos_mesa.gd`, los
gestos sintéticos que usan). Presupuesto:
`tests/rendimiento/test_coste_escena_pico.gd`. La feria sigue como hoy: `tests/feria/test_feria_sin_rutina.gd`.

## PR 3d-2: purgar y limpiar la pistola, prueba de abanico y motas

Todo con las manos y con el mismo código con mandos y con ratón (`EntradaMano`). Diseño: `docs/propuesta-fase-3d.md`, pasos 3 y 4; en qué se aparta, al final.

| Paso | Con los mandos | Con ratón y teclado |
|---|---|---|
| **Coger la pistola** del gancho | Mano de la pistola cerca del gancho + **agarre** | Tecla **G** (también la cuelga) |
| **Purgar** | Apuntar la boquilla al **cubo** (a menos de 25 cm) y **gatillo**: el chorro baja el residuo de la pistola (1,9 ml = 1/e; ~2,5 s) | Apuntar y clic |
| **Limpiar la boquilla** | Con la boquilla en el cubo, **girar la muñeca** 720° (acumulado; se puede soltar y volver) | La **rueda** (30° por muesca) con la boquilla en el cubo |
| **Limpiar la pistola** | Coger el **trapo con disolvente** y frotar la boquilla (50 cm, a menos de 6 cm) | Clic en el trapo y **arrastrar** sobre la boquilla |
| **Prueba de abanico** | Una pasada o un disparo corto sobre el **cartón de pruebas** a 8–20 cm | Apuntar al cartón y clic |

| Fichero | Qué es |
|---|---|
| `purga_pistola.gd` | `PurgaPistola`: ml y segundos que van al cubo (el eje de la boquilla corta la boca) y ml fuera; avisa si se dispara a la pieza |
| `limpieza_pistola.gd` | `LimpiezaPistola`: giro acumulado de la boquilla en el cubo y camino frotado con el trapo (solo tocando la boquilla; deprisa cuenta la mitad) |

`ControladorRutina` añade el cubo, el cartón de pruebas (desde el 25 nov 2026; antes, la probeta de papel), el trapo, el objeto «pistola», la barra de
«limpio» (Fácil) y el chorro de la purga; recibe la telemetría de la pistola por `procesar_pistola()` (la conecta `core/principal.gd`) y avisa por
`purga_cambiada`, `limpieza_cambiada`, `probeta_cambiada`, `pistola_cogida` y `pistola_soltada`. `GestorSesion` lo anota en el `EstadoRutina`
(`registrar_purga`, `registrar_limpieza`, `registrar_probeta`).

**Qué pasa con lo que hace el alumno**

- **Residuo** = `exp(−ml al cubo ÷ ml_purga)`; con la pistola sin limpiar hace falta purgar el doble hasta frotarla con el trapo. La **carga de suciedad** `s`
  con la que se pinta es ese residuo, que sigue bajando con la pintura que sale; saca **motas** en los sitios con `u < s` (`paint/`, `SitiosDefectos`;
  `docs/propuesta-fase-3d.md`, 3.6). Purga buena (0,05) → casi ninguna; sin purgar → motas en las primeras pasadas.
- **Boquilla sucia**: sembrada al azar (1 de cada 4 en Medio y Difícil, nunca en Fácil) o por venir sin limpiar de la capa anterior de un sistema (**cualquier nivel**):
  el abanico sale torcido (asimetría 20–40 %). El cartón lo enseña; limpiar la boquilla (720°) lo arregla y deja el cartón en blanco.
- **Después de pintar la pistola queda sucia** (restos del producto y boquilla sin limpiar): la **capa siguiente de un sistema** empieza así si no la limpia en la
  mesa (hace falta purgar el doble). **Entre intentos («Repetir») y con un alumno nuevo la pistola llega limpia** (decisión de Fede, 18 nov). En
  resultados, el botón **«Limpiar la pistola»** y su aviso («en el taller, la siguiente pintura saldría con motas») son lo que se hace al terminar; no cambian la
  nota ni el informe. `GestorSesion._ensuciar_pistola()`, `limpiar_pistola_al_terminar()`.
- Niveles: Fácil, barra de «limpio» en el cubo y sin restar; Medio, aviso «¿Has purgado la pistola?» (una vez por capa, en
  aprendizaje); Difícil y examen, nada. Presupuesto (`tests/rendimiento/`): **+16 mallas, ~+1.450 triángulos, 6 materiales** y 1 textura de 8 KB.

**En qué se aparta de la propuesta**: `docs/propuesta-fase-3d.md`, «PR 3d-2: lo que se hizo…».
