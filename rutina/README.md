# rutina/ — la mesa de preparación y los gestos de la rutina física (fase 3d)

**Responsabilidad:** que el alumno **prepare la pintura con las manos** antes de pintar, en un puesto de preparación pegado a la pared izquierda de la cabina (bajo el cartel de titulaciones), y que
lo que haga (cuánto vierte de cada lata, qué mide con la copa) cuente de verdad en la pintura. Diseño completo en
[`docs/propuesta-fase-3d.md`](../docs/propuesta-fase-3d.md); este es el **PR 3d-1** (la mesa, «Mezclar» y «Medir la viscosidad con
la copa»). Purgar, limpiar, probeta, filtro de aire, colar y desengrasar llegan en los PR 3d-2 y 3d-3.

No decide qué pasa con la pintura: **cuenta** lo que hace el alumno y lo cuenta por señales. `GestorSesion` (core/) lo convierte en
viscosidad, depósito y defectos. Tampoco sabe de gafas ni de ratón: recibe las manos como `EntradaMano` (`core/tipos/`) de quien se
las dé (el rig de `xr/`, que las fabrica con los mandos o con el ratón), así que **el mismo código decide el resultado con los dos
manejos**.

## Dónde está el puesto

Un solo bloque pegado a la **pared izquierda** de la cabina, **debajo del cartel de titulaciones**: la mesa (con el cubo de purga y la probeta
encima), el gancho de la pistola (unido a la pared por un brazo) y el sitio reservado del filtro de aire (PR 3d-3). El alumno prepara la mezcla
**de cara al cartel**. Su sitio sale de la pared y del cartel (`Cabina.obtener_punto_cartel()`), no del caballete, y de `data/rutina/`
(`distancia_pared_mesa_m`, `desplazamiento_cartel_m`, `altura_mesa_m`, `posicion_gancho_m`, `sitio_filtro_m`…). Con la pistola en la otra mano el
puesto **no cambia de pared**: solo se espeja el orden de los objetos sobre la mesa y el lado del gancho. Medidas, distancias a la pieza y a la
zona de juego: [`docs/colocacion-cabina.md`](../docs/colocacion-cabina.md). **Rellenar** pintando abre la mesa igual y avisa en el panel de la práctica de
que hay que ir al puesto de la pared (`textos.aviso_relleno`).

## Qué hace el alumno

| Paso | Con los mandos (Pico) | Con ratón y teclado |
|---|---|---|
| **Coger** un bote, el vaso de mezcla o el de recogida | Botón de **agarre** (squeeze) con la mano cerca; se suelta soltando (con histéresis); lo soltado vuelve solo a su sitio | **Clic izquierdo** sobre el objeto; otro clic lo suelta |
| **Verter** (bote sobre el vaso; vaso sobre la copa; vaso de recogida sobre el de mezcla) | **Inclinar la muñeca**: cuánto cae depende del ángulo y del tiempo; un recipiente más vacío pide más inclinación; el mando vibra | **Rueda** inclina (5° por muesca); **Mayús + rueda** sube y baja la mano |
| **Tapar el orificio** de la copa (sobre su trípode) | La mano libre justo debajo del orificio (a menos de 4 cm) | **T** (tapa / destapa) |
| **Llenar la copa** | Con el orificio tapado, verter el vaso en la copa hasta que **rebose por el canal** | Clic en el vaso, rueda sobre la copa |
| **Medir** | Retirar la mano: sale el hilo; **gatillo de la otra mano** arranca el cronómetro y lo para al cortarse el hilo. Vale si rebosó, estuvo tapado ≥ 1 s antes de soltar y no se siguió vertiendo | **Espacio** |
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
| `modelos_mesa.gd` | `ModelosMesa`: las formas (botes con tapa y asa, botellas, vaso con escalas, copa Ford 4 con trípode, pulsador) y sus textos |
| `liquido_vaso.gdshader` | El líquido del vaso cónico: ensancha el cilindro con el nivel (un parámetro por instancia, sin tocar el material) |
| `modelo_mezcla.gd` | `ModeloMezcla`: de la mezcla a una **viscosidad** (ley de dilución, endurecedor y temperatura) |
| `copa_viscosidad.gd` | `CopaViscosidad`: máquina de estados de la copa sobre su trípode (orificio tapado, llenado hasta rebosar, hilo, cronómetro, medida válida o no) |
| `colocacion_puesto.gd` | `ColocacionPuesto`: lógica pura de **dónde está el puesto** (marco a partir de la pared y del cartel, sitio del gancho y del filtro, lo que ocupa en el suelo, de pie y alcance de cada mano); la usan `core/principal.gd` y los tests |
| `mallas_simples.gd` | `MallasSimples`: junta cajas, cilindros, rectángulos y textos (enrollados en un cilindro si hace falta) en una sola malla con color por vértice |

En otros módulos (la interfaz pública de cada uno, no sus nodos):

- `core/tipos/`: `ConfiguracionRutina` (la ficha), `EstadoRutina` (lo que pasó en el intento), `EntradaMano`.
- `core/gestor_sesion.gd`: pide la mesa (`pedir_mesa`), recibe lo que cuenta (`registrar_mezcla`, `registrar_medida`), decide quién pide la
  rutina (`rutina_pedida`), «Rellenar» (`abrir_relleno` / `cerrar_relleno`) y manda el estado a gun/, paint/ y evaluation/
  (`EventBus.rutina_aplicada`).
- `xr/`: `RigAlumno.entrada_mano()` (mandos o ratón), `xr/manos_escritorio.gd` (el adaptador del ratón).
- `gun/`: depósito de la pistola (`establecer_deposito_ml`, `establecer_colgada`).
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
- **Mezclar de menos**: toda la mezcla del vaso pasa sola al depósito de la pistola; si se acaba, **sale solo aire** → zonas sin cubrir con la
  causa *«te quedaste sin pintura: mezclaste X ml y la pieza pedía unos Y ml»*. **«Rellenar»** abre la mesa pintando, con el reloj en marcha.
- **Niveles:** Fácil con ayuda visual (marca de la relación en el vaso, cifras, zona verde del cronómetro) y sin restar nota; Medio sin ayuda y
  con la nota suavizada por `data/dificultad/`; Difícil y examen, sin ayudas.
- La práctica rápida (salvo el botón «Rutina»), el modo feria y el tutorial **no piden la rutina**: el equipo sale como dice la ficha.

## Presupuesto de dibujo (Pico: Android, Mobile, sin post-procesado pesado)

Mallas sencillas fusionadas (color por vértice), materiales sin sombreado, sin texturas (salvo la probeta), luces, sombras, partículas ni
fluidos (los niveles son cilindros escalados y el chorro es un solo cilindro compartido). **Un solo objeto con transparencia** (el vaso de
mezcla); los textos 3D van en la pasada opaca. En cada fotograma solo se mueven mallas: lo que cambia se avisa y se escribe en los textos como
mucho 10 veces por segundo (`periodo_avisos_mesa_s`) y la vibración se repite cada 0,1 s (`docs/rendimiento.md`, «Mesa: coger y verter»). **Pintando no se dibuja nada**: la mesa se oculta al empezar
la cuenta atrás. Lo vigila `tests/rendimiento/test_coste_escena_pico.gd`; las medidas, en `docs/rendimiento.md`.

La mesa se construye con código (mallas simples), **no está horneada en la malla de la cabina** como decía la propuesta (no hay Blender en este
entorno): hornearla en la cabina es una mejora posterior que dejaría el coste de dibujo de la mesa aún más bajo.

## Probarlo sin gafas

`docs/como-ejecutar.md`: ▶ de `core/principal.tscn`, elegir alumno, pieza y trabajo; en **«Antes de pintar»** aparece la mesa y la cámara
se acerca a ella. Coger una lata (clic), inclinarla con la rueda sobre el vaso, Mayús + rueda para subirla…

## Tests

`tests/rutina/`: ficha y datos, vertido, mezcla y viscosidad, agarre, copa, controlador con gestos sintéticos (también con el adaptador del
ratón), depósito de la pistola, consecuencias en pintura e informe, flujo de la sesión y escena principal. Presupuesto:
`tests/rendimiento/test_coste_escena_pico.gd`. La feria sigue como hoy: `tests/feria/test_feria_sin_rutina.gd`.

## PR 3d-2: purgar y limpiar la pistola, prueba de abanico y motas

Todo con las manos y con el mismo código con mandos y con ratón (`EntradaMano`). Diseño: `docs/propuesta-fase-3d.md`, pasos 3 y 4; en qué se aparta, al final.

| Paso | Con los mandos | Con ratón y teclado |
|---|---|---|
| **Coger la pistola** del gancho | Mano de la pistola cerca del gancho + **agarre** | Tecla **G** (también la cuelga) |
| **Purgar** | Apuntar la boquilla al **cubo** (a menos de 25 cm) y **gatillo**: el chorro baja el residuo de la pistola (1,9 ml = 1/e; ~2,5 s) | Apuntar y clic |
| **Limpiar la boquilla** | Con la boquilla en el cubo, **girar la muñeca** 720° (acumulado; se puede soltar y volver) | La **rueda** (30° por muesca) con la boquilla en el cubo |
| **Limpiar la pistola** | Coger el **trapo con disolvente** y frotar la boquilla (50 cm, a menos de 6 cm) | Clic en el trapo y **arrastrar** sobre la boquilla |
| **Prueba de abanico** | Una pasada o un disparo corto sobre la **probeta** a 8–20 cm | Apuntar a la probeta y clic |

| Fichero | Qué es |
|---|---|
| `purga_pistola.gd` | `PurgaPistola`: ml y segundos que van al cubo (el eje de la boquilla corta la boca) y ml fuera; avisa si se dispara a la pieza |
| `limpieza_pistola.gd` | `LimpiezaPistola`: giro acumulado de la boquilla en el cubo y camino frotado con el trapo (solo tocando la boquilla; deprisa cuenta la mitad) |
| `probeta_abanico.gd` | `ProbetaAbanico`: la mancha en una rejilla de 64 × 32, con **el mismo modelo de depósito** (`ModeloPulverizacion` con la asimetría) y **en otro hilo** (`TareaSegundoPlano`, un lote cada 0,2 s); mide si sale torcida (reparto desigual entre sus dos lados) y cuenta las pruebas |

`ControladorRutina` añade el cubo, la probeta (papel con su soporte y una textura de 64 × 32 = 8 KB), el trapo, el objeto «pistola», la barra de
«limpio» (Fácil) y el chorro de la purga; recibe la telemetría de la pistola por `procesar_pistola()` (la conecta `core/principal.gd`) y avisa por
`purga_cambiada`, `limpieza_cambiada`, `probeta_cambiada`, `pistola_cogida` y `pistola_soltada`. `GestorSesion` lo anota en el `EstadoRutina`
(`registrar_purga`, `registrar_limpieza`, `registrar_probeta`).

**Qué pasa con lo que hace el alumno**

- **Residuo** = `exp(−ml al cubo ÷ ml_purga)`; con la pistola sin limpiar hace falta purgar el doble hasta frotarla con el trapo. La **carga de suciedad** `s`
  con la que se pinta es ese residuo, que sigue bajando con la pintura que sale; saca **motas** en los sitios con `u < s` (`paint/`, `SitiosDefectos`;
  `docs/propuesta-fase-3d.md`, 3.6). Purga buena (0,05) → casi ninguna; sin purgar → motas en las primeras pasadas.
- **Boquilla sucia**: sembrada al azar (1 de cada 4 en Medio y Difícil, nunca en Fácil) o por venir sin limpiar de la capa anterior de un sistema (**cualquier nivel**):
  el abanico sale torcido (asimetría 20–40 %). La probeta lo enseña; limpiar la boquilla (720°) lo arregla y pone papel nuevo.
- **Después de pintar la pistola queda sucia** (restos del producto y boquilla sin limpiar): la **capa siguiente de un sistema** empieza así si no la limpia en la
  mesa (hace falta purgar el doble). **Entre intentos («Repetir») y con un alumno nuevo la pistola llega limpia** (decisión de Fede, 18 nov). En
  resultados, el botón **«Limpiar la pistola»** y su aviso («en el taller, la siguiente pintura saldría con motas») son lo que se hace al terminar; no cambian la
  nota ni el informe. `GestorSesion._ensuciar_pistola()`, `limpiar_pistola_al_terminar()`.
- Niveles: Fácil, barra de «limpio» en el cubo, elipse ideal en la probeta y sin restar; Medio, aviso «¿Has purgado la pistola?» (una vez por capa, en
  aprendizaje); Difícil y examen, nada. Presupuesto (`tests/rendimiento/`): **+16 mallas, ~+1.450 triángulos, 6 materiales** y 1 textura de 8 KB.

**En qué se aparta de la propuesta**: `docs/propuesta-fase-3d.md`, «PR 3d-2: lo que se hizo…».
