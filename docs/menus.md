# Menús: auditoría y navegación común

Todos los menús del simulador se manejan igual, con gafas y sin ellas:

- **Atrás** abajo a la izquierda (`‹ ATRÁS`) en todos los menús menos la portada, que es la
  raíz. Vuelve al menú anterior **sin perder lo elegido**. Si hay algo escrito sin aceptar
  (el nombre del alumno), el primer Atrás lo avisa y el segundo vuelve.
- **Aceptar** abajo a la derecha, en amarillo, donde hay una decisión (Siguiente, Empezar,
  Sí…). Es siempre el botón principal de la pantalla.
- **Contenido que se adapta**: si no cabe, se desplaza (sale el aviso amarillo `▼ MÁS ABAJO`).
  Nunca se corta: lo comprueba `tools/comprobar_menus.sh` (y `tools/check.sh`).
- **Mover el panel**: grip del mando libre, apuntando al panel con **cualquiera de los dos
  rayos** (antes solo valía el del mando libre). El menú de mano no se mueve: va en la muñeca.

Capturas de cada menú: [`capturas/menus/`](capturas/menus/) (se rehacen con
`tools/capturas.sh navegacion`).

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
| Producto, modo, dificultad | Atrás / Siguiente | Atrás / Siguiente: equipo | **No: Atrás y «Siguiente: equipo» quedaban fuera del panel, por abajo** → sí | **Sí** (la columna de dificultad; aviso ▼) | Ninguno (no había lista) → los dos | Sí |
| Equipo (boquilla, presión, abanico, colores, tipo de mano) | Atrás / Empezar | Atrás / Empezar | Sí → sí | Lista de boquillas y pantalla | Libre con su rayo → los dos | Sí |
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
flexionado: `PENDIENTE VALIDAR` con gafas). Paneles: principal y portada 1,0 × 0,625 m (1280 × 800 px),
pausa 0,72 × 0,54 m (1024 × 768), menú de mano 0,34 × 0,204 m (1000 × 600).

Resultado del comprobador (el mínimo de cada columna entre todos los controles de ese menú):

| Menú | Ojos → panel | Texto (°) | Título (°) | Botón (°) |
|---|---|---|---|---|
| Portada (inicio, ajustes, salir) | 1,12 m | 1,04 | 1,99 | 2,95 |
| Alumno, pieza, producto, equipo, práctica rápida, recuperar, repeticiones, tutorial, resultados | 0,96 m | 1,22 | 2,34 | 2,99 |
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
