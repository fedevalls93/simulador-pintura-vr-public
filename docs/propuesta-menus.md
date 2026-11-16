# Propuesta: cómo organizar los menús de selección

**Estado:** **aprobada por Fede el 16 nov 2026 (alternativa C)**, con los cambios del apartado
[«Decisiones aprobadas»](#decisiones-aprobadas-16-nov-2026) y la [fase 3d](#11-fase-3d-rutina-previa-hecha-con-las-manos).
El único cambio de `data/` de este PR es el de `productos_permitidos` en 2 piezas (tabla de abajo), con su test.
**Fase 3a hecha (16 nov 2026):** el paso «¿Qué trabajo vas a hacer?», `data/trabajos/` y Bicapa y Tricapa en el
alerón y el panel curvo de carenado (ver «Pendiente para la fase 3a», ya cumplido).
**Paso 4 «Antes de pintar» hecho (16 nov 2026):** la rutina previa en 6 pasos numerados con los datos de la ficha
(✓ verde / ⚠), la lista de «hecho» (limpiar la pistola, drenar el filtro de aire; provisional hasta la fase 3d),
«Preparar el equipo» entre capas, la ayuda de oreo (solo aprendizaje) y el vocabulario del libro. Detalle y lo que
queda por probar con gafas: `ui/README.md`, `docs/menus.md` y `docs/pruebas-pendientes-gafas.md`. Qué se ha
decidido al implementarlo: `docs/menus.md`, «Antes de pintar».

## Decisiones aprobadas (16 nov 2026)

Mandan sobre lo que diga el resto del documento (los apartados 2–10 son la propuesta tal como se presentó).

1. **Alternativa C:** 4 pasos. El paso 3 es **«¿Qué trabajo vas a hacer?»** y el 4, **«Antes de pintar»**
   (rutina previa guiada).
2. **Trabajos** (nombres definitivos; **sin cuatricapa**). Espesores secos de `data/` (objetivo y tolerancia):

   | Grupo | Trabajo (texto del menú) | Apunta a | Espesor seco | Nota |
   |---|---|---|---|---|
   | Fondos | **Anclaje** | producto `anclaje_wash_primer` | 8 µm (6–10) | |
   | Fondos | **Imprimación epoxi** | producto `imprimacion_epoxi` | 20 µm (15–23) | |
   | Fondos | **Aparejo** | producto `aparejo_2k` | 57 µm (38–76) | `aparejo_2k.tres` **no se cambia** (su `tipo = "acabado"` se queda; el grupo lo da la ficha del trabajo, no el producto) |
   | Acabados | **Acabado monocapa (esmalte)** | producto `acabado_poliuretano` (solo el esmalte, una capa) | 60 µm (51–76) | Decidido el 16 nov: monocapa = esmalte solo |
   | Acabados | **Bicapa** | sistema `bicapa` | base 17,5 + barniz 55 µm | |
   | Acabados | **Tricapa** | sistema `tricapa` | base 17,5 + intermedia 15 + barniz 55 µm | |
   | Acabados | **Sistema aeronáutico completo** | sistema `aeronautico` | anclaje 8 + imprimación 20 + aparejo 57 + acabado 60 µm | Las **4 capas** (confirmado el 16 nov) |

   **Confirmado por Fede (16 nov 2026):** «Sistema aeronáutico completo» = el sistema `aeronautico`, de **4 capas**
   (anclaje → imprimación → aparejo → esmalte). El sistema de **2 capas** (`monocapa`: imprimación → esmalte) **no
   se ofrece como trabajo por ahora**. Sigue en `data/sistemas/`, y en la **fase 3a** se decide si sale y con qué
   nombre.
3. **Dónde se guardan:** carpeta nueva **`data/trabajos/`**, una ficha por trabajo con su nombre, su grupo
   (fondo / acabado), su orden en la lista y a qué producto o sistema apunta. Se crea en el PR que implemente el
   paso 3.
4. **Filtrado por pieza:** un trabajo sale en una pieza solo si la pieza lo admite. Regla: el producto (o
   **todas** las capas del sistema) está en `productos_permitidos` de la pieza. Ver la tabla de abajo.
5. **La rutina previa no tiene peso propio en la nota.** Si un paso se hace mal o no se hace, la consecuencia
   sale **sola**, como defecto en el mapa de espesor (descuelgue, cráteres, motas…), con su causa en el informe
   («cráteres: no drenaste el filtro de aire»). Lo que reste depende del nivel (apartado 11.1).
6. **Nombres de pasos:** «**Limpiar la pistola**» y «**Drenar el filtro de aire**».
7. **Cambio de diseño:** siempre que se pueda, los pasos de la rutina se hacen **con las manos en el
   simulador**, no con casillas: mezclar con vaso graduado, medir la viscosidad con la copa, purgar la pistola en
   un cubo, prueba de abanico en una probeta, drenar el filtro de aire, colar la pintura y desengrasar. La lista
   de «hecho» queda **solo** para lo que no se implemente. Va en una **fase 3d aparte** (apartado 11). Todo debe
   funcionar también **en modo escritorio** y **sin coste de render nuevo en las Pico**.
8. **Sistemas en las piezas (aprobado):** se añaden productos a `productos_permitidos` para que Bicapa, Tricapa
   y Sistema aeronáutico completo salgan en alguna pieza. **En este PR, solo el panel plano y el panel
   remachado** (Sistema aeronáutico completo). El alerón y el panel curvo de carenado pasarían a 5 productos y
   la pantalla «Producto y modo» de hoy no cabría sin desplazar (faltan 111 px; medido). Por eso **pasan a
   admitir Bicapa y Tricapa en la fase 3a**, con el paso «¿Qué trabajo vas a hacer?», donde caben (ver
   «Pendiente para la fase 3a», abajo). Decisión de Fede del 16 nov 2026.
9. **Fase 3d: práctica rápida, feria y niveles:** ver el apartado 11.1 (reglas 5 y 7).

### Tabla pieza → trabajos (para que la revise Fede)

Con los `productos_permitidos` **después de este PR** y la regla del punto 4. ✓ = sale; — = no sale;
★ = el que pide la pieza (su `producto_id`), que va el primero de su columna. **Negrita** = nuevo en el PR de
la fase 3a (Bicapa y Tricapa en el alerón y el panel curvo) o en el anterior (aparejo y anclaje, Sistema
aeronáutico completo en los dos paneles).
La fija el test `tests/piezas/test_piezas_trabajos.gd`: si alguien cambia una pieza o un sistema, falla y dice cuál.

| Pieza | Anclaje | Imprimación epoxi | Aparejo | Acabado monocapa (esmalte) | Bicapa | Tricapa | Sistema aeronáutico completo |
|---|---|---|---|---|---|---|---|
| Alerón | — | ✓ | — | ★ | **✓** | **✓** | — |
| Borde de ataque (NACA 2412) | — | ★ | — | ✓ | — | — | — |
| Capó de motor | — | ✓ | — | ★ | — | — | — |
| Compuerta de tren | — | ★ | — | ✓ | — | — | — |
| Panel curvo de carenado | — | ✓ | — | ★ | **✓** | **✓** | — |
| Panel plano de calibración | ✓ | ★ | **✓** | ✓ | — | — | **✓** |
| Panel con pestañas, nervio y remaches | **✓** | ★ | ✓ | ✓ | — | — | **✓** |
| Puerta de inspección | — | ★ | — | ✓ | — | — | — |
| Sección de fuselaje | — | ✓ | — | ★ | — | — | — |

**Lo cambiado en `data/piezas/`** (los comentarios de cada ficha dicen por qué):

| Pieza | Añadido a `productos_permitidos` | Trabajos que gana | Queda con |
|---|---|---|---|
| Panel plano de calibración | `aparejo_2k` | Aparejo, Sistema aeronáutico completo | 4 productos |
| Panel con pestañas, nervio y remaches | `anclaje_wash_primer` | Anclaje, Sistema aeronáutico completo | 4 productos |

### Fase 3a (paso «¿Qué trabajo vas a hacer?»): hecho el 16 nov 2026

Hecho en el mismo PR que el paso «trabajo»:

| Pieza | Añadido a `productos_permitidos` | Trabajos que gana | Queda con |
|---|---|---|---|
| Alerón | `barniz_2k`, `intermedia_perlada` (ya tenía `base_bicapa`) | **Bicapa**, **Tricapa** | 5 productos |
| Panel curvo de carenado | `base_bicapa`, `intermedia_perlada` (ya tenía `barniz_2k`) | **Bicapa**, **Tricapa** | 5 productos |

El sistema de 2 capas (`monocapa`: imprimación → esmalte) **no sale como trabajo** (decisión del 16 nov); sigue
en `data/sistemas/`.

Con esto, **todos** los trabajos salen en alguna pieza y la lista `PENDIENTES_FASE_3A` de
`tests/piezas/test_piezas_trabajos.gd` ya no existe: el test fija la tabla de arriba y comprueba que
`data/trabajos/` es exactamente la lista aprobada. El paso «trabajo» sí filtra los sistemas por pieza (antes se
ofrecían todos).

**Comprobado (con test):**

- **Espesor objetivo.** Ninguna de las 2 piezas fija su propio espesor (`espesor_seco_*_um = 0`), así que cada
  producto se evalúa con el **suyo** y cada capa de un sistema con el **de la capa**. El test recorre todas las
  piezas, todos sus productos y todas las capas de los sistemas que admiten, y comprueba en cada caso que hay
  objetivo y que se cumple mínimo ≤ objetivo ≤ máximo.
- **Modo feria.** Sigue en el panel plano con el esmalte monocapa a 60 µm. Lo comprueban el test nuevo y los que
  ya había del arranque de la feria (`tests/feria/test_modo_feria_escena.gd`: pieza y producto del reto).
- **El menú de hoy sin desplazar.** Mientras no llegue el paso «trabajo», los productos nuevos también salen
  sueltos en el paso «Producto y modo» de hoy: el panel plano y el remachado pasan a 4 productos, y caben. El
  test que ponía un máximo de 3 (medido con el panel antiguo de 800 px) se ha cambiado. Ahora la comprobación de
  los menús (`tests/ui/recorrido_menus.gd`, dentro de `tools/check.sh`) abre ese paso con la pieza que **más
  productos** ofrece y falla si hay que desplazar. Así se vio que 5 productos no caben (decisión 8).

**Objetivo:** que el alumno entienda **qué vamos a pintar** (qué trabajo de taller hace) y **qué equipo usar**
(y por qué), con el vocabulario del libro, sin perder lo que ya funciona en las gafas.

Leído para escribirla: `CLAUDE.md`, `ui/README.md`, `docs/menus.md`, `docs/capturas/` (y `capturas/menus/`),
`ui/menu/*.gd`, `docs/docente/base-libro.md` (ud. 8, 11, 13 y apartado 6.2), `docs/rendimiento.md`,
`docs/pruebas-pendientes-gafas.md`, `docs/docente/modo-feria.md`, `docs/tutorial.md` y las fichas de
`data/productos/`, `data/sistemas/` y `data/piezas/`.

---

## 1. Resumen en una página

- Hoy el paso 3 se llama **«¿Qué y cómo se pinta?»** y junta en una pantalla tres decisiones distintas:
  **qué producto** (o «sistema de capas», escondido tras un conmutador), **modo** y **dificultad**. El alumno
  elige un *producto de lata* («Imprimación epoxi 2K»), no un *trabajo* («Imprimar la pieza»).
- El paso 4, **«Prepara el equipo»**, son tres columnas de ajustes (boquilla, presión, abanico/color/mano) sin
  orden. El libro (ud. 13 y apartado 6.2 del resumen) enseña una **rutina previa con orden**: leer la ficha →
  boquilla → mezcla y viscosidad → presión → abanico y prueba → pintar.
- **Recomiendo la alternativa C** (apartado 5): **mismos 4 pasos**, pero el paso 3 pasa a ser
  **«¿Qué trabajo vas a hacer?»** (tarjetas de trabajo: Imprimar, Aparejar, Acabado monocapa, Bicapa…), con modo
  y dificultad en una franja compacta debajo; y el paso 4 pasa a ser **«Antes de pintar»**, una **rutina guiada
  con pasos numerados** que salen de la ficha del producto. Sin pasos nuevos para el alumno, **sin coste de
  render nuevo** y sin tocar modo feria, tutorial ni práctica rápida.
- **Decisiones que necesito de ti** (detalle en el apartado 8): (1) A, B o C; (2) qué trabajos aparecen y con
  qué nombre; (3) si los pasos de la rutina que el simulador no puede comprobar (purgar, filtrar, gamuza…) se
  enseñan, se marcan a mano o no salen; (4) si la rutina previa **cuenta para la nota** en examen.

---

## 2. Cómo es hoy el flujo

```
Portada → 1 Alumno → 2 Pieza → 3 Producto y modo → 4 Equipo → Cuenta atrás → Pintando → Resultados
                                (producto suelto ó                (sistema: entre capas → capa → …)
                                 sistema de capas,
                                 modo, dificultad)
```

Atajos que no pasan por 2–3: **práctica rápida** (nombre → Empezar; botón «Equipo» para el paso 4),
**tutorial** (desde el alumno o la portada), **modo feria** (pantallas propias, `feria/`) y **recuperar intento**.

| Paso | Fichero | Qué enseña | Captura |
|---|---|---|---|
| 1 Alumno | `ui/menu/pantalla_alumno.gd` | Nombre con teclado virtual, recientes, botón Tutorial | `capturas/menus/alumno.png` |
| 2 Pieza | `ui/menu/pantalla_pieza.gd` | Piezas en 2 columnas; ficha con descripción, **especificación** (producto recomendado y µm) y zonas críticas; altura | `capturas/menus/pieza.png` |
| 3 Producto y modo | `ui/menu/pantalla_producto_modo.gd` | Conmutador «Producto suelto / Sistema de capas» + lista; Modo (Aprendizaje / Examen); Dificultad (Fácil / Medio / Difícil, con descripción) | `capturas/menus/producto_modo.png`, `capturas/menu-3-producto-modo.png` |
| 4 Equipo | `ui/menu/pantalla_equipo.gd` | Boquilla (las del producto marcadas «Del producto», las otras «Chorrea antes»), caudal, manómetro con el rango del producto, abanico, color, mano normal / capa fina | `capturas/menus/equipo.png` |

**Ojo con las capturas:** las de `docs/capturas/menus/` son del **11 nov** (panel de 1280 × 800, con
desplazamiento y «▼ MÁS ABAJO»). Desde el 13 nov el panel es de 1408 × 1011 y ya no se desplaza. Están
desfasadas **ya hoy**, haya o no cambio de menús: hay que rehacerlas en cualquier caso
(`tools/capturas.sh navegacion`).

---

## 3. Problemas actuales

Ordenados de más a menos importante para el objetivo («qué vamos a pintar y con qué equipo»).

### P1. Se elige una lata, no un trabajo

La lista dice «Esmalte monocapa 2K · Espesor seco 60 µm», «Anclaje wash primer 2K · 8 µm»… El alumno de primer
curso no sabe aún que «imprimar» es la operación y «imprimación epoxi» el producto. El libro organiza el
taller por **operaciones y sistemas** (ud. 8, pp. 268–273: fondos — imprimaciones, aparejos — y acabados
monocapa, bicapa, tricapa, cuatricapa; ud. 13, p. 382: la secuencia de reparación limpieza → imprimación →
aparejo → color → barniz). El menú no usa esas palabras en ningún sitio.

### P2. «Sistema de capas» está escondido y separado de los productos

Para pintar un monocapa *de verdad* (imprimación + esmalte) hay que saber pulsar el conmutador «Sistema de
capas». Los dos caminos (suelto / sistema) son en el fondo el mismo concepto —**un trabajo de una o varias
capas**—, pero se ven como dos listas que se excluyen. Además:

- **Los sistemas no se filtran por la pieza.** Los productos sí (`productos_permitidos` de cada pieza), pero
  `Fichas.sistemas()` se lista entero (`pantalla_producto_modo.gd`, línea 67): en el panel plano, que no admite
  la base bicapa como producto suelto, se puede elegir el sistema Bicapa.
- El detalle de un sistema es una cadena larga («3 capas: Imprimación epoxi 2K → Esmalte… · 80 µm en total»)
  que en dos columnas se parte en 3–4 líneas.

### P3. Tres decisiones de naturaleza distinta en una pantalla

«Qué pinto» (técnico), «con ayudas o sin ellas» (pedagógico) y «con qué tolerancias» (evaluación) van en tres
columnas del mismo peso visual. El título «¿Qué y cómo se pinta?» intenta cubrirlo todo. El profesor suele
fijar modo y dificultad para la clase entera; el alumno solo debería pensar en el trabajo.

### P4. El equipo no sigue el orden del taller ni dice por qué

`pantalla_equipo.gd` tiene tres columnas sin orden ni numeración. El libro da un orden (apartado 6.2:
boquilla según viscosidad y ficha → mezcla/filtrado → viscosidad → presión con comprobador → abanico y prueba
de elipse → probeta) y **por qué** (ud. 3, p. 77; ud. 13, pp. 379–380). Cosas concretas:

- La ficha del producto trae **viscosidad** (`viscosidad_ford4_s`), **manos**, **oreo** y **repintado**, y la
  pantalla no las enseña: el alumno no «lee la ficha» antes de pintar.
- «Chorrea antes» como etiqueta de una boquilla no adecuada es correcto pero suelto; el libro dice «usar el
  pico que especifique el fabricante» (ud. 3, p. 70).
- El tipo de mano (normal / capa fina) está al final de la tercera columna, mezclado con el color.
- La presión fuera de rango ya avisa con el defecto («piel de naranja», «pulverizado seco»): **esto está bien**
  y hay que conservarlo.

### P5. En un sistema, el equipo solo se prepara para la primera capa

`GestorSesion.seleccionar_sistema()` pone como producto el de la **capa 0** «mientras no se pinte»; la
pantalla del equipo se prepara para ese producto. Entre capas (`pantalla_entre_capas.gd`) no hay acceso al
equipo y el menú de mano **no tiene boquilla** (`menu_mano.gd`, línea 17). En el aeronáutico completo el
aparejo pide 1,4 mm y el barniz/acabado 1,2–1,3: el alumno no puede cambiar de pico entre capas, cuando el
libro recomienda incluso «una pistola distinta para cada trabajo» (ud. 3, p. 70).
*(Lo he deducido leyendo el código; conviene comprobarlo en escritorio antes de tocar nada.)*

### P6. Vocabulario: casi bien, con dos huecos

- Defectos: el código usa **descuelgue** (125 veces), **piel de naranja**, **pulverizado seco**,
  **sin cubrir**, **sobrecargado**, y en algún texto **chorrea / chorreado / chorreras**. El libro usa
  **descuelgue** (ud. 14, p. 409) y **falta de cubrición** (ud. 14, p. 405). Propuesta: «descuelgue» en todo
  (también en la boquilla: «Descuelga antes» en vez de «Chorrea antes») y «falta de cubrición» donde hoy dice
  «sin cubrir» **en textos para el alumno** (el mapa de calor puede seguir diciendo «falta»).
- Capas: no aparecen **fondo**, **aparejo** como operación, **mano cargada / media / poco cargada**
  (ud. 13, p. 381), **oreo** ni **hasta mate** en el menú; sí aparecen en «Dejar secar». El paso 3 debería usar
  «fondo» y «acabado» como agrupación.
- Dato raro en `data/` (no lo cambio, lo apunto): `aparejo_2k.tres` tiene `tipo = "acabado"`. Si los trabajos
  se agrupan por `tipo`, el aparejo saldría como acabado. Es una razón más para no deducir el trabajo del
  `tipo` (ver apartado 5).

### P7. La pieza ya dice qué se pinta, pero el paso 3 no lo aprovecha

La ficha de la pieza enseña **«ESPECIFICACIÓN: Imprimación epoxi 2K · 20 µm seco (15–23 µm)»** —es lo más
parecido a una orden de trabajo que hay— y luego el paso 3 vuelve a ofrecer todos los productos, con el
recomendado marcado solo con «· recomendado» al final del detalle.

---

## 4. Lo que ya funciona y no hay que tocar

| Qué | Por qué no tocarlo |
|---|---|
| **Modo feria** (`feria/`, `InterfazFeria`) | Pantallas propias, `MenuSesion.suspender(true)`: no pasa por los pasos 1–4. Ningún cambio de esta propuesta le afecta. Su reto fija «esmalte monocapa, Fácil» en `data/feria/`. |
| **Tutorial** (`tutorial/`, `PantallasTutorial`) | Sustituye las pantallas del menú y nunca usa sistema (`sistema_efectivo()` devuelve `null` en tutorial). La rutina previa **no** debe colarse en el tutorial de principiantes. |
| **Práctica rápida** | Nombre → Empezar, con la configuración anterior. Es la forma real de dar clase con un alumno tras otro: **no se añade ningún paso** en este camino. Su botón «Equipo» abriría la rutina nueva. |
| **Navegación común** (`MarcoMenu`) | Atrás abajo a la izquierda, Aceptar amarillo abajo a la derecha, A/B en los mandos, «sin perder lo elegido». Toda pantalla nueva o cambiada sigue heredando de `MarcoMenu`. |
| **Legibilidad** (`data/legibilidad/por_defecto.tres`) | Texto ≥ 1°, títulos ≥ 1,5°, botones ≥ 2,5° de alto, 5 % de aire. **Se mantienen tal cual.** En el panel principal (1,1 m = 1408 px, a 0,96 m) eso es: letra ≥ 22 px, títulos ≥ 32 px, botones ≥ 54 px de alto. Hoy se cumple con margen (1,22° / 2,34° / 2,99°). |
| **Sin desplazar** | Todo el contenido se ve a la vez en 60° × 45°. `tools/comprobar_menus.sh` falla si una pantalla nueva lo necesita. Las pantallas que propongo están dimensionadas para caber (apartado 6). |
| **Avisos de equipo con su defecto** | «Fuera de rango: piel de naranja / pulverizado seco», «(se puede pintar igual)»: el alumno puede equivocarse y se evalúa. Se conserva. |
| **Paso 2 (pieza)** | Funciona y ya enseña la especificación. Solo cambiaría una línea de texto (apartado 6). |
| **Entre capas y «Dejar secar»** | Funciona; solo se le añadiría el acceso al equipo (P5). |

---

## 5. Rendimiento en las Pico: qué se sabe

Lo que dice `docs/rendimiento.md`:

- **Única medida con gafas en el menú: 5 nov 2026**, 72 FPS y GPU 4,5 ms, con escala de render **0,8**.
- Desde entonces: escala subida a **1,0** (≈ 56 % más píxeles por ojo), cabina horneada (más barata) y paneles
  agrandados el **13 nov** (principal de 1280 × 800 a 1408 × 1011, ≈ 39 % más píxeles en su SubViewport).
  **Nada de eso se ha medido aún con las gafas** (pendiente en `docs/pruebas-pendientes-gafas.md`,
  «Menús sin desplazar…», punto 3).
- Por tanto **no hay medidas recientes** que digan qué pantalla del menú va justa. Lo único medido en headless
  es el cambio de pantalla: 4–11 ms en el PC (×3–4 en las Pico), repartido.

Cómo afecta a los menús: el panel principal es **un SubViewport 2D** redibujado a 36 veces/s en las Pico. Su
coste depende de los **píxeles del panel** y de cuánto se redibuja, **no** de cuántas tarjetas tenga. Añadir
botones, textos o un dibujo 2D sencillo (rectángulos, una elipse) es despreciable. Lo que **sí añade coste
de render** y hay que marcar:

1. **Un segundo SubViewport** (por ejemplo, una miniatura 3D de la pieza o del corte de capas).
2. **Una superficie pintable más** (una probeta real para la «prueba de abanico»): otro mapa de espesor,
   otro shader en GPU por frame mientras se pinta en ella.
3. **Agrandar otra vez el panel** o subir su resolución.
4. **Animaciones continuas** en el panel (no cambian el tope de 36 Hz, pero impiden que el panel se quede
   quieto).

En las alternativas de abajo marco con **⚠ render** lo que entra en esa lista.

**Antes de implementar cualquier cosa con ⚠ render**, hay que hacer la medida pendiente: menú y paso 4 con la
línea `[rendimiento]` de `adb logcat` (FPS y GPU ms) en la Pico con escala 1,0.

---

## 6. Alternativas

### A. Retoque de textos (mismo flujo, mismas pantallas)

Cambiar solo palabras y orden dentro de las pantallas que ya hay.

- Paso 3: título «¿Qué vas a pintar?»; rótulos «FONDOS» y «ACABADOS» separando la lista de productos (sin
  deducirlo del `tipo`, ver P6); el producto recomendado de la pieza el primero y marcado «Lo que pide la
  pieza»; conmutador renombrado a «Una capa / Sistema completo»; sistemas filtrados por la pieza.
- Paso 4: título «Antes de pintar»; columnas numeradas 1 Boquilla · 2 Presión · 3 Abanico · 4 Mano y color;
  una línea arriba con la ficha: «Ficha: 2 manos · 19 s copa Ford 4 · oreo 10 min».
- Vocabulario: «Descuelga antes», «falta de cubrición».

| Pros | Contras |
|---|---|
| Lo más barato; riesgo casi nulo | No resuelve P1 de fondo: se sigue eligiendo la lata |
| Ni un test de flujo cambia | El conmutador sigue escondiendo los sistemas (P2) |
| Sin coste de render | Modo y dificultad siguen mezclados con el trabajo (P3) |
| | No arregla el equipo entre capas (P5) |

**Coste de render:** ninguno.

### B. Flujo de 5 pasos: trabajo, cómo, rutina

```
1 Alumno → 2 Pieza → 3 Trabajo → 4 Modo y nivel → 5 Antes de pintar
```

- **3 Trabajo:** solo tarjetas de trabajo (como C, abajo), grandes, con dos líneas cada una.
- **4 Modo y nivel:** Aprendizaje / Examen y Fácil / Medio / Difícil, con su explicación completa. El profesor
  puede dejarlo fijado (opción en `data/sesion/`) y entonces el paso se salta.
- **5 Antes de pintar:** la rutina guiada (como C).

| Pros | Contras |
|---|---|
| Cada pantalla, una sola pregunta: lo más claro para el alumno | **Un paso más** para cada alumno: con un alumno tras otro, son 2–3 clics más por práctica |
| Sitio de sobra: textos completos y descripciones largas de la dificultad | La cabecera pasa a 5 pasos: hay que comprobar que caben en la barra junto al título y los botones «Menú» y «Fichas» |
| Separa lo del profesor (modo, nivel) de lo del alumno | Más tests y capturas que cambiar (todos los que recorren el flujo: `PASO_EQUIPO` pasa de 3 a 4) |
| | El paso «saltable» añade un caso más a la navegación de Atrás |

**Coste de render:** ninguno (son pantallas 2D en el mismo panel). **⚠ render** solo si en el paso 5 se
añade la probeta pintable (opcional, ver C).

### C. 4 pasos: «trabajo» con franja de modo, y rutina guiada (recomendada)

```
1 Alumno → 2 Pieza → 3 ¿Qué trabajo vas a hacer? → 4 Antes de pintar
```

**Paso 3 — «¿Qué trabajo vas a hacer?»** (sustituye a `PantallaProductoModo`):

```
 ¿QUÉ TRABAJO VAS A HACER?                     Pieza: Panel plano · pide imprimación epoxi 20 µm
 FONDOS                                        ACABADOS
 [ Imprimar (epoxi)        ]  ◄ lo que pide    [ Acabado monocapa          ]
 [ 1 capa · 20 µm (15–23)  ]    la pieza       [ esmalte · 60 µm (51–76)   ]
 [ Anclar (wash primer)    ]                   [ Monocapa completo         ]
 [ 1 capa · 8 µm (6–10)    ]                   [ imprimar + esmalte · 2 capas ]
 [ Aparejar                ]                   [ Bicapa  (base + barniz)   ]
 [ 1 capa · 57 µm          ]                   [ Sistema aeronáutico       ]
                                                [ 4 capas: anclar → … → acabado ]
 ─────────────────────────────────────────────────────────────────────────────
 MODO  [ Aprendizaje | Examen ]        NIVEL  [ Fácil | Medio | Difícil ]
 Fácil: tolerancias amplias para empezar; se perdona más la distancia, el ritmo y el solape.
 ‹ ATRÁS                                                         SIGUIENTE: ANTES DE PINTAR
```

- **Un trabajo** = un producto suelto **o** un sistema; desaparece el conmutador. Se agrupan en **Fondos** y
  **Acabados** (vocabulario de ud. 8, p. 268). Un sistema completo se reconoce por «N capas» en la segunda línea.
- **Solo los trabajos que admite la pieza** (productos de `productos_permitidos` y sistemas cuyas capas estén
  todas permitidas o, si decides otra regla, la que digas). Arregla P2.
- **El trabajo que pide la pieza, el primero y marcado** («lo que pide la pieza»), y la línea de arriba repite
  la especificación del paso 2. Arregla P7.
- **Modo y nivel en una franja abajo** con botones segmentados (64 px de alto ≥ 54 px mínimo); la descripción
  larga solo del nivel elegido, en una línea. Arregla P3 sin añadir paso.
- **De dónde sale el nombre del trabajo** («Imprimar», «Aparejar», «Acabado monocapa»…): **no** del `tipo` del
  producto (ver P6, el aparejo dice «acabado»). Dos opciones, a decidir:
  1. Un campo nuevo en cada ficha de producto y sistema (`nombre_trabajo`, `grupo` = fondo/acabado). Es
     **cambio de `data/`**: iría en el PR que lo implemente, no en este.
  2. Una carpeta `data/trabajos/` con una ficha por trabajo que apunta a un producto o a un sistema. Más
     ficheros, pero el profesor puede ocultar o renombrar trabajos sin tocar productos (y el editor de fichas
     lo podría mostrar).
  Recomiendo la **2**: separa «lo que se enseña al alumno» de «los datos técnicos del producto».

**Paso 4 — «Antes de pintar»** (sustituye a `PantallaEquipo`; misma interfaz con la pistola):

```
 ANTES DE PINTAR · Imprimación epoxi 2K (capa 1 de 1)
 ┌────────────────────────────┐  ┌────────────────────────────────────────────┐
 │ 1 Lee la ficha        ✓    │  │ 2 BOQUILLA (pico y aguja)                   │
 │ 2 Boquilla            ▶    │  │ La ficha pide 1,2–1,4 mm. Usa el pico que   │
 │ 3 Viscosidad          ·    │  │ pide el fabricante (ud. 3).                 │
 │ 4 Presión de aire     ·    │  │ [1,2] [1,3 ✓] [1,4] [1,5] [1,7] [2,0]        │
 │ 5 Abanico y prueba    ·    │  │ Más grande = más caudal; si no es de la     │
 │ 6 Mano y color        ·    │  │ ficha, descuelga antes.                     │
 └────────────────────────────┘  └────────────────────────────────────────────┘
 ‹ ATRÁS                     Todo listo · Ana · Panel plano                 EMPEZAR
```

- **Izquierda:** los pasos de la rutina (apartado 6.2 del libro) en orden, con su estado (✓ hecho, ▶ el que
  estás, · pendiente, ⚠ fuera de la ficha). **Derecha:** el paso elegido, con lo que pide la ficha y el ajuste.
  Lo de hoy (manómetro, − / +, boquillas, colores, mano) se reutiliza tal cual dentro de cada paso.
- Los pasos y de qué dato de la ficha salen (todo existe ya en `data/productos/`):

  | Paso | Qué enseña | Dato de la ficha | Se ajusta |
  |---|---|---|---|
  | 1 Lee la ficha | Producto, espesor seco objetivo y tolerancia, manos, oreo entre manos, repintado | `espesor_seco_*`, `manos_recomendadas`, `tiempo_oreo_s`, `tiempo_repintado_*` | No (solo «Leída») |
  | 2 Boquilla | Las montables; las de la ficha en verde | `boquillas_adecuadas_mm` | Sí |
  | 3 Viscosidad | «La ficha pide 19 s en copa Ford 4 a 20 °C» | `viscosidad_ford4_s` | No (dato; la mezcla **no está** en las fichas: ver decisión 3) |
  | 4 Presión | Manómetro con el rango del producto en verde y el defecto si te sales | `presion_*_bar` | Sí |
  | 5 Abanico y prueba | % y anchura a la distancia de referencia; **dibujo 2D de la elipse** que cambia con el abanico | ficha de la pistola | Sí |
  | 6 Mano y color | Normal / capa fina (con su espesor) y color | `capa_fina_*`, `data/colores/` | Sí |

- **Empezar** está activo siempre que haya trabajo (como hoy: «se puede pintar igual» con el equipo mal). En
  **aprendizaje**, si falta un paso o hay uno en ⚠, el pie lo dice en amarillo. En **examen**, nada de pistas;
  si decides que cuente para la nota (decisión 4), se guarda qué pasos se saltó y con qué valores empezó.
- **Con un sistema:** la rutina se hace **para la capa que toca**, y la pantalla entre capas gana un botón
  **«Preparar el equipo»** que abre esta misma pantalla para el producto de la capa siguiente. Arregla P5.
  En el paso 1 se ve el sistema entero en un **corte de capas 2D** (rectángulos de colores con su espesor, de
  abajo arriba: anclaje, imprimación, aparejo, acabado): dibujo plano, sin coste.
- **Práctica rápida:** su botón «Equipo» abre esta pantalla; el flujo rápido no cambia.
- **Opcional, ⚠ render:** «prueba en probeta» real (rociar sobre una chapa de prueba antes de la pieza, como
  pide el libro, ud. 13, p. 371). Es otra superficie pintable con su mapa: **cuesta GPU** mientras se pinta en
  ella y no es imprescindible para el objetivo. La dejaría fuera hasta tener la medida de las Pico con escala 1,0.
  **→ Aprobado de otra forma:** la probeta va en la fase 3d, calculada en la CPU y sin coste de GPU
  (apartado 11).

| Pros | Contras |
|---|---|
| Resuelve P1, P2, P3, P4, P5 y P7 sin añadir pasos | El paso 3 va más lleno que en B: hay que comprobar que cabe sin desplazar (cálculo abajo) |
| El alumno ve la **rutina del taller** con su orden y el porqué, con el lenguaje del libro | Necesita decidir de dónde salen los nombres de los trabajos (cambio de `data/` en el PR que lo implemente) |
| Mismos 4 pasos: los tests de flujo cambian poco (`PASO_PRODUCTO` y `PASO_EQUIPO` mantienen número) | La rutina tiene más estados (✓ / ▶ / ⚠) que probar |
| Sin coste de render (sin la probeta) | Modo y nivel quedan en una franja: menos sitio para explicar cada nivel (solo el elegido) |
| Feria, tutorial y práctica rápida no cambian | |

**Coste de render:** ninguno sin la probeta; **⚠ render** con la probeta.

**¿Cabe sin desplazar? (paso 3 de C).** Alto útil del panel principal ≈ 1011 px − franja y cabecera (~100) −
márgenes (72) − título (~70) − pie (~100) ≈ **670 px**. Tarjetas de trabajo de dos líneas (título 32 px +
detalle 26 px + aire) ≈ 110 px; 4 filas en dos columnas = 4 × 110 + 3 × 8 ≈ **464 px**; franja de modo y nivel
= rótulo + botones de 64 px + una línea de descripción ≈ **140 px**. Total ≈ **604 px < 670**. Justo pero
cabe, **siempre que el detalle de cada tarjeta quepa en una línea** (hoy el de los sistemas no cabe: hay que
acortarlo a «4 capas: anclar → imprimar → aparejar → acabado»). Con más de 8 trabajos para una pieza no
cabría: habría que poner tres columnas o pasar a la alternativa B. `tools/comprobar_menus.sh` lo dirá.

---

## 7. Coste por pantalla (alternativa recomendada, C)

«Pequeño» ≈ una tarde de trabajo de Claude con sus tests; «medio» ≈ un día; «grande» ≈ dos o más.

| Pantalla | Qué cambia | Coste | Render |
|---|---|---|---|
| 1 Alumno | Nada | — | — |
| 2 Pieza | Rótulo «ESPECIFICACIÓN» → «LO QUE HAY QUE PINTAR» (opcional) | Pequeño | — |
| 3 Trabajo | Pantalla nueva sobre `MarcoMenu` que sustituye a `PantallaProductoModo`; trabajos agrupados, filtrados por pieza, recomendado primero; franja de modo y nivel; fichas de trabajo (`data/trabajos/` o campo nuevo) | **Medio** | Ninguno |
| 4 Antes de pintar | Reorganizar `PantallaEquipo` en rutina con pasos y estados; paso 1 con la ficha y el corte de capas 2D; paso 5 con la elipse 2D | **Medio–grande** | Ninguno (2D) |
| Entre capas | Botón «Preparar el equipo» que abre la rutina para la capa siguiente; volver | Pequeño–medio | Ninguno |
| Práctica rápida | El botón «Equipo» abre la rutina (ya lo hace con la pantalla actual) | Pequeño | — |
| Cabecera | Nombres de los pasos: «Alumno · Pieza · Trabajo · Antes de pintar» | Pequeño | — |
| Textos de defectos | «Chorrea antes» → «Descuelga antes»; «sin cubrir» → «falta de cubrición» en textos del alumno | Pequeño | — |
| Probeta (opcional) | Superficie de prueba pintable | Grande | **⚠ render** |
| Feria, tutorial, pausa, menú de mano, resultados | Nada | — | — |

Para comparar: **A** sería «pequeño» en los pasos 3 y 4; **B** sería como C más una pantalla «Modo y nivel»
(pequeño–medio) y el cambio de numeración de pasos en todo el flujo (medio).

---

## 8. Qué tests, capturas y documentos cambian

### Tests (alternativa C)

| Test | Por qué cambia |
|---|---|
| `tests/test_flujo_menus.gd` (`test_flujo_completo`, `test_examen_sin_ayudas_y_cambiar_pieza`) | Pulsa los botones del paso 3 (`botones_producto`, `botones_modo`) |
| `tests/ui/test_menus_sistemas.gd` (`test_elegir_sistema_en_el_paso_producto`) | Usa `boton_ver_sistemas`, que desaparece |
| `tests/ui/test_equipo_y_colores.gd` (`test_el_paso_del_equipo_va_tras_el_producto`, `test_la_pantalla_y_el_menu_de_mano_usan_los_mismos_valores`, `test_tipo_de_mano…`, `test_colores_en_la_preparacion`) | Los controles pasan a estar dentro de pasos de la rutina |
| `tests/ui/test_navegacion_menus.gd` | Atrás / Aceptar de los pasos 3 y 4 (nuevo texto de Aceptar) |
| `tests/ui/recorrido_menus.gd` | Ids `producto_modo` y `equipo` y cómo se llega a ellos; **todos** los comprobadores (`test_sin_desplazar_menus`, `test_legibilidad_menus`, `test_puntero_paneles`, `comprobar_menus.sh`) recorren estas pantallas y validarán solas las nuevas |
| `tests/test_escena_principal.gd`, `tests/tutorial/test_tutorial_flujo.gd`, `tests/rendimiento/medicion_practica_larga.gd` | Llegan al paso 3 o 4 por nombre de pantalla o constante |
| **Nuevos** | Trabajos filtrados por la pieza (incluidos sistemas); el recomendado sale el primero; la rutina marca ⚠ con boquilla o presión fuera de ficha; «Preparar el equipo» entre capas cambia la boquilla para la capa siguiente; la franja de modo y nivel conserva lo elegido al volver con Atrás |

Con **A** solo cambian los tests que comprueban textos concretos (pocos). Con **B**, además, todos los que usan
`PASO_EQUIPO` (pasa de 3 a 4) y la cabecera de 5 pasos.

### Capturas

| Captura | A | B | C |
|---|---|---|---|
| `docs/capturas/menus/producto_modo.png` | Rehacer | Sustituir (trabajo + modo y nivel) | Sustituir (trabajo) |
| `docs/capturas/menus/equipo.png` | Rehacer | Sustituir (rutina) | Sustituir (rutina; una por paso o la del paso 2) |
| `docs/capturas/menu-3-producto-modo.png` | Rehacer | Sustituir | Sustituir |
| `docs/capturas/menus/pieza.png`, `menu-2-pieza.png` | — | Rehacer si cambia el rótulo | Rehacer si cambia el rótulo |
| Nueva: entre capas con «Preparar el equipo» | — | Sí | Sí |
| `docs/capturas/menus/*` (todas) | **Rehacer en cualquier caso**: son del 11 nov, antes de agrandar los paneles | ← | ← |

Se generan con `tools/capturas.sh navegacion` y `tools/capturas.sh` (los guiones de `tests/capturas/` tienen
los nombres de pantalla y habrá que ajustarlos).

### Documentos

`ui/README.md` (flujo, pasos 3 y 3 bis), `docs/menus.md` (tabla de auditoría), `docs/docente/manual-profesor.md`
(p. 167: «Producto y modo… Sistema de capas»), `docs/primer-arranque.md`, `docs/como-ejecutar.md`,
`docs/pruebas-pendientes-gafas.md` (cómo elegir un sistema) y la guía del alumno
(`docs/docente/guia-rapida-alumno.md`).

---

## 9. Recomendación

**Alternativa C**, en dos PR:

1. **Paso 3 «trabajo» + vocabulario** (medio). Lo que más ayuda a entender «qué vamos a pintar», sin pasos nuevos.
2. **Paso 4 «Antes de pintar» + «Preparar el equipo» entre capas** (medio–grande). La rutina del libro y el
   arreglo de la boquilla entre capas.

Dejar la **probeta pintable** fuera hasta medir los FPS del menú en la Pico con escala 1,0. Si con gafas
alguna pantalla nueva no cabe o se lee justa, el plan B es partir el paso 3 en dos (alternativa B), no reducir
la letra.

---

**Plan aprobado** (16 nov 2026): (1) **fase 3a:** paso 3 «trabajo», con `data/trabajos/`, el filtrado por
pieza, el vocabulario y **Bicapa y Tricapa en el alerón y el panel curvo de carenado** (ver «Pendiente para la
fase 3a»); (2) paso 4 «Antes de pintar» como guía en el panel, con «Preparar el equipo» entre capas; (3) la
**fase 3d** (apartado 11): los pasos de la rutina hechos con las manos, en varios PR.

## 10. Decisiones que necesitaba de Fede (respondidas)

Respuestas del 16 nov 2026: 1 → **C**. 2 → la lista de «Decisiones aprobadas», sin cuatricapa. 3 → los pasos se
hacen **con las manos** (fase 3d); la lista de «hecho» queda solo para lo que no se implemente. 4 → **no hay
peso aparte**: la consecuencia sale como defecto con su causa. 5 → se filtra por lo que admite la pieza (tabla
pieza → trabajos). 6 → **`data/trabajos/`**. 7 → `aparejo_2k.tres` **no se cambia**. Las preguntas originales:

1. **¿A, B o C?** (Recomiendo C.)
2. **Lista de trabajos y sus nombres.** Propuesta: Fondos — *Anclar (wash primer)*, *Imprimar (epoxi)*,
   *Aparejar*; Acabados — *Acabado monocapa* (solo esmalte), *Monocapa completo* (imprimar + esmalte), *Bicapa*,
   *Tricapa*, *Sistema aeronáutico completo*. ¿Sobra o falta alguno? ¿«Anclar» o «Fosfatar»? ¿Cuatricapa (el libro
   la trae, `data/` no)?
3. **Pasos de la rutina que el simulador no comprueba** (purgar la pistola, filtrar la pintura, mezcla con
   catalizador, gamuza atrapapolvo, pieza a tierra, limpiar al acabar). Opciones: (a) no salen; (b) salen como
   lista para marcar a mano, sin nota; (c) salen y en examen cuentan si se marcan. Y: ¿añadimos la **relación de
   mezcla** a las fichas de producto (hoy no está en `data/`; solo en `valores-pendientes-validar.md`)?
4. **¿La rutina previa cuenta para la nota en examen?** (Hoy el equipo mal elegido solo da avisos y sus
   defectos.) Si cuenta, habría que añadir un apartado en `data/evaluacion/` con su peso.
5. **Regla para ofrecer un sistema en una pieza:** ¿todas sus capas en `productos_permitidos`, o una lista de
   sistemas por pieza?
6. **De dónde salen los trabajos:** carpeta `data/trabajos/` (recomendada) o campo nuevo en productos y sistemas.
7. **Dato a revisar (sin tocarlo aquí):** `data/productos/aparejo_2k.tres` tiene `tipo = "acabado"`. ¿Es
   intencionado?

---

## 11. Fase 3d: rutina previa hecha con las manos

> **16 nov 2026: el diseño detallado de cada paso (gesto con los mandos, cómo se mide, consecuencia, informe, tests
> y coste) está en [`propuesta-fase-3d.md`](propuesta-fase-3d.md)** y manda sobre las tablas 11.2–11.4. Las reglas de
> 11.1 siguen valiendo con un cambio de Fede: en **Fácil** el defecto sale **a tamaño real** (no «leve») y no resta
> nota. El orden pasa a **3 PR**.

**Qué es:** los pasos de la rutina del libro (apartado 6.2 de `base-libro.md`; ud. 2, 3, 13 y 14) se hacen
**con los objetos del taller** en una **mesa de preparación** dentro de la cabina, y no marcando casillas. El
panel «Antes de pintar» (paso 4) sigue existiendo como **guía**: dice qué toca, enseña lo que pide la ficha y
marca cada paso cuando el simulador **ve** que se ha hecho. Solo los pasos que no se implementen físicamente
llevan un botón «Hecho».

**Qué no es:** no hay nota aparte por la rutina (decisión 5). Lo que se hace mal **cambia cómo sale la
pintura**, y eso se ve en el mapa de espesor, en los defectos y en su causa en el informe.

### 11.1 Reglas de la fase (valen para todos los pasos)

1. **Modo escritorio obligatorio.** Cada paso tiene su manejo con ratón y teclado: clic para coger o soltar,
   arrastrar para mover, rueda para inclinar (verter) o girar (válvula), y la tecla de acción del paso. Con
   gafas: grip para coger, inclinar la mano para verter y gatillo para la acción. El mismo código decide el
   resultado con los dos manejos (como `PunteroMenu` con ratón y mando).
2. **Sin coste de render nuevo en las Pico mientras se pinta.** Los objetos de la mesa se **ocultan al empezar
   la cuenta atrás** (un nodo oculto no se dibuja), así que **pintando, el coste es el de hoy**. Durante la
   rutina sí se ven: es la fase más holgada (en el menú se midieron 72 FPS y GPU 4,5 ms; falta repetir la medida
   con escala 1,0). Para que ahí tampoco suba de forma apreciable:
   - mallas sencillas (≤ 500 triángulos cada objeto), **material sin sombreado** y **el mismo atlas horneado** de
     la cabina (cero texturas nuevas, cero luces, cero sombras);
   - la mesa y lo que no se mueve, **horneados dentro de la malla de la cabina** (Blender): cero llamadas de
     dibujo nuevas;
   - **sin partículas ni simulación de fluidos.** Verter, el chorro de la copa o el agua del filtro son un
     cilindro o un plano que se escala; los niveles son un número;
   - **sin raycasts por partícula.** Como mucho, un rayo por frame del objeto que está en la mano;
   - presupuesto vigilado por un test (como `tests/rendimiento/test_coste_escena_pico.gd`): con la mesa
     visible, **≤ 8 mallas y ≤ 3.000 triángulos más** que el menú de hoy (19 mallas, ~10.100 triángulos), y
     **0** más pintando.
3. **Valores técnicos en `data/`**, nunca en el código: una ficha `data/rutina/por_defecto.tres` (qué pasos
   están activos en cada nivel de dificultad, tolerancias, cuánto defecto genera cada fallo) y los campos nuevos
   de los productos (relación de mezcla y tolerancia de viscosidad). Todo `# PENDIENTE VALIDAR (Fede)`.
4. **Los defectos salen del mapa de espesor** (principio 2 de `CLAUDE.md`). Un fallo de la rutina **no pinta
   una etiqueta**: cambia el depósito. Por ejemplo, un cráter es un punto donde la pintura se retira y deja
   espesor casi cero en un anillo, y una mota es un punto con espesor de más. Así los detecta
   `evaluation/detector_defectos.gd` con su causa, igual que el descuelgue. **Cráteres y motas son defectos
   nuevos** del detector (hoy no existen): entran en esta fase.
5. **Dónde no se pide la rutina** (decidido el 16 nov): en el **modo feria**, en la **práctica rápida** y en el
   **tutorial de principiantes** la rutina no se pide. El equipo sale **bien preparado de partida**: mezcla y
   viscosidad de la ficha, pistola purgada, filtro drenado, pintura colada y pieza desengrasada, así que esos
   pasos no generan defectos. En práctica rápida hay un **botón opcional «Practicar la rutina»**, junto a
   «Equipo», que la abre para quien quiera hacerla. Si se hace, cuenta igual que en la práctica normal: con las
   reglas del nivel elegido.
6. **Con un sistema de capas:** hay pasos **por sesión** (drenar el filtro, desengrasar) y pasos **por capa**
   (mezclar, colar, viscosidad, purgar, prueba de abanico, limpiar la pistola al cambiar de producto). Entre capas,
   «Preparar el equipo» lleva a los pasos por capa del producto siguiente.

7. **Los pasos existen siempre; el nivel cambia la ayuda y lo que penaliza** (decidido el 16 nov). Nunca se
   quita un paso: en todos los niveles, lo que no se hace o se hace mal **se ve en la pintura**. Lo que cambia:

   | Nivel | Ayuda | Consecuencia del fallo |
   |---|---|---|
   | **Fácil** | **Ayuda visual en todos los pasos:** marca de la cantidad en el vaso, zona verde en el cronómetro de la copa, elipse ideal dibujada en la probeta, flecha a la llave del filtro, zonas por desengrasar resaltadas | El defecto sale en la pieza y en el informe, en versión **leve** (tamaño o número reducido por un factor de `data/rutina/`), y **no resta nota**. En el informe: «leve, sin descuento en Fácil» |
   | **Medio** | **Sin ayuda** en mezclar, viscosidad y probeta. **Aviso al purgar:** si se aprieta el gatillo sobre la pieza sin haber purgado, un aviso («¿Has purgado la pistola?»), una vez por capa. Los demás pasos (drenar, colar, desengrasar, limpiar) con la ayuda de Fácil | **Consecuencia completa en la pintura**, igual que en Difícil (confirmado el 16 nov). La nota la suaviza el propio nivel con sus parámetros de `data/dificultad/` (ver abajo) |
   | **Difícil** | Sin ninguna ayuda | **Completa**: defecto a tamaño real y su descuento en la nota, con los parámetros de Difícil |
   | **Examen** (con cualquier nivel) | Sin ninguna ayuda | **Completa** |

   La guía del panel «Antes de pintar» sigue diciendo **qué paso toca** en todos los niveles, salvo en examen.
   Lo que se quita es la ayuda para **hacerlo bien**. Qué ayudas salen en cada nivel va en `data/rutina/`.

   **Cuánto resta un defecto de la rutina en la nota** (decidido el 16 nov): **no hay valores nuevos para la
   rutina**. Un cráter, una mota o un descuelgue por mala mezcla se tratan como cualquier otro defecto. Restan con
   los parámetros que **ya tiene cada nivel** en `data/dificultad/`: `factor_penalizacion_defectos` (hoy Fácil 0,6,
   Medio 0,6, Difícil 1,4) y `area_minima_defecto_cm2` (mancha mínima que cuenta: Fácil 4, Medio 4, Difícil
   1 cm²). Así Medio tiene en la pintura la misma consecuencia que Difícil, pero resta menos en la nota. La única
   excepción es Fácil, que **no resta** por la rutina (regla aprobada, sin valor numérico).

   **Ojo al implementar (fase 3d, cráteres y motas):** un cráter de 2–3 mm mide ~0,05 cm², por debajo de la
   mancha mínima de **todos** los niveles (1–4 cm²). Si el detector midiera cada cráter por separado, ninguno
   contaría nunca. Los cráteres y las motas se tienen que agrupar por **zona afectada** (la superficie donde están,
   según su densidad), y es el área de esa zona lo que se compara con `area_minima_defecto_cm2`. Es una regla del
   detector, no un valor nuevo.
8. **Defectos proporcionales al error** (decidido el 16 nov). Ningún fallo es «todo o nada»:
   - **Viscosidad:** se **reutiliza el modelo que ya existe**. Hoy el umbral de descuelgue se multiplica por
     `(viscosidad ÷ viscosidad de referencia) ^ exponente` (`AjustesPintura.factor_viscosidad_descuelgue`,
     `paint/ajustes_pintura.gd`), con la viscosidad **de la ficha**. En la fase 3d, ese cálculo usa la
     viscosidad **de la mezcla que ha hecho el alumno**. Más diluyente → menos segundos de copa → descuelga
     antes, en la medida exacta del error. La viscosidad de la mezcla sale de la de la ficha y de cuánto se
     aparta la proporción de diluyente (una ley sencilla con su coeficiente en `data/`). Para la **piel de naranja
     por viscosidad alta** (el libro, ud. 2, p. 47, y ud. 14, p. 409; hoy no se modela) se añade un término
     **de la misma forma**: un factor `(viscosidad real ÷ la de la ficha) ^ exponente` sobre la piel de naranja
     que ya existe.
   - **Catalizador:** la falta de brillo crece con el error de la proporción (|real − ficha| ÷ tolerancia).
   - **Cráteres y motas (nuevos):** su **número** crece con el tamaño del error: agua que queda en el filtro,
     % de superficie sin desengrasar, ml sin colar, segundos que faltaron de purga. Los valores iniciales son
     **visibles pero pequeños**: cráteres de 2–3 mm de diámetro y motas de ~1 mm, pocos por dm² con un error
     grande y casi ninguno con uno pequeño. Todo en `data/rutina/`, `PENDIENTE VALIDAR (Fede)`, para subirlo con
     las gafas si no se notan.

### 11.2 Los pasos, su consecuencia y su coste

Orden en que los propone la guía (el alumno puede cambiarlo; hacer un paso tarde también tiene consecuencia,
por ejemplo desengrasar después de pintar ya no sirve). «Coste» = trabajo de Claude (pequeño ≈ una tarde,
medio ≈ un día, grande ≈ dos o más) y coste de render durante la rutina. **Pintando, el render no sube en
ninguno.**

| # | Paso | Cómo se hace (gafas / escritorio) | Qué mide el simulador | Consecuencia si se hace mal o no se hace (defecto → causa en el informe) | Libro | Datos nuevos | Coste trabajo | Render en la rutina (Pico) |
|---|---|---|---|---|---|---|---|---|
| 0 | **Leer la ficha** | Panel «Antes de pintar», paso 1 (ya en el paso 4 del menú) | — | Ninguna directa; es la referencia de los demás pasos | ud. 13 | — | Incluido en el paso 4 | 0 |
| 1 | **Drenar el filtro de aire** | Grifo de purga del filtro de la toma de aire. Gafas: coger la llave y girar; escritorio: clic en la llave y rueda. El vaso del filtro tiene un nivel de agua que baja mientras está abierto; se cierra cuando sale aire | Agua que queda en el vaso al empezar (fracción) | **Cráteres** repartidos al azar por la pieza, más cuanta más agua queda → «cráteres: agua en la red de aire (no drenaste el filtro de aire)» | ud. 2, pp. 38–39, 52–54; ud. 14, p. 407 | `agua_inicial`, cráteres por unidad de agua (`data/rutina/`) | Medio | 1 malla (llave) + 1 plano (nivel de agua); filtro horneado en la cabina |
| 2 | **Desengrasar** | Trapo con antisilicona. Gafas: coger el trapo y pasarlo por la pieza; escritorio: arrastrar el trapo con el ratón sobre la pieza. Un rayo por frame desde el trapo a la pieza marca la zona limpiada en un **mapa pequeño en la CPU** (32 × 32 por la UV de la pieza) | % de la superficie desengrasada y qué zonas no | **Cráteres / ojos de pez** solo en las zonas sin desengrasar → «cráteres: silicona o grasa en la superficie (zona sin desengrasar)» | ud. 14, p. 407; ud. 13, p. 372 | Tamaño del mapa, cráteres por m² sin desengrasar | Medio | 1 malla (trapo); el mapa no se dibuja en la pieza (solo en el panel, aprendizaje) |
| 3 | **Mezclar con vaso graduado** | Vaso con marcas de la relación de mezcla. Verter de tres latas (pintura, catalizador, diluyente). Gafas: inclinar la lata sobre el vaso; escritorio: clic en la lata y rueda para inclinar. El caudal depende del ángulo; el nivel es un número | Proporción real de cada componente frente a la ficha (± %) | **Mucho diluyente** → la pintura descuelga antes (baja el umbral de descuelgue) → «descuelgue: exceso de dilución en la mezcla». **Poco diluyente** → viscosidad alta (paso 5). **Catalizador fuera de rango** → falta de brillo (de más: cuarteado) en el acabado → «falta de brillo: catalizador de menos» | ud. 8, p. 269; ud. 11, p. 330; ud. 14, pp. 408–412 | `relacion_mezcla` y su tolerancia en cada producto (**hoy no está en `data/`**; los valores están en `valores-pendientes-validar.md`) | Grande (verter es el gesto más delicado de hacer bien con ratón) | 1 vaso + 3 latas (una en la mano a la vez) + 1 cilindro de nivel |
| 4 | **Colar la pintura** | Colador de cono sobre el depósito de la pistola; verter el vaso a través de él (mismo gesto que el paso 3) | Si la pintura pasó por el colador | **Motas** (grumos y partículas) repartidas por la pieza → «motas: pintura sin colar» | ud. 2, p. 53; ud. 13, p. 371 | Motas por ml sin colar | Pequeño (reutiliza verter) | 1 malla (colador) |
| 5 | **Medir la viscosidad con la copa** | Copa Ford 4. Gafas: meter la copa en el vaso, sacarla, y apretar el gatillo cuando el chorro se corta; escritorio: clic para sacar y tecla de acción al corte. El chorro es un cilindro que adelgaza; el cronómetro está en el panel | Segundos medidos frente a los de la ficha (`viscosidad_ford4_s`). Si sale fuera, el alumno corrige con diluyente (vuelve al paso 3) | **Viscosidad alta** → **piel de naranja** → «piel de naranja: viscosidad alta (no ajustaste la mezcla)». **Baja** → **descuelgue** antes. **Sin medir:** no hay defecto por no medir; la consecuencia es la de la mezcla que lleve | ud. 2, p. 47; ud. 14, p. 409 | Tolerancia de viscosidad (± s) por producto; ley viscosidad → umbrales de piel de naranja y descuelgue | Medio | 1 malla (copa) + 1 cilindro (chorro) |
| 6 | **Purgar la pistola** | Cubo de purga. Apuntar la pistola al cubo y apretar el gatillo ~2 s (gafas y escritorio igual que pintar; la pintura que cae en el cubo no se calcula, solo el tiempo con el gatillo dentro del cubo) | Tiempo de purga con el producto nuevo | **Motas** de restos (del producto anterior o del disolvente) en las **primeras pasadas** → «motas: pistola sin purgar» | ud. 3, p. 77; apartado 6.2, paso 2 | Tiempo mínimo de purga, motas por pasada | Pequeño | 1 malla (cubo); ningún chorro nuevo (se reutiliza el cono de pulverización, que ya existe) |
| 7 | **Prueba de abanico en probeta** | Probeta de papel de enmascarar junto a la mesa. Rociar como en la pieza: (a) una pasada para ver la forma del abanico; (b) con las orejetas en vertical y sin mover, hasta que gotee, para ver si el goteo es parejo | Se hizo o no; el alumno **ve** la forma y corrige abanico o presión | Por sí sola no tiene defecto: es la ocasión de ver un fallo antes de la pieza. Si el profesor activa una **boquilla sucia** (opción de `data/rutina/`), el abanico sale torcido; si no se hizo la prueba ni se cambió, la pieza sale con **carga irregular** → «carga irregular: abanico defectuoso (boquilla sucia, no hiciste la prueba)» | ud. 3, pp. 88–89; ud. 13, pp. 371, 379–380 | Boquilla sucia (sí/no, asimetría) | **Grande.** Para que no cueste GPU, la probeta **no usa el pintor de GPU**: su dibujo se calcula **en la CPU, en otro hilo**, con el mismo modelo de depósito (gaussiana elíptica) a **64 × 64**, como `CoberturaEnVivo`, y se sube como textura cada 0,2 s | 1 plano + **1 textura de 16 KB** (la única textura nueva de la fase); 0 pintando |
| 8 | **Limpiar la pistola** | Al terminar (y entre capas, al cambiar de producto), en el mismo cubo: disolvente y gatillo, como al purgar | Si se hizo antes de cambiar de producto o de dejar la pistola | Entre capas: **motas** del producto anterior en la capa siguiente → «motas: pistola sin limpiar entre capas». Al terminar: **aviso en el informe**, sin nota («pistola sin limpiar: en el taller, la siguiente pintura saldría con motas»); con «Repetir», el intento siguiente **del mismo alumno** empieza con la pistola sucia. **Nunca pasa al alumno siguiente** | ud. 3, p. 77 | — | Pequeño (reutiliza el cubo) | 0 (reutiliza el cubo) |

**Pasos que quedan en la lista «Hecho»** (no se implementan con las manos en esta fase): **pasar la gamuza
atrapapolvo**, **pieza a tierra** y **comprobar juntas y piezas de la pistola**. En aprendizaje, la guía los
recuerda con un botón «Hecho». No tienen consecuencia en la pintura, porque el simulador no puede saber si se
hicieron de verdad; quedan anotados en el informe. *(Si más adelante se quiere, la gamuza es la siguiente
candidata: mismo gesto que desengrasar y consecuencia «motas: polvo en la superficie».)*

### 11.3 Orden de trabajo (PR de la fase 3d)

Cada PR deja la rama verde (`tools/check.sh`) y con su prueba en escritorio.

Sigue el orden que dio Fede: primero mezclar, viscosidad, purgar y probeta; **después** drenar el filtro, colar y
desengrasar.

| PR | Contenido | Por qué en este orden |
|---|---|---|
| 3d-1 | Mesa de preparación horneada en la cabina (Blender); objetos sin sombreado; coger y soltar con ratón y con mando; ocultarlos al pintar; test de presupuesto de render | Es la base de todo lo demás, y aquí sale la primera medida de FPS con gafas |
| 3d-2 | Mezclar con vaso graduado y medir la viscosidad con la copa (+ campos de mezcla y tolerancia de viscosidad en `data/productos/`) | Primeros de la lista de Fede. El descuelgue y la piel de naranja ya existen: solo se mueve su umbral. La **falta de brillo** por el catalizador es un defecto nuevo (sale del espesor y del producto, como el brillo de hoy) y se añade aquí |
| 3d-3 | Purgar y limpiar la pistola en el cubo + **motas** en el depósito y en `detector_defectos.gd` (defecto nuevo, con su causa y su descuento) | Las motas hacen falta aquí por primera vez |
| 3d-4 | Prueba de abanico en la probeta (CPU, 64 × 64) y boquilla sucia | Último de la primera tanda; el más caro de hacer |
| 3d-5 | Drenar el filtro de aire + **cráteres** en el depósito y en el detector (defecto nuevo) | Los cráteres hacen falta aquí por primera vez |
| 3d-6 | Colar la pintura (reutiliza el gesto de verter del 3d-2 y las motas del 3d-3) | Pequeño |
| 3d-7 | Desengrasar (mapa de la CPU por la UV de la pieza; reutiliza los cráteres del 3d-5) | Cierra la fase |

### 11.4 Tests y comprobaciones de la fase 3d

- **Lógica de cada paso, en headless** (sin escena): verter con un ángulo dado durante un tiempo da el volumen
  esperado; una mezcla fuera de tolerancia cambia el umbral de descuelgue; agua sin drenar → N cráteres en el
  mapa; zona sin desengrasar → cráteres solo en esa zona; pistola sin purgar → motas solo en las primeras
  pasadas; limpiar al terminar no cambia la pistola del alumno siguiente.
- **Defectos con su causa:** cada fallo de la tabla 11.2 sale en el informe (JSON, CSV) con el texto de su causa.
- **Niveles:** el mismo fallo da defecto leve sin descuento en Fácil y completo con descuento en Difícil y en
  examen. En Medio no hay ayuda en mezcla, viscosidad y probeta, y sale el aviso al purgar. En práctica rápida y
  en feria no se pide la rutina y no salen defectos de rutina.
- **Proporcionalidad:** el doble de error da más defecto, nunca menos (descuelgue por viscosidad con el modelo de
  `AjustesPintura`, cráteres y motas por número), y error cero no da ningún defecto.
- **Escritorio:** un recorrido automático con el ratón simulado hace la rutina entera (como
  `tests/test_flujo_menus.gd`).
- **Render:** el test de presupuesto (≤ 8 mallas y ≤ 3.000 triángulos más con la mesa; 0 más pintando; 1 textura
  nueva de 16 KB como máximo).
- **Con gafas** (a `docs/pruebas-pendientes-gafas.md`): 72 FPS con la mesa a la vista; verter, girar la llave y
  la copa se hacen sin frustrarse; se leen las marcas del vaso graduado y la copa a la distancia de la mesa.

### 11.5 Decisiones de la fase 3d

Decidido el 16 nov 2026:

- **Práctica rápida y feria sin rutina** (regla 5).
- **Niveles** (regla 7): en **Medio, consecuencia completa en la pintura**, igual que en Difícil; la nota la
  suaviza el nivel con sus parámetros de `data/dificultad/`, sin valores nuevos para la rutina.
- **Defectos proporcionales**, con valores iniciales pequeños marcados `PENDIENTE VALIDAR (Fede)` (regla 8).
- **Sistema aeronáutico completo** = las 4 capas. El sistema de 2 capas (imprimación + esmalte) no se ofrece
  como trabajo por ahora; se decide en la fase 3a.

No queda nada por decidir para empezar la fase 3d.
