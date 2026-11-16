# Propuesta: cómo organizar los menús de selección

**Estado:** propuesta para que Fede decida. **No cambia código ni `data/`.** Fecha: 16 nov 2026.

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

## 10. Decisiones que necesito de Fede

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
