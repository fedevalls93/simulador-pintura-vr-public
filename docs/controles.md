# Mandos, menús y teclado

Qué hace cada botón de los mandos de la Pico 4 (y la tecla que hace lo mismo en el
ordenador), cómo se usan el menú de pausa y el menú de mano, y cómo se cambia todo esto.

## Los mandos

Con la pistola en la mano **derecha** (lo normal). Si el alumno es **zurdo**, se elige
*Mano de la pistola: izquierda* en Ajustes (portada o menú de pausa) y todo se cambia de
mando solo, menos la pausa: el botón de menú solo está en el mando izquierdo de la Pico 4 (el
del derecho es el botón Pico, que es del sistema).

| Mando | Botón | Qué hace | En el ordenador |
|---|---|---|---|
| Pistola | Gatillo | Pintar. El primer tramo (35 %) solo echa aire, sin pintura | Clic izquierdo (Ctrl + clic: solo aire; Mayús + clic: medio gatillo) |
| Pistola | A / B | Pintando: cerrar / abrir el caudal (pomo de la aguja). **Con un menú abierto: Aceptar / Atrás** | 1 / 2 (en un menú: Intro / Esc) |
| Pistola | Joystick | Pintando: girar la pieza en el soporte giratorio (sección de fuselaje). **Con un menú abierto: recorrer listas**, como el del mando libre | Z / X |
| Izquierdo | Botón de menú (☰) | Abrir y cerrar el **menú de pausa** | Esc (pintando; en un menú, Esc es Atrás) |
| Libre | X | Abrir y cerrar el **menú de mano** | Tab |
| Libre | Y | Encender y apagar las ayudas visuales (cono e indicador de distancia). Solo en aprendizaje | C |
| Libre | Grip (lateral) | **Soltar un panel de la pared** y llevarlo donde se quiera (mantener apretado y mover), apuntándolo con cualquiera de los dos rayos. Al soltarlo cerca de su sitio de la pared, se acopla solo | Rueda del ratón pulsada (doble clic de la rueda: lo devuelve a la pared) |
| Libre | Joystick | Bajar y subir por las listas; con el menú de mano abierto, elegir fila (arriba/abajo) y cambiar su valor (izquierda/derecha) | Flechas |

Todos los menús tienen **Atrás** abajo a la izquierda y, si hay algo que decidir, **Aceptar**
abajo a la derecha; si no caben, se desplazan. Qué es "un menú abierto", la auditoría de cada
menú y cómo se cambian estos botones: [`menus.md`](menus.md).

Además, en los dos modos el **rayo** de cualquiera de los mandos (el láser amarillo) pulsa los
botones de los paneles con el gatillo. Mientras el rayo de la mano de la pistola apunta a un
panel, la pistola no pinta.

Solo en el ordenador: botón derecho + ratón para mirar, W A S D para moverse (Q / E bajar y
subir, Mayús más rápido), rueda para acercar o alejar la pistola, 3 / 4 abanico, 5 / 6 presión,
R gira la pistola 90° (abanico vertical u horizontal), H oculta la ayuda de la pantalla, F2 la
ventana del profesor y F10 vuelve al menú en una emergencia.

## Menú de pausa

![Menú de pausa](capturas/pausa-2-panel.png)

Se abre con el botón de menú del mando izquierdo (Esc en el ordenador) y **solo** cuando el
alumno se quita las gafas o abre el menú del sistema de la Pico. Aparece delante, a la altura
de los ojos. Mientras está abierto, **el reloj de la práctica no corre** (tampoco en examen: el
tiempo en pausa no cuenta para nada) y la pistola no pinta.

- **Continuar:** vuelve a la práctica. La pistola **no pinta hasta que se suelta el gatillo**
  (así el clic de Continuar no echa pintura de golpe).
- **Reiniciar pieza:** borra lo pintado y empieza otra vez la misma pieza. El intento queda en
  el historial como *cancelado*.
- **Cambiar de pieza:** anula el intento (cancelado) y vuelve al menú para elegir otra pieza.
- **Ajustes:** volumen, mano de la pistola y estatura. Son **los mismos** que los de la
  portada (se guardan en un solo sitio, `ajustes_jugador.cfg` en la carpeta de datos).
- **Terminar práctica:** termina el intento y lo evalúa tal como está (nota e informe).
- **Volver a la portada:** anula el intento y vuelve a la portada.

Las cuatro últimas piden confirmación. Si se ha abierto solo al quitarse las gafas, al
ponérselas el menú sigue ahí esperando a *Continuar* (el alumno se coloca y coge los mandos con
calma).

## Menú de mano

![Menú de mano](capturas/mano-1-aprendizaje.png)

Panel pequeño sobre la muñeca del mando libre (en el ordenador, abajo a la derecha de la
vista). Se abre y se cierra con X (Tab); también se cierra con **‹ Cerrar** (arriba) o con B.
Se maneja con el rayo del mando de la pistola o con cualquiera de los dos joysticks
(arriba/abajo elige fila, izquierda/derecha cambia el valor). Mientras está abierto, A/B no
tocan el caudal (el caudal está en el propio menú).

- **Presión** (manómetro, en bar): la presión de aire de la pistola. La zona verde es la
  recomendada. Cambia de verdad la pintura: con más presión, más rebote (menos eficiencia) y
  abanico algo más ancho; con poca, peor pulverizado (piel de naranja) y pintura más húmeda.
- **Caudal** y **abanico**: los dos pomos de la pistola (también con A/B el caudal). Los pomos y
  la presión se mantienen de un intento al siguiente; vuelven a como empiezan con cada alumno
  nuevo.
- **En vivo:** espesor seco medio, cobertura (lo que no está "sin cubrir", con el mismo criterio
  que la nota), tiempo y pintura gastada. El espesor y la cobertura se actualizan cada 2 s.
- **Color:** de la lista de `data/colores/`, solo **entre piezas** (en el menú, en resultados o
  en la cuenta atrás), nunca a mitad de capa. Solo cambia el aspecto: la nota no depende del color.
- **Ayudas** y **Pausa**.

En **examen** solo aparecen presión, caudal y abanico: ni lectura en vivo, ni color, ni ayudas.

La **boquilla** no está aquí: es parte de la pistola elegida antes de pintar (`data/pistolas/`).

## Mover los paneles

Todos los paneles (portada, menú, panel de la práctica, feria y pausa) están **anclados a una pared de la
cabina**, con el mismo comportamiento (detalle en `docs/menus.md`, «Menús anclados a la pared»):

- **Soltarlo de la pared:** apuntarle con cualquiera de los dos rayos y **apretar el grip del mando libre**, y
  mover la mano: el panel se suelta, viene hacia la mano y se lleva donde se quiera. Un toque sin mover
  la mano no lo suelta. En el ordenador, con la rueda del ratón pulsada y arrastrando.
- **Volver a acoplarlo:** llevarlo cerca de su sitio de la pared (lo atrae un imán suave y sale el aviso
  amarillo «SE ACOPLARÁ AQUÍ») y soltar el grip. O pulsar **«Volver a la pared»** (el botón bajo el panel,
  que solo sale con el panel suelto), o, en el ordenador, **doble clic de la rueda** sobre el panel.
- Un panel soltado se queda donde lo dejaste, también al cambiar de pantalla, hasta que entre otro alumno.
- La **pausa** sale siempre acoplada a su sitio de la pared; si no estás mirando hacia esa pared, sale
  delante de ti y se acopla al soltarla o con «Volver a la pared».
- El **menú de mano** no se suelta ni se acopla (va en la muñeca).

## Cómo se cambia

Todo está en **`data/controles/por_defecto.tres`** (se abre con un editor de texto). Cada acción
dice en qué mando va (`pistola`, `libre`, `izquierda` o `derecha`), qué botón usa y sus teclas.
Si se pone el mismo botón para dos cosas, `tools/check.sh` falla y dice cuál.

Otros valores relacionados:

| Qué | Dónde |
|---|---|
| Tramo de solo aire del gatillo | `umbral_apertura_pintura` en `data/ajustes_pistola/por_defecto.tres` |
| Siseo del aire en ese tramo | `apertura_aire_pleno` en `data/audio/por_defecto.tres` |
| Paso de la presión con cada pulsación | `paso_presion_bar` en `data/ajustes_pistola/por_defecto.tres` |
| Rango y presión inicial | `presion_*` en `data/ajustes_pintura/por_defecto.tres` |
| Lista de colores | `data/colores/por_defecto.tres` |
| Límites de volumen y estatura | `data/jugador/por_defecto.tres` |
| Velocidad de giro de la pieza, zona muerta y repetición del joystick | `data/controles/por_defecto.tres` |

## Si las gafas se quitan y se vuelven a poner

El simulador entra en pausa al perder el foco (gafas quitadas, menú de la Pico, gafas
dormidas) y se recupera solo al volver, en cualquier orden en que lleguen los avisos de la
Pico. En la consola (`adb logcat -s godot`) cada cambio deja una línea `[sesion_xr]`, por
ejemplo `[sesion_xr] FOCUSED -> VISIBLE (señal session_visible)`. Si algún día vuelve a
quedarse bloqueado, esas líneas dicen exactamente en qué paso: ver
[`pruebas-pendientes-gafas.md`](pruebas-pendientes-gafas.md).

## Error del botón 734

Al pulsar algunos botones de los mandos de la Pico (en el APK) sale en `adb logcat`:

```
ERROR: Index (int)p_button = 734 is out of bounds ((int)JoyButton::MAX = 128).
   at: joy_button (core/input/input.cpp:…)
```

**De dónde viene:** Android presenta cada mando de la Pico **también como un mando de
juegos (gamepad)**, además de por OpenXR. Godot traduce los botones de gamepad que no
conoce (los propios de Pico) con una regla fija (código de tecla de Android − 188 + 20) y
le sale un número de botón que no existe, como 734. El motor lo descarta **antes** de que
llegue al simulador y escribe ese error. No es un botón mal mapeado del simulador
(`data/controles/` y `openxr_action_map.tres` están bien): es la capa de Android del motor,
y desde el simulador no se puede impedir que lo escriba.

**Qué se ha hecho** (`xr/filtro_mandos_android.gd`):

- Los botones de gamepad que Godot sí entiende (A, B…) llegaban **dos veces** (por OpenXR y
  como gamepad) y podían pulsar cosas en los menús por su cuenta: ahora se quitan de las
  acciones de Godot y la portada no los cuenta. Los mandos solo funcionan por OpenXR.
- El registro de errores lo reconoce: la primera vez escribe
  `[registro] Aviso conocido e inofensivo («JoyButton::MAX»): …` con esta explicación, y
  en las líneas `[rendimiento]` no cuenta como error (sale como «1 conocido e inofensivo»).
- Al arrancar, en las Pico sale una línea `[controles] Mandos de juego (gamepad) que ve el
  sistema: «…»` con el nombre con el que Android presenta los mandos.

Si algún día un botón del simulador no responde, comprobar primero que su acción está en
`data/controles/` y que en `adb logcat` no hay otros errores además de este.


## Mesa de preparación (fase 3d)

Con la mesa a la vista (paso «Antes de pintar» y «Rellenar»), la pistola cuelga de su gancho (con la taza hacia arriba) y los mandos (o el ratón) son las manos de la
rutina. Cada mando lleva una **bola** que marca su punto de agarre (verde con algo al alcance y vibra un pulso) y el cartel sobre el gancho dice con qué mano se coge
la pistola («G» sin gafas).

| | Con gafas | En escritorio |
|---|---|---|
| Coger un bote, el vaso de mezcla, el de recogida o un trapo | Botón de **agarre** de cualquier mano, con la mano cerca | **Clic izquierdo** sobre el objeto; otro clic lo suelta |
| Verter (inclinar lo que se lleva) | Inclinar la muñeca (el mando vibra con el caudal) | **Rueda**: inclina 5° por muesca (hacia el otro lado, al revés) |
| Subir o bajar lo que se lleva | Mover la mano | **Mayús + rueda** |
| Girar lo que se lleva sobre su eje (leer la escala de ml del vaso) | Girar la muñeca | **Ctrl + rueda** (15° por muesca) |
| Coger la pistola del gancho / colgarla | Agarre de la **mano de la pistola** a menos de 15 cm del gancho; soltar el agarre la cuelga (con la otra mano, el cartel avisa de cuál toca) | Tecla **G** (también la cuelga) |
| Llenar el depósito de la pistola | Verter el vaso en la boca de su taza (colgada o en la mano) inclinando la muñeca | Clic en el vaso, **Mayús + rueda** hasta la altura de la boca (~1,24 m) y **rueda** para inclinar sobre ella |
| Tapar o destapar el orificio de la copa | La mano libre justo debajo del orificio | **T** |
| Medir con la copa | Tapar el orificio con la mano libre, verter hasta que **rebose** y **soltar la mano**: el cronómetro arranca solo y se para solo al vaciarse la copa. El gatillo no hace nada. Volver a tapar mientras mide la anula | **T** tapa; llenar con el vaso; **T** otra vez destapa (arranca solo) |
| Prueba de abanico | Con la pistola cogida, una pasada o un disparo corto al **cartón de pruebas** a 8–20 cm | Apuntar al cartón y clic |
| Cartón de pruebas en blanco otra vez | Pulsador «Cartón nuevo» (como el de la mezcla) | Clic sobre su seta |
| Trapo antiestático | Cogerlo (agarre) y pasarlo por toda la cara de la pieza | Clic en el trapo amarillo; girar la cámara hacia la pieza (clic derecho) y **arrastrar el ratón sobre ella**: la mano va pegada a la pieza |
| Empezar la mezcla de nuevo | Pulsador de la mesa: bajar el mando sobre la seta, agarre o gatillo junto a ella, o rayo + gatillo | Clic sobre la seta o **R** |
| Mirar y moverse | Cabeza y piernas | Clic derecho + ratón, W A S D (la cámara se acerca a la mesa al abrirla) |

El agarre de la mano libre coge un objeto si lo tiene al alcance; si no, y el rayo apunta a un panel, coge el panel. Los valores (umbrales
del agarre, grados por muesca, cobertura del trapo antiestático) están en `data/rutina/por_defecto.tres`.
