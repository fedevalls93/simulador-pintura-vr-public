# Tutorial para principiantes

Un modo guiado, por pasos, para el alumnado que coge la pistola por primera vez. Cada paso
practica una sola cosa, con **guías visuales en directo** sobre la pieza, y se supera al
llegar a un umbral que Fede puede cambiar en un fichero de datos.

## Cómo se entra

En la primera pantalla del menú (*¿Quién va a pintar?*): escribe el nombre del alumno y pulsa
**Tutorial** (al lado de **Siguiente**). Sale la lista de pasos:

- A la izquierda, los cuatro pasos con su estado: **Superado**, **Pendiente** o **Bloqueado**
  (un paso se desbloquea al superar el anterior).
- A la derecha, las instrucciones del paso elegido y **qué hay que conseguir** para superarlo,
  con los números de los criterios de evaluación.
- Abajo: **Salir del tutorial**, la altura de la pieza (− / +) y **Empezar paso**.

Cada intento es una práctica normal (cuenta atrás, pintar, evaluación): queda en el historial
del profesor con el modo **tutorial**.

## Los cuatro pasos

| Paso | Qué hace el alumno | Se supera cuando… (valores por defecto) |
|---|---|---|
| 1. Sujetar la pistola a la distancia correcta | Apunta a la chapa, sin apretar el gatillo, y busca el anillo verde. | Mantiene la boquilla a **15–20 cm** y perpendicular (**±10°**) durante **3 s seguidos**. Un temblor de menos de 0,3 s no reinicia la cuenta. |
| 2. Pasada recta a velocidad constante | Cruza la pieza de lado a lado por la línea amarilla, siguiendo la bola azul. | Hace **2 pasadas buenas seguidas**. Buena = recorre al menos el 80 % del ancho, aprieta y suelta el gatillo **fuera** de la pieza, se inclina menos de 10°, no se separa más de 3 cm de la recta, velocidad media **0,3–0,6 m/s** que varía menos de un 25 %, y distancia media **12–25 cm**. |
| 3. Solape entre pasadas | Después de cada pasada la línea amarilla baja a donde va la siguiente. | Consigue **2 solapes buenos seguidos** (3 pasadas): **50 % ± 15 %** con la anterior. |
| 4. Pintar una pieza entera | Pinta toda la chapa de arriba abajo y pulsa **TERMINAR**. | La evaluación normal da **nota ≥ 5**, **≥ 60 %** de la superficie con el espesor en tolerancia y **≤ 5 %** sin cubrir. |

Los pasos 1–3 **terminan solos** en cuanto se supera el umbral. El 4 se termina con el botón
**Terminar** y se decide con la nota. Al terminar, la pantalla dice si se ha superado y por
qué (con los números), y deja **Repetir paso**, **Siguiente paso** o **Ver los pasos**.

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
| **Ritmo de pasada** | Una bola azul en la línea guía. Con el gatillo suelto espera (latiendo) en el extremo donde hay que empezar; al apretar el gatillo sale hacia el otro extremo **a la velocidad correcta** (0,45 m/s, el centro del rango óptimo). Si el alumno va con la bola, su velocidad es buena. |
| **Línea de la siguiente pasada** | Una línea amarilla pegada a la chapa, que sigue 8 cm por fuera de cada lado (para apretar y soltar el gatillo fuera). En el paso 2 va por el centro; en los pasos 3 y 4, la primera apunta al borde de arriba y cada siguiente se coloca donde debe ir para tener el 50 % de solape con la pasada **que el alumno ha hecho de verdad**. |

**Cuándo se ven:**

- En el tutorial: las que diga cada paso (el paso 1 solo el anillo; el 2, 3 y 4, las tres).
- En las prácticas normales en modo **aprendizaje**: también, salvo que se quiten en la ficha.
- En modo **examen**: **nunca**. Lo comprueban los tests.

## Cambiar los valores

Todo está en **`data/tutorial/por_defecto.tres`** (se abre con cualquier editor de texto, igual
que las demás fichas; ver `data/README.md`). Cada valor pendiente de validar lleva encima
`; PENDIENTE VALIDAR (Fede)`.

- Los **rangos de buena técnica** (distancia, velocidad, ángulo, solape) **no** están aquí: son
  los de `data/evaluacion/por_defecto.tres`, los mismos de la nota. Si Fede los cambia allí,
  cambian también en el tutorial.
- En cada paso: cuánto hay que demostrarlo (segundos, número de pasadas, nota mínima…), la
  pieza (`pieza_id`), y qué guías se ven (`guia_distancia`, `guia_ritmo`, `linea_guia`).
- Al final del fichero: si los pasos se desbloquean en orden (`exigir_orden`), la velocidad de
  la bola (`velocidad_ritmo_m_s`, 0 = centro del rango óptimo), cuánto sigue la línea fuera de
  la chapa, dónde va la primera pasada y si las guías salen también en modo aprendizaje
  (`guias_aprendizaje_distancia`, `…_ritmo`, `…_linea`).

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
6. **Paso 4:** pinta toda la chapa siguiendo las líneas y pulsa **Terminar**.
7. Comprueba que en una práctica normal en **examen** no aparece ninguna guía.

Lo que solo se puede valorar con las gafas está en `docs/pruebas-pendientes-gafas.md`
(apartado *Tutorial*).
