# Tutorial para principiantes

Un modo guiado, por pasos, para el alumnado que coge la pistola por primera vez. Cada paso
practica una sola cosa, con **guías visuales en directo** sobre la pieza, y se supera al
llegar a un umbral que Fede puede cambiar en un fichero de datos.

## Cómo se entra

En la primera pantalla del menú (*¿Quién va a pintar?*): escribe el nombre del alumno y pulsa
**Tutorial** (al lado de **Siguiente**). Sale la lista de pasos:

- A la izquierda, los cinco pasos con su estado: **Superado**, **Pendiente** o **Bloqueado**
  (un paso se desbloquea al superar el anterior).
- A la derecha, las instrucciones del paso elegido y **qué hay que conseguir** para superarlo,
  con los números de los criterios de evaluación.
- Abajo: **Salir del tutorial**, la altura de la pieza (− / +) y **Empezar paso**.

Cada intento es una práctica normal (cuenta atrás, pintar, evaluación): queda en el historial
del profesor con el modo **tutorial**.

**El tutorial se evalúa siempre con el nivel Fácil**, elijan lo que elijan en el menú
(`dificultad_tutorial` en `data/sesion/por_defecto.tres`). Fácil es el nivel más permisivo:
tolerancias amplias de distancia, ángulo, solape, velocidad y espesor, y la falta de
uniformidad resta poco. Ver «Niveles de dificultad» en `docs/docente/manual-profesor.md`.

## Los cinco pasos

| Paso | Qué hace el alumno | Se supera cuando… (valores por defecto) |
|---|---|---|
| 1. Sujetar la pistola a la distancia correcta | Apunta a la chapa, sin apretar el gatillo, y busca el anillo verde. | Mantiene la boquilla a **15–20 cm** y perpendicular (**±10°**) durante **3 s seguidos**. Un temblor de menos de 0,3 s no reinicia la cuenta. |
| 2. Pasada recta a velocidad constante | Cruza la pieza de lado a lado por la línea amarilla, siguiendo la bola azul. | Hace **2 pasadas buenas seguidas**. Buena = recorre al menos el 80 % del ancho, aprieta y suelta el gatillo **fuera** de la pieza, se inclina menos de 10°, no se separa más de 3 cm de la recta, velocidad media **dentro de la ventana de la velocidad buena** (ver abajo) que varía menos de un 25 %, y distancia media **10–28 cm** (nivel Fácil). |
| 3. Solape entre pasadas | Después de cada pasada la línea amarilla baja a donde va la siguiente. | Consigue **2 solapes buenos seguidos** (3 pasadas): **50 % ± 25 %** con la anterior (nivel Fácil). |
| 4. Pintar una pieza entera | Pinta toda la chapa de arriba abajo y pulsa **TERMINAR**. | La evaluación (nivel Fácil) da **nota ≥ 5** y **≤ 10 %** de la superficie sin cubrir. (Ya no se exige un mínimo de superficie con el espesor en tolerancia: la nota ya lo tiene en cuenta; si Fede lo quiere, `porcentaje_en_tolerancia_minimo` en la ficha, 0 = no se mira.) |
| 5. Bordes primero | El orden real de trabajo: primero recorre el **contorno** (cantos y esquinas) hasta que se ponga verde y después pinta la **superficie plana**; pulsa **TERMINAR**. | El **85 %** del contorno (franja de 4 cm desde el canto, en tramos de 5 cm) repasado **antes** de empezar la superficie plana (se da por empezada tras 1 s pintando lejos de los bordes), **nota ≥ 5**, **≤ 10 %** de la pieza y **≤ 5 %** de los bordes sin cubrir (nivel Fácil). |

Los pasos 1–3 **terminan solos** en cuanto se supera el umbral. El 4 y el 5 se terminan con el botón
**Terminar** y se decide con la nota. Al terminar, la pantalla dice si se ha superado y por
qué (con los números), y deja **Repetir paso**, **Siguiente paso** o **Ver los pasos**.

Si no se supera, dice **qué condición ha fallado y con qué valor**, y qué repasar. Por ejemplo,
en el paso 4: *«No cumple: Sin cubrir: 12 % (máximo 10 %). Repasa el borde de abajo: la última
pasada tiene que llegar hasta el borde.»* Dónde repasar (borde de arriba, de abajo, bordes de
los lados o el centro) sale del mapa de espesor: es donde más superficie ha quedado sin cubrir.

Mientras se pinta, el panel enseña el objetivo, una barra de avance ("1 de 2 pasadas buenas
seguidas"), la respuesta a lo último que ha hecho el alumno (en verde si ha ido bien, en rojo
si no, con el motivo: "Demasiado lenta (0,22 m/s): ve más rápido…") y la distancia, velocidad
y ángulo en directo.

Las pasadas y el solape se miden **exactamente igual que en la evaluación** (el mismo código):
lo que el tutorial da por bueno es lo que luego cuenta en la nota.

## Las guías visuales

| Guía | Qué es |
|---|---|
| **Indicador de distancia** | Un anillo sobre la pieza, donde apunta la pistola: **verde** a distancia óptima, **ámbar** aceptable, **rojo** fuera. Al lado, los centímetros y "ALÉJATE" / "ACÉRCATE"; si la pistola está inclinada, "ENDEREZA". |
| **Ritmo de pasada** | Una bola azul en la línea guía. Con el gatillo suelto espera (latiendo) en el extremo donde hay que empezar; al apretar el gatillo sale hacia el otro extremo **a la velocidad correcta con el equipo que lleva el alumno** (ver abajo). Si el alumno va con la bola, su velocidad es buena y la capa sale con el espesor pedido. |
| **Línea de la siguiente pasada** | Una línea amarilla pegada a la chapa, que sigue 8 cm por fuera de cada lado (para apretar y soltar el gatillo fuera). En el paso 2 va por el centro; en los pasos 3 y 4, la primera apunta al borde de arriba y cada siguiente se coloca donde debe ir para tener el 50 % de solape con la pasada **que el alumno ha hecho de verdad**. |

**Cuándo se ven:**

- En el tutorial: las que diga cada paso (el paso 1 solo el anillo; el 2, 3 y 4, las tres).
- En las prácticas normales en modo **aprendizaje**: también, salvo que se quiten en la ficha.
- En modo **examen**: **nunca**. Lo comprueban los tests.

## El paso 5: «Bordes primero»

En el taller se pintan **primero los cantos, las esquinas y las zonas de difícil acceso** y después las
superficies planas: así los bordes reciben su espesor sin que haga falta repasarlos al final (repasar
sobre lo ya pintado carga la pieza y descuelga). El paso lo enseña con su propia guía y su propio
criterio de aprobado:

- **Guía visual:** el **contorno** de la chapa dibujado sobre ella (el centro de la franja de los bordes),
  en ámbar, con las esquinas marcadas. Cada tramo se pone **verde** en cuanto la pistola pasa por él echando
  pintura. La **línea amarilla con la bola** va primero por el **borde de arriba** y después por el de
  **abajo**; los lados se repasan siguiendo el contorno. Con el contorno repasado (85 %), la línea pasa a la
  **primera pasada de la superficie plana** y sigue como en el paso 4. La bola va siempre a la **velocidad
  correcta calculada con la física** (la misma de los demás pasos, abajo).
- **En directo:** «Bordes: 60 % del contorno repasado (mínimo 85 %) · después, la superficie plana». Si el
  alumno empieza por el centro (más de 1 s pintando lejos de los bordes) avisa en rojo en el momento.
- **Al pulsar TERMINAR** se evalúa la pieza (nivel Fácil) y el paso se supera si se cumple todo: contorno
  repasado **antes** de la superficie plana, nota mínima y lo que puede quedar sin cubrir en la pieza y en
  sus **bordes** (zonas de tipo «borde» de la ficha de la pieza). Si falla, dice qué y con qué valor («No
  cumple: Contorno repasado antes de la superficie plana: 30 % (mínimo 85 %). Empieza por los cantos y las
  esquinas…»).

Los números están en `data/tutorial/por_defecto.tres` (paso `bordes_primero`, marcados PENDIENTE VALIDAR
(Fede)): `anchura_franja_bordes_m`, `longitud_tramo_m`, `fraccion_contorno_minima`,
`segundos_plano_para_empezar`, `nota_minima`, `porcentaje_sin_cubrir_maximo` y
`porcentaje_sin_cubrir_bordes_maximo`. La guía supone una pieza plana (el paso usa el panel plano).

## La velocidad correcta (no es un valor fijo)

La bola, la ventana de velocidad de la nota, los textos de ayuda y el informe usan la **misma
velocidad correcta**: la que, con el equipo que lleva el alumno, **deposita el espesor seco
objetivo del producto en una mano** (el acabado se da en 2 manos: cada una pone la mitad). Se
calcula con lo mismo que usa la pintura (`core/velocidad_correcta.gd`):

- el **caudal** de la pistola con el gatillo a fondo: caudal máximo × pomo de caudal × (boquilla ÷ boquilla de serie)²;
- los **sólidos en volumen** del producto (de espesor seco a húmedo);
- la **eficiencia de transferencia**, que baja con más presión de aire y con la distancia;
- la **anchura del abanico** a la distancia óptima (15–20 cm → 17,5 cm) con el pomo de abanico, y el **solape del 50 %**
  (separación entre pasadas = anchura × (1 − solape)).

Un test pinta con el motor de pintura a esa velocidad y comprueba que sale el espesor, para
cada producto y pistola de `data/` (`tests/calibracion/test_velocidad_correcta.gd`).

Con la pistola de serie (boquilla 1,3 mm, 2 bar, pomos a fondo) salen estas velocidades:

| Producto | Manos | Espesor seco por mano | Velocidad correcta |
|---|---|---|---|
| Anclaje wash primer 2K | 1 | 8,0 µm | 0,30 m/s |
| Imprimación epoxi 2K (la del panel plano) | 1 | 20,0 µm | 0,59 m/s |
| Aparejo 2K de alto espesor | 2 | 28,5 µm | 0,36 m/s |
| Base bicapa (color) | 2 | 8,8 µm | 0,36 m/s |
| Barniz 2K | 2 | 27,5 µm | 0,43 m/s |
| Esmalte monocapa 2K | 2 | 30,0 µm | 0,36 m/s |

(Antes la bola iba siempre a 0,45 m/s: demasiado despacio para la imprimación epoxi, que quedaba
gruesa, y demasiado deprisa para los acabados de dos manos, que no llegaban al espesor.)

Si el alumno **cambia la boquilla, el caudal, la presión o el abanico** (menú de mano o paso
*Equipo*) o el producto, la velocidad buena se **recalcula al momento**: la bola cambia de
velocidad y la ventana de la nota y los textos también. Más caudal (boquilla grande) o abanico más
estrecho: hay que ir más rápido; más presión: más despacio. La ventana de velocidad óptima es la
velocidad correcta **± un porcentaje del nivel de dificultad** (Fácil ±45 %, Medio ±30 %,
Difícil ±20 %): ya no hay velocidades fijas en m/s.

## Cambiar los valores

Todo está en **`data/tutorial/por_defecto.tres`** (se abre con cualquier editor de texto, igual
que las demás fichas; ver `data/README.md`). Cada valor pendiente de validar lleva encima
`; PENDIENTE VALIDAR (Fede)`.

- Los **rangos de buena técnica** (distancia, ángulo, solape y anchura de la ventana de velocidad)
  **no** están aquí: son los de `data/evaluacion/por_defecto.tres` con las tolerancias del nivel
  Fácil (`data/dificultad/facil.tres`), los mismos de la nota. Si Fede los cambia allí, cambian
  también en el tutorial.
- En cada paso: cuánto hay que demostrarlo (segundos, número de pasadas, nota mínima…), la
  pieza (`pieza_id`), y qué guías se ven (`guia_distancia`, `guia_ritmo`, `linea_guia`).
- Al final del fichero: si los pasos se desbloquean en orden (`exigir_orden`), cuánto sigue la línea fuera de
  la chapa, dónde va la primera pasada y si las guías salen también en modo aprendizaje
  (`guias_aprendizaje_distancia`, `…_ritmo`, `…_linea`).

La velocidad de la bola ya no se escribe en ningún fichero: se calcula (ver arriba). El nivel con
el que se evalúa el tutorial es `dificultad_tutorial` en `data/sesion/por_defecto.tres`.

Después de cambiar algo, `tools/check.sh` comprueba que la ficha sigue siendo correcta.

## Dónde se guarda el progreso

En `progreso.json`, dentro de la carpeta de datos del simulador:

- **Mac:** `~/Library/Application Support/Godot/app_userdata/Simulador de pintura VR — IES Vall d'Alba/tutorial/`
- **Windows:** `%APPDATA%\Godot\app_userdata\Simulador de pintura VR — IES Vall d'Alba\tutorial\`

Por cada alumno (sin distinguir mayúsculas): qué pasos ha superado, cuántos intentos lleva, la
fecha en que lo superó y un resumen del último intento. Un paso superado sigue superado
aunque un intento posterior salga mal. Para que un alumno empiece de cero, basta con borrar
su bloque del fichero (o el fichero entero para todos).

## Probarlo sin gafas (Mac)

1. Ejecuta el simulador (`docs/como-ejecutar.md`, apartado 5).
2. Escribe un nombre y pulsa **Tutorial**. Elige el paso 1 y pulsa **Empezar paso**.
3. **Paso 1:** mueve el ratón sobre la pieza sin hacer clic: el anillo sale verde a 17 cm.
   Con la rueda acerca o aleja la pistola: cambia a ámbar y a rojo. Quédate quieto en verde
   3 s: el paso termina solo y sale **¡Paso superado!**
4. **Paso 2:** pon el ratón a un lado de la pieza, fuera, sobre la línea amarilla. Mantén el
   clic, espera a que salga pintura y cruza siguiendo la bola azul; suelta ya fuera. Repite
   en sentido contrario.
5. **Paso 3:** igual, pero bajando cada vez a la nueva línea (con el clic suelto, fuera de la pieza).
6. **Paso 4:** pinta toda la chapa siguiendo las líneas y pulsa **Terminar**. Si dejas la
   pieza sin pintar por abajo, sale *«No cumple: Sin cubrir: … Repasa el borde de abajo»*.
7. Comprueba que en una práctica normal en **examen** no aparece ninguna guía.

Lo que solo se puede valorar con las gafas está en `docs/pruebas-pendientes-gafas.md`
(apartado *Tutorial*).
