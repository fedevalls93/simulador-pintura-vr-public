# Colocación de la cabina: menús, cartel y puesto de preparación

Dónde está cada cosa dentro de la cabina y por qué. Todas las medidas están en metros y en ficheros de `data/` (nada está fijo en el
código); todas son **PENDIENTE VALIDAR (Fede, con gafas)**. Lo que solo se puede comprobar con las gafas puestas está en
[`pruebas-pendientes-gafas.md`](pruebas-pendientes-gafas.md).

## Plano visto desde arriba

La cabina mide 7 m de largo (eje X) por 4 m de ancho (eje Z). El alumno empieza en el suelo, en `x = 0,1 m, z = 0`, mirando hacia la pieza
(hacia `+X`). Las paredes se nombran **desde donde empieza el alumno mirando a la pieza**: izquierda (`z = −2`), derecha (`z = +2`), fondo
(detrás de la pieza) y entrada (detrás de él, con la puerta doble).

```
                    pared izquierda  (z = −2)   puerta de personal + panel de mandos + CARTEL + PUESTO
   x = −3,5 ┌──────────────────────────────────────────────────────────────────────────────┐ x = +3,5
            │  [puerta]   [mandos]      ╔═══ CARTEL (x −1,1 … 1,9) ═══╗                    │
            │                           ║ filtro · MESA · gancho      ║                    │
 entrada    │                           ╚═════════ ● de pie ═══════════╝                    │ fondo
 (puerta    │                                                                              │
  doble)    │   alumno ▶ ·(0,1 ; 0)                  caballete + pieza ·(1 ; 0)            │
            │                                                                              │
            │                              [menús]   (x ≈ 0,7)                             │
            └──────────────────────────────────────────────────────────────────────────────┘
                    pared derecha  (z = +2)   los menús
```

## 1. Menús: 0,8 m más atrás

Los paneles de menú (portada, menú, práctica, feria y pausa) siguen en la **pared derecha**. Antes quedaban 1,4 m por delante de donde
empieza el alumno (a lo largo de la pared, hacia la pieza); ahora **0,8 m menos**, es decir, a 0,6 m por delante de él (en `x ≈ 0,7 m`).

- **Un solo valor para todos:** `retroceso_paneles_m` en `data/anclaje_paneles/por_defecto.tres` (valor inicial 0,8). Se resta al `adelante_m`
  de cada panel. Más retroceso = menús más cerca del alumno y más lejos de la pieza; 0 = como antes.
- **Consecuencia (ángulo):** el menú, visto de frente a la pieza, pasa de estar a ~55° a ~73° de la mirada: hay que girar la cabeza más. Por eso
  `angulo_pared_visible_max_grados` (cuándo la pausa sale pegada a la pared en vez de delante de la cara) sube de 70° a 80° en el mismo fichero.
- **Nada los tapa:** ni la puerta de personal (está en la pared izquierda), ni el caballete, ni la pieza (las 10 piezas, vistas desde los ojos),
  ni el puesto de preparación, ni el cartel (`tests/test_colocacion_cabina.gd`, `tests/ui/test_anclaje_paneles.gd` y `tools/comprobar_menus.sh`).

## 2. Cartel de titulaciones (pared izquierda)

Busqué en el historial de git si hubo antes algún cartel de titulaciones: **no existió** (solo el cartel del pulsador de la mesa). Los textos son los que
dio Fede: «IES la Vall d'Alba - Aeropuerto de Castellón» (título) y, debajo, «GM Montaje de Estructuras e Instalación de Sistemas Aeronáuticos»,
«GS Mantenimiento Aeromecánico de Aviones con Motor de Turbina», «GS Mantenimiento Aeromecánico de Helicópteros con Motor de Turbina» y
«GS Mantenimiento de Sistemas Electrónicos y Aviónicos de Aeronaves» (GM = grado medio, GS = grado superior).

| Qué | Valor | Dónde se cambia |
|---|---|---|
| Sitio | centrado en `x = 0,4 m` (el alumno empieza en 0,1), de 1,42 a 2,18 m de altura | `data/cabina/cartel.tres` (`posicion_x_m`, `altura_centro_m`) |
| Tamaño | zona de 3,0 × 0,76 m en la pared (la línea más larga mide 2,9 m); sin tablero de fondo (`mostrar_tablero`) |
| Alineación | título centrado; ciclos justificados a la izquierda (`ciclos_a_la_izquierda`) | `tamano_m` |
| Letra | negrita (Barlow Condensed 700, la de los títulos de los menús); mayúsculas de 13 cm (título) y 7,5 cm (titulaciones) | `alto_letra_titulo_m`, `alto_letra_titulaciones_m` |
| Colores | **sin tablero**: letras y banda en el azul marino de los menús (`#101316`) directamente sobre la pared blanca (contraste ~11:1) | `color_fondo`, `color_texto`, `color_titulo`, `color_acento` |
| Textos | los de arriba (un `\n` parte una línea en dos) | `titulo`, `titulaciones` (un `\n` parte una línea) |

**Por qué ahí.** En la pared izquierda la puerta de personal (con su marco) ocupa de `x = −3,14` a `−2,06 m` y el panel de mandos con su manómetro y
sus tubos, de `−1,82` a `−1,40 m`. Desde `−1,40 m` hasta el fondo (3,5 m) hay **4,9 m libres**. El cartel (de −1,1 a 1,9 m) deja 0,3 m al panel de
mandos y queda bajo el chaflán del techo (la pared recta acaba en 2,2 m). Está en el tramo libre más cercano a donde empieza el alumno.

**Legibilidad.** Desde donde empieza el alumno hay 2,0 m hasta el cartel; se comprueba a 3 m (`distancia_lectura_max_m`). A 3 m las mayúsculas del título
miden 2,5° y las de las titulaciones 1,4° (con el cuerpo de la fuente, ~2°); los mínimos de `data/legibilidad/` son 1,5° y 1°.

**Coste.** Una sola malla fusionada (10.565 triángulos de letras planas), material sin sombreado y sin transparencia, sin luces ni sombras nuevas. Va con la
cabina, así que se ve también en la portada y en el modo feria. Dibujado por código (`booth/cartel_titulaciones.gd`), sin Blender.

## 3. Puesto de preparación pegado al cartel

La mesa, el gancho de la pistola, el cubo de purga, el cartón de pruebas con su soporte (estos dos van sobre la mesa) y el sitio reservado del filtro de aire del
PR 3d-3 forman **un solo bloque** pegado a la pared izquierda, **debajo del cartel**. Ya no depende del caballete ni de la mano de la pistola: se calcula
respecto a la pared y al cartel (`rutina/colocacion_puesto.gd`).

| Qué | Valor | Dónde se cambia |
|---|---|---|
| Mesa a la pared | 55 cm entre la pared y el borde de atrás de la mesa (antes 5: se salía del área de juego de las gafas) | `distancia_pared_mesa_m` en `data/rutina/por_defecto.tres` |
| A lo largo de la pared | justo debajo del centro del cartel | `desplazamiento_cartel_m` (0) |
| Altura y tamaño de la tapa | 0,9 m, 80 × 50 cm | `altura_mesa_m`, `tamano_mesa_m` |
| Gancho | a 50 cm del centro de la mesa, en el lado de la pistola, a 95 cm de altura, sobre un poste hasta el suelo | `posicion_gancho_m` |
| Filtro de aire (reservado) | a 62 cm de la mesa, en el lado contrario al gancho, 15 cm de radio | `sitio_filtro_m`, `radio_filtro_m` |

**Zurdos y diestros.** El puesto está siempre en la pared izquierda. Con la pistola en la derecha el gancho va a la derecha de la mesa y el filtro a la
izquierda, y las latas a la izquierda de la mesa (las coge la mano libre) y la copa, el cubo y el pulsador a la derecha; con la pistola en la izquierda
**se espeja** todo eso. La mesa no se mueve.

### Distancias (con los valores de hoy)

| Medida | Valor |
|---|---|
| De donde empieza el alumno al punto de pie delante de la mesa | **0,7 m** (zona de juego supuesta: radio de 1,5 m, `radio_zona_juego_m`) |
| Del punto de pie al caballete (a la pieza) | **1,06 m** (algo más de un paso) |
| Del punto de pie a la pared del cartel | 1,3 m |
| Del cartel a la mesa | la mesa está justo debajo: tapa a 0,9 m, lo más alto de la mesa a 1,32 m y el cartel empieza a 1,42 m |
| Entre el puesto y la puerta de personal / el panel de mandos | 1,5 m (puerta) y 0,8 m (mandos), medido a lo largo de la pared; el test exige 0,9 m y 0,5 m de paso libre |

**Alcance.** El alumno trabaja de pie a 25 cm del borde de la mesa. Se da por hecho que la mano llega a 70 cm del hombro (hombros a ±20 cm del centro y
20 cm bajo los ojos; `alcance_brazo_m`, `semiancho_hombros_m`, `bajada_hombros_m`). Con la pistola en cada mano, la mano libre llega a las tres latas, el vaso
y los dos trapos; la de la pistola, al gancho; el vaso de recogida, la copa y los dos pulsadores, a alguna de las dos; y la boquilla llega al cubo y al cartón
(`tests/test_colocacion_cabina.gd`, con gestos sintéticos).

**Zona de juego de las Pico.** El punto de pie está a 0,7 m de donde empieza el alumno y el punto más lejano del puesto (el gancho), a 1,2 m: cabe en un área de juego de 1,5 m de radio con holgura. Si el aula o la Guardian de
las gafas dan menos, se acerca el cartel con `posicion_x_m` (el puesto lo sigue) o se baja `radio_zona_juego_m` y el test dice qué no cabe.

### Antes y después

Antes, la mesa iba junto al caballete (a 65 cm de la línea de la pieza y 95 cm hacia el alumno, en el lado de la mano libre) y el gancho en el lado de la
pistola; podía estorbar a la pieza. Esa colocación (`lado_mesa_m` y `delante_mesa_m`) **se ha borrado**.

## 4. El alerón, 3 cm hacia la derecha (22 nov 2026)

Con la mesa a 55 cm de la pared (`distancia_pared_mesa_m`, decisión de Fede para el área de juego), el pie izquierdo del
colgador del **alerón** (la pieza más larga, 1,4 m, colgada con los postes a 22 cm de sus extremos) pisaba **1,5 cm** el
puesto de preparación. La mesa no se mueve: la pieza se corre **3 cm hacia la derecha del alumno** con
`desplazamiento_lateral_m = 0.03` en `data/piezas/aleron.tres` (campo nuevo de las fichas de pieza; + hacia la pared de los
menús, 0 = centrada; las demás piezas siguen centradas). Queda 1,5 cm de hueco. Siguen en verde las demás comprobaciones
de este documento: nada se solapa (menús, cartel, puesto, puerta, mandos y piezas), los menús se ven enteros con cada
pieza y el puesto queda al alcance (`tests/test_colocacion_cabina.gd`, `tests/ui/test_anclaje_paneles.gd` y
`tools/comprobar_menus.sh`).

## Qué no se ha podido probar sin gafas

Está en `pruebas-pendientes-gafas.md`: el cartel legible a la distancia, el puesto cómodo de alcanzar, la distancia al caballete y que el alumno no choque
con la pared ni con el cable.
