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
| Pistola | A / B | Cerrar / abrir el caudal (pomo de la aguja) | 1 / 2 |
| Pistola | Joystick | Girar la pieza en el soporte giratorio (sección de fuselaje) | Z / X |
| Izquierdo | Botón de menú (☰) | Abrir y cerrar el **menú de pausa** | Esc |
| Libre | X | Abrir y cerrar el **menú de mano** | Tab |
| Libre | Y | Encender y apagar las ayudas visuales (cono e indicador de distancia). Solo en aprendizaje | C |
| Libre | Grip (lateral) | **Coger un panel** y dejarlo donde se quiera (mantener apretado) | Rueda del ratón pulsada |
| Libre | Joystick | Bajar y subir por las listas; con el menú de mano abierto, elegir fila (arriba/abajo) y cambiar su valor (izquierda/derecha) | Flechas |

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
vista). Se abre y se cierra con X (Tab). Se maneja con el rayo del mando de la pistola o con el
joystick del mando libre (arriba/abajo elige fila, izquierda/derecha cambia el valor).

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

Cualquier panel (el del menú de la práctica, el de pausa…) se coge apuntándole con el mando
libre y **apretando el grip**: el panel va pegado a la mano hasta soltarlo. En el ordenador,
con la rueda del ratón pulsada. El panel de la práctica recuerda dónde lo deja el alumno en el
menú y, por separado, mientras pinta. El menú de mano no se coge (va en la muñeca).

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
