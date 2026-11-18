# Propuesta: fase 3d, rutina física de preparación

**Estado:** propuesta revisada por Fede el 16 nov 2026: **todas las decisiones tomadas** (apartado 10). **PR 3d-1 hecho (16 nov 2026):**
mesa, «Mezclar» y «Medir la viscosidad con la copa» (ver «PR 3d-1: lo que se hizo y en qué se aparta de la propuesta», al final). Los
PR 3d-2 y 3d-3 siguen sin empezar.
Desarrolla el apartado 11 de [`propuesta-menus.md`](propuesta-menus.md) (fase 3d) y **lo sustituye en el detalle de
cada paso** (tablas 11.2 a 11.4). Las reglas de 11.1 siguen valiendo, con un cambio que ya decidió Fede: en **Fácil**
el defecto sale **a tamaño real** (no en versión «leve») y no resta nota.

Leído para escribirla: `CLAUDE.md`, `ui/README.md`, `docs/propuesta-menus.md` («Decisiones aprobadas» y apartado 11),
`docs/docente/base-libro.md` (apartados 3–6), `docs/docente/valores-pendientes-validar.md`, `paint/README.md`,
`paint/ajustes_pintura.gd`, `paint/capas_pintura.gd`, `gun/pistola.gd`, `gun/calculador_velocidad.gd`, `xr/README.md`,
`xr/rig_alumno.gd`, `openxr_action_map.tres`, `data/controles/`, `data/ajustes_pintura/`, `data/dificultad/`,
`data/productos/`, `core/rutina_previa.gd`, `evaluation/detector_defectos.gd` y `tests/rendimiento/`.

**Cómo se marca el origen de cada dato:**

- **[Libro, ud. X, p. Y]** = sale del libro *Tratamiento y recubrimiento de superficies* (resumen en
  `docs/docente/base-libro.md`; página impresa).
- **[Taller]** = criterio de taller o práctica habitual que el libro no da. Lo tiene que confirmar Fede.
- **[Provisional]** = número que pone Claude para que el modelo funcione. Va a `data/` con
  `# PENDIENTE VALIDAR (Fede)` y se ajusta con las gafas.

---

## 1. Resumen en una página (para Fede)

**Qué cambia para el alumno.** En el paso «Antes de pintar», junto al caballete, aparece una **mesa de preparación**
con sus cosas: tres latas (pintura, endurecedor y diluyente), un vaso de mezcla graduado, una copa de viscosidad,
un colador, dos trapos (uno para la antisilicona y otro seco) con la botella de antisilicona, la lata de disolvente y, al lado, el cubo de purga, la probeta
de papel y el filtro de aire de la toma. La pistola está **colgada en su gancho**. El alumno hace la rutina **con las
manos**: coge las latas con el botón de agarre y las **inclina** para verter; mete la copa en el vaso, la **saca** y
para el cronómetro cuando se **corta el chorro**; **gira la muñeca** para abrir la purga del filtro; coge la pistola,
**apunta** al cubo y **dispara** para purgarla; hace una **pasada** sobre la probeta; **vierte** a través del colador;
y **frota** la pieza con un trapo húmedo de antisilicona y después con uno seco. Ningún paso se completa con un botón ni con una casilla: el simulador **mide** cómo
se ha hecho (cuánto se vierte, cuánto tiempo, con qué ángulo, por dónde se frota).

**Qué pasa si se hace mal o no se hace.** Sale en la pintura, en proporción al error, y su causa sale en el informe:

| Paso | Si se hace mal o se salta | Cómo se calcula |
|---|---|---|
| Mezclar con vaso graduado | Mucho diluyente: **descuelga antes**. Poco diluyente: **piel de naranja** | Modelo de viscosidad que ya existe, con la viscosidad de **su** mezcla |
| Medir la viscosidad con la copa | Nada por medir mal; pero quien no mide no se entera de que la lata viene espesa por el frío del taller y pinta con la viscosidad mala | Igual que mezclar |
| Purgar / limpiar la pistola | **Motas** en las primeras pasadas (o del color anterior, entre capas) | Defecto nuevo: motas que salen con el chorro |
| Prueba de abanico en probeta | Si la boquilla está sucia y no se ve en la probeta: **abanico torcido** y carga irregular | Una asimetría en el reparto del abanico que ya existe |
| Drenar el filtro de aire | **Cráteres** por toda la pieza; si se deja la purga abierta, **baja la presión** | Defecto nuevo (cráteres) + modelo de presión que ya existe |
| Colar la pintura | **Motas** por toda la pieza | Defecto nuevo (motas) |
| Desengrasar la pieza (dos trapos) | **Cráteres** donde no se frotó con el húmedo; **menos cráteres** donde no se secó con el seco | Defecto nuevo (cráteres) |

**Con ratón y teclado** se hace todo: clic para coger y soltar, rueda para inclinar o girar, espacio para el
cronómetro y arrastrar para frotar. Es el respaldo para el Mac; lo bueno es con los mandos.

**En las Pico, pintando, no se dibuja nada nuevo:** la mesa y sus objetos se ocultan al empezar la cuenta atrás. Los
cráteres y las motas no son objetos: son micras en el mapa de espesor, como el descuelgue.

**Se hace en 3 PR**, en el orden que pidió Fede: (1) mesa + mezclar + copa; (2) purgar, limpiar y probeta + motas;
(3) filtro de aire, colar y desengrasar + cráteres.

**Pasos descartados:** de los 7, **ninguno entero**. Se descartan tres trozos: la **prueba de goteo** con las orejetas en
vertical (haría falta simular el descuelgue en la probeta), **remover la mezcla** con la varilla (el gesto es fácil,
pero su consecuencia necesita una viscosidad que cambie durante la práctica) y el **reposo / tiempo de inducción**
(es esperar, no un gesto). Siguen en la lista «Hecho», sin consecuencia, la gamuza atrapapolvo, la pieza a tierra y
comprobar las juntas (apartado 6).

**Decisiones de Fede:** todas tomadas (apartado 10): entre otras, desengrasar con **dos trapos** y la copa **Ford 4**.

---

## 2. Lo que ya está decidido (no se reabre)

1. Todos los pasos existen siempre. El nivel cambia la **ayuda** y lo que **resta**:

   | Nivel | Ayuda | Consecuencia en la pintura | ¿Resta nota? |
   |---|---|---|---|
   | **Fácil** | Ayuda visual en todos los pasos | **Completa, a tamaño real** | **No** (el informe dice «sin descuento en Fácil») |
   | **Medio** | **Sin ayuda** en mezclar, viscosidad y probeta. Con la de Fácil en drenar, colar, desengrasar y limpiar. Aviso «¿Has purgado la pistola?» una vez por capa | Completa | Sí, con `factor_penalizacion_defectos` y `area_minima_defecto_cm2` de `data/dificultad/medio.tres` |
   | **Difícil** | Ninguna | Completa | Sí, con los de `dificil.tres` |
   | **Examen** (cualquier nivel) | Ninguna | Completa | Sí, con los del nivel elegido (en examen no se aplica la excepción de Fácil) |

2. **Práctica rápida, modo feria y tutorial** no piden la rutina: el equipo sale bien preparado (mezcla de la ficha a
   20 °C, pistola purgada, filtro drenado, pintura colada, pieza desengrasada) y no hay defectos de rutina. En práctica
   rápida, el botón **«Practicar la rutina»** (junto a «Equipo») la abre; si se hace, cuenta con las reglas del nivel.
3. **Defectos proporcionales al error.** Error cero → ningún defecto. Más error → más defecto, nunca menos. Se reutiliza
   el modelo de viscosidad de `paint/ajustes_pintura.gd`. Los defectos nuevos son **cráteres** y **motas**; empiezan
   pequeños (cráter 2–3 mm, mota ~1 mm) y se miden como **zona afectada** frente a `area_minima_defecto_cm2`.
4. **La rutina no tiene nota propia** (decisión 5 de `propuesta-menus.md`): lo que resta es el defecto.
5. **Nada técnico en el código:** todo en `data/` con `# PENDIENTE VALIDAR (Fede)`.
6. **Escritorio obligatorio y sin coste de render nuevo en las Pico pintando.**

---

## 3. Base común a todos los pasos

### 3.1 El puesto de preparación

- **Mesa** a la altura de la cadera (≈ 0,9 m), en el lado de la **mano libre**, a un paso del caballete, para que
  todo quede al alcance **sin andar** (las Pico tienen un área de juego limitada y hay un alumno a la vez).
  Su sitio respecto al caballete va en `data/rutina/` (no es un valor de pintura). **[Provisional]**
- **Sobre la mesa:** vaso de mezcla graduado, lata de pintura (base), lata de endurecedor, lata de diluyente, lata de
  disolvente de limpieza, copa de viscosidad Ford 4 con asa, colador cónico de papel, trapo húmedo (azul), trapo seco (blanco) y botella de
  antisilicona.
- **Junto a la mesa:** gancho de la pistola, **cubo de purga** (abierto), **probeta** de papel de enmascarar en un
  soporte vertical (30 × 20 cm) y el **grupo de tratamiento del aire** (manómetro + filtro con vaso transparente y llave
  de purga abajo) en un poste, como en un puesto de taller **[Libro, ud. 2, pp. 52–54]**. Un termómetro de pared dice la
  temperatura del taller.
- La mesa, el poste, el cubo y el soporte de la probeta **no se mueven**: van horneados dentro de la malla de la cabina
  (Blender), sin llamadas de dibujo nuevas.

### 3.2 Coger y soltar sin física

No se usa el motor de física (ni gravedad, ni choques). Cada objeto que se coge tiene **un punto de agarre** y **un
sitio** en la mesa:

- **Coger:** con el **botón de agarre** (*squeeze*, analógico 0–1 en la Pico 4) por encima de un umbral, si la mano está
  a menos de un radio del punto de agarre (el más cercano, si hay varios). Se suelta por debajo de otro umbral más
  bajo (histéresis: no se cae por apretar un poco menos). Valores en `data/rutina/` **[Provisional]**: coger ≥ 0,7,
  soltar ≤ 0,3, radio 8 cm.
- **Mientras se lleva:** el objeto sigue la pose de agarre (`grip`) del mando con el desfase que tenía al cogerlo.
- **Soltar:** si está cerca de un sitio (su sitio de la mesa, o un sitio que lo admite: el colador sobre el depósito
  de la pistola), **encaja** ahí; si no, **vuelve solo** a su sitio de la mesa en 0,3 s. Nada se cae al suelo.
- **Cualquiera de las dos manos** coge cualquier objeto, salvo la pistola, que solo la coge la mano de la pistola
  (la que se eligió para zurdos o diestros: los controles no cambian de mano).
- **Prioridad del agarre de la mano libre:** hoy el agarre de la mano libre coge los paneles. En la rutina, si hay un
  objeto al alcance de la mano, se coge el objeto; si no, y el rayo apunta a un panel, se coge el panel.
- **La pistola** empieza la rutina **en su gancho** (hoy va siempre en la mano: `RigAlumno.sujetar_herramienta`).
  Se coge acercando la mano de la pistola y apretando el agarre; se deja acercándola al gancho y apretando el agarre.
  Al empezar la cuenta atrás vuelve sola a la mano, como hoy.
- **Vibración:** al verter, al girar la llave y al frotar, el mando vibra en proporción (la vibración ya existe:
  `RigAlumno.vibrar`). No cuesta nada de render y ayuda a «sentir» el chorro.

### 3.3 Qué se lee de los mandos

Todo existe ya en `openxr_action_map.tres` (perfil de la Pico 4) y no hay que tocarlo:

| Dato | De dónde sale | Para qué |
|---|---|---|
| Agarre (0–1) | `grip` (`squeeze/value`) | Coger y soltar |
| Gatillo (0–1) | `trigger` (`trigger/value`) | Pistola (purgar, probeta, limpiar), cronómetro, pulverizar antisilicona |
| Posición | pose `grip` de cada mando | Dónde está el objeto: encima del vaso, dentro del líquido, contra la pieza |
| Orientación | pose `grip` | Inclinación al verter, verticalidad de la copa, giro de muñeca |
| Velocidad | diferencias de posición filtradas (`gun/calculador_velocidad.gd`, el de la pistola) | Velocidad al frotar y en la pasada de probeta |
| Giro de muñeca | giro de la orientación alrededor de un eje (separación giro-oscilación del cuaternio), **acumulado** entre fotogramas | Llave del filtro, limpiar la boquilla. Se puede soltar y volver a coger para seguir girando (como una llave de verdad: la muñeca solo gira ±90°) |

### 3.4 Un solo código para mandos y ratón

Cada paso es **lógica pura** (clases sin nodos, como `RutinaPrevia`), que recibe en cada fotograma una
**«entrada de mano»**: pose, velocidad, agarre y gatillo. Con gafas la rellena el mando; en escritorio, un
**adaptador** que la fabrica con el ratón (como `PunteroMenu` sirve al ratón y al mando). Así **el mismo código decide
el resultado** con los dos manejos, y los tests pueden alimentar gestos sintéticos (una lista de poses y valores) sin
gafas ni escena.

**Escritorio (respaldo).** Contexto nuevo `"rutina"` en `data/controles/por_defecto.tres`:

| Ratón / tecla | Qué hace |
|---|---|
| Clic izquierdo sobre un objeto | Cogerlo (se mueve con el ratón a la altura de la mesa); otro clic lo suelta |
| Rueda | Inclinar lo que se lleva (verter), girar la llave del filtro o la boquilla (5° por muesca) |
| Mayús + rueda | Subir o bajar lo que se lleva (meter y sacar la copa del vaso) |
| Espacio | Cronómetro: arrancar y parar |
| Clic izquierdo mantenido con un trapo | Frotar: el trapo sigue al rayo del ratón sobre la pieza |
| E con el trapo húmedo | Humedecerlo con antisilicona |
| Sin nada en la mano | La pistola, como al pintar: apuntar con el ratón, clic para disparar (purgar, probeta) |
| Clic derecho + ratón, WASD | Mirar y moverse, como hoy |

### 3.5 Dónde están los datos

- **`data/rutina/por_defecto.tres` (nuevo, `ConfiguracionRutina`):** agarre, vertido, mezcla (temperatura del taller,
  ley de dilución), copa, purga, probeta, filtro de aire, colado, desengrase, tamaño y número de cráteres y motas,
  ayudas de cada nivel, niveles sin descuento (`["facil"]`) y sitio de la mesa. Todo `PENDIENTE VALIDAR (Fede)`.
- **`data/productos/` (campos nuevos):** relación de mezcla en números (`mezcla_base`, `mezcla_endurecedor`,
  `diluyente_min_pct`, `diluyente_max_pct`, `diluyente_recomendado_pct`), tolerancia del endurecedor y el rango de
  viscosidad (`viscosidad_min_ford4_s`, `viscosidad_max_ford4_s`; hoy solo hay el centro, `viscosidad_ford4_s`, y el
  rango está en un texto `metadata/viscosidad`). Los valores salen de las hojas técnicas que ya están citadas en cada
  ficha (tabla de `valores-pendientes-validar.md`, sección 1).
- **`data/evaluacion/por_defecto.tres` (claves nuevas):** `penalizacion_defectos` de `"crater"` y `"mota"` (cada tipo de
  defecto tiene la suya) y las dos reglas de agrupación por zona afectada (3.6). **No hay valores nuevos por nivel**:
  restan con `factor_penalizacion_defectos` y `area_minima_defecto_cm2` de `data/dificultad/`.
- **`data/ajustes_pintura/por_defecto.tres` (claves nuevas):** el exponente de la piel de naranja por viscosidad (igual que
  el que ya hay por presión) y el tamaño y relieve de cráteres y motas.

### 3.6 Cómo llega un fallo de la rutina a la pintura

Los fallos se guardan en un **estado de la rutina** (`EstadoRutina`, en `core/tipos/`), que `GestorSesion` pasa a gun/,
paint/ y evaluation/ al empezar, como hoy pasa la pistola y el producto. Ningún módulo toca los nodos de otro. Hay
**tres caminos**:

**A. Viscosidad de la mezcla (reutiliza el modelo).** Hoy el umbral de descuelgue se multiplica por
`(viscosidad ÷ 18 s) ^ 0,5` con la viscosidad **de la ficha** (`AjustesPintura.factor_viscosidad_descuelgue`). En la fase
3d se usa la viscosidad **de la mezcla del alumno**. Para la viscosidad alta se añade un término de la misma forma en
la piel de naranja: en el dibujo, `(viscosidad ÷ máximo de la ficha) ^ exponente` (como el que ya hay por presión,
`exponente_presion_piel_naranja`); en el detector, la pintura cuenta como «salida en malas condiciones» en proporción a
lo que la viscosidad pasa del máximo (igual que hoy cuenta la presión baja). **[Libro, ud. 2, p. 47; ud. 14, p. 409]**

**B. Defectos que salen con el chorro** (motas por pistola sin purgar, sin limpiar o pintura sin colar; cráteres por
agua en el aire). Al montar la pieza se reparten al azar (con una semilla por intento: repetible) **sitios posibles**
sobre su mapa UV, con una densidad máxima por dm², cada uno con un número al azar *u* entre 0 y 1. Mientras se pinta,
la pistola lleva una **«carga de suciedad»** *s* entre 0 y 1 (residuo sin purgar, fracción sin colar, agua en la línea).
Un sitio se convierte en mota o cráter **si le llega pintura mientras *s* > *u***. Así, el número de defectos es
proporcional a *s*, solo hay defectos **donde se ha pintado**, y si *s* baja con la pintura gastada (la purga), salen
**solo en las primeras pasadas**.

**C. Defectos pegados a la superficie** (cráteres por grasa o silicona). La contaminación es un mapa pequeño de la
pieza (64 × 64 celdas) con unas manchas al azar (huellas). El trapo húmedo la disuelve y el seco retira lo disuelto;
lo que no se retira queda como residuo y cuenta menos (paso 7). Un sitio de cráter se activa
**si le llega pintura donde queda contaminación > *u***. Proporcional al % sin desengrasar y solo en esas zonas.

**Cómo se ve.** Una mota es un punto con **más espesor** (un grano); un cráter es un punto donde la pintura **se
retira**: casi cero en el centro y un **reborde** más grueso alrededor, con la misma pintura (se conserva la masa). Es
espesor de verdad en el mapa (principio 2 de `CLAUDE.md`), y el material de acabado lo dibuja con el relieve que ya
tiene (el mismo que da la piel de naranja). En el PC (mapa de 2048) un cráter de 2–3 mm ocupa varios texels; **en las
Pico (mapa de 512) ocupa uno o dos texels (~2 mm)**: se ven algo más gordos y menos redondos, pero se ven, y **la nota es
la misma** en las dos (ver abajo).

**Cómo se evalúa (zona afectada).** El motor anota en dos **capas nuevas** de las que ya viajan con el mapa
(`CapasPintura`: `"motas"` y `"crateres"`, número por texel) qué sitios se han activado. Los sitios no dependen de la
resolución del mapa, así que la cuenta **es la misma en el PC y en las Pico**. El detector:

1. reparte los defectos en un mapa de **densidad** (defectos por dm²) suavizado con un radio de agrupación;
2. marca como **zona afectada** donde la densidad pasa de un mínimo;
3. cada zona conectada es **un** defecto, con su área (cm²), su número de cráteres o motas y su causa;
4. solo cuenta si el área llega a `area_minima_defecto_cm2` del nivel (1–4 cm²), y resta con
   `factor_penalizacion_defectos` del nivel × `penalizacion_defectos` del tipo × gravedad (área y densidad) × peso de la zona.

Sin esta agrupación, un cráter suelto (~0,05 cm²) no llegaría nunca a la mancha mínima. **[Provisional]**: radio de
agrupación 3 cm, densidad mínima 1 por dm².

**Defectos de la rutina en Fácil.** Cada defecto lleva `origen = "rutina"` y el paso que lo causó. En los niveles de
`niveles_sin_descuento` (`data/rutina/`, `["facil"]`) se enseñan igual pero restan 0. En examen restan siempre.

**Coste en la GPU pintando.** El depósito (`paint/shaders/deposito.glsl`) lee **una textura pequeña de sitios** por texel
y fotograma, **solo si hay algún fallo activo** (si no, el shader se la salta con una condición uniforme: coste 0, que es
lo que pasa en feria, práctica rápida y en una rutina bien hecha). Escribe en la capa de defectos solo en los pocos
texels que se activan. Frente a lo que ya hace el depósito por texel (leer punto, normal y área horneados), es
despreciable, pero se mide con gafas (GPU pintando hoy: 8–12 ms de 13,9 en las Pico).

### 3.7 Presupuesto de render durante la rutina (Pico)

- **Pintando: 0.** La mesa y sus objetos se ocultan al empezar la cuenta atrás (un nodo oculto no se dibuja). La única
  excepción es **«Rellenar»** (decisión 4): la mesa vuelve a verse con la pistola parada y la pieza oreando. Lo vigila
  el test de presupuesto (`tests/rendimiento/test_coste_escena_pico.gd`, ampliado).
- **Durante la rutina** (fase más holgada; en el menú se midieron 72 FPS y GPU 4,5 ms): **≤ 18 mallas y ≤ 3.000
  triángulos más** que el menú de hoy (19 mallas, ~10.100 triángulos), **material sin sombreado** y el **atlas
  horneado de la cabina** (cero luces, cero sombras), **como mucho 2 objetos con transparencia** (el vaso de mezcla y el
  vaso del filtro, pequeños: casi no tapan píxeles) y **1 textura nueva de 8 KB** (la probeta, 64 × 32). El esbozo
  anterior decía ≤ 8 mallas; contando objeto a objeto salen 16–18 (tabla de cada paso), que siguen muy por debajo del
  máximo del test (110) y son dibujos diminutos.
- **Líquidos, chorros y agua:** sin partículas ni simulación de fluidos. Un nivel es un cilindro que se escala; un chorro
  es **un solo cilindro compartido** (solo se vierte una cosa a la vez) cuyo grosor sale del caudal; las gotas, unas
  pocas esferas en un `MultiMesh`.
- **Rayos:** ninguno por partícula. Como mucho, unas comprobaciones de distancia por fotograma del objeto que se lleva.

---

## 4. Los pasos, uno a uno

Orden en que los propone la guía del panel «Antes de pintar» (el alumno puede cambiarlo; hacer un paso tarde también
tiene consecuencia: desengrasar después de pintar ya no sirve).

### Paso 1. Mezclar con vaso graduado

**Qué hace el alumno (mandos).**

1. Coge una lata con el **agarre** (cualquier mano) y la lleva encima del vaso de mezcla, que está en la mesa.
2. **Inclina la muñeca** para verter. Empieza a caer cuando la lata pasa de un ángulo, que es mayor cuanto más vacía está
   (como una lata de verdad); cuanto más inclina, más cae. Para dosificar bien hay que **frenar al acercarse a la marca**.
3. Repite con el endurecedor y, si la ficha lo pide, con el diluyente. Deja cada lata soltando el agarre (vuelve a su
   sitio).

**Escritorio.** Clic en la lata, mover el ratón hasta el vaso, **rueda** para inclinar (5° por muesca) y otra vez para
enderezar; clic para soltar.

**Cómo se detecta con los mandos.**

- *Inclinación* θ: ángulo entre el eje de la lata y la vertical, con la orientación de la pose `grip`.
- *Punto de vertido*: el pico de la lata (o, en el vaso, el punto del borde que queda más bajo). Cae **dentro** si ese
  punto está sobre la boca del vaso (en horizontal, a menos de su radio) y por encima del líquido; si no, se
  **derrama** (se cuenta y sale en el resumen de ahorro).
- *Caudal*: `q = q_max · clamp((θ − θ₀(llenado)) / Δθ, 0, 1)`, con θ₀ que va de θ_lleno a θ_vacío según lo que queda en
  la lata. El volumen es la suma de `q · dt` en cada fotograma (72 por segundo con gafas).
- *Vibración* del mando proporcional al caudal.

**Cómo se mide si está bien hecho.** Volumen de cada componente en el vaso (ml) y, con ellos:

- error del endurecedor = `(endurecedor ÷ base) ÷ (relación de la ficha) − 1` (en %);
- diluyente = `diluyente ÷ (base + endurecedor)` frente a su rango de la ficha (en puntos de %);
- volumen total frente al que hace falta para la pieza (`volumen_minimo_mezcla_ml` de `data/ahorro/`) y ml derramados.

**Datos que lee.** De la ficha del producto: `mezcla_base`, `mezcla_endurecedor`, `diluyente_min/max/recomendado_pct`,
tolerancia del endurecedor (campos nuevos, 3.5). De `data/rutina/`: θ_lleno, θ_vacío, Δθ, q_max, volumen de cada lata,
radio de la boca del vaso, ley de dilución. **[Provisional]** θ_lleno 50°, θ_vacío 110°, Δθ 40°, q_max 30 ml/s,
latas de 1 l.

**Consecuencia y cálculo.** La mezcla da una **viscosidad** (segundos de copa):

```
viscosidad = viscosidad_ficha · exp(−k_dil · (diluyente − diluyente_recomendado))
                              · exp(−k_end · (endurecedor − endurecedor_ficha))
                              · factor_temperatura
```

con las fracciones en volumen y `factor_temperatura` del paso 2. Con esa viscosidad, el **camino A** (3.6):

- **mucho diluyente** → menos segundos → el umbral de descuelgue baja con `(viscosidad ÷ 18) ^ 0,5` → descuelga antes, en
  la medida exacta del error **[Libro, ud. 14, p. 409: exceso de dilución → descuelgue]**;
- **poco diluyente** → más segundos → más piel de naranja (término nuevo de la misma forma) **[Libro, ud. 2, p. 47;
  ud. 14, p. 409]**;
- **endurecedor fuera de la relación** → cambia un poco la viscosidad (`k_end`). Su efecto de verdad (curado, brillo,
  cuarteado **[Libro, ud. 14, p. 412: exceso de activador → cuarteado]**) **no se dibuja**: sale como aviso en el
  informe (decisión 1, aprobada).
- **Mezcla de menos para la pieza** (decisión 4, aprobada): la pistola se queda sin pintura a mitad de la práctica y
  solo echa aire → **zonas sin cubrir** (detector de hoy) con la causa «te quedaste sin pintura: mezclaste X ml y la pieza
  pedía unos Y». Se puede **rellenar con el reloj en marcha**: la mano sigue oreando mientras se mezcla más.

La ley exponencial es **[Taller]**: la viscosidad de una pintura de disolvente baja de forma aproximadamente
exponencial con el diluyente. `k_dil` y `k_end` van en `data/rutina/` **[Provisional]**: `k_dil = 2` (un 10 % más de
diluyente baja la viscosidad un 18 %: una epoxi de 14 s pasa a 11,5 s), `k_end = 0,5`.

**Mensaje en el informe.**

- Paso: «Mezcla: 3,4 : 1 con 12 % de diluyente (la ficha pide 3 : 1 con 0–5 %). Viscosidad de tu mezcla: 11,2 s
  (la ficha pide 12–16 s). Derramaste 6 ml.»
- Defecto: «Descuelgue en toda la chapa (3,1 cm): te paraste 0,8 s a 9 cm; **además, la mezcla estaba muy diluida
  (11,2 s de copa; la ficha pide 12–16 s): descuelga antes**.»
- Defecto: «Piel de naranja en el borde superior: **viscosidad alta (19,4 s; la ficha pide 12–16 s): mala atomización**.»
- Aviso: «Endurecedor de menos (−18 %): en el taller la pintura quedaría blanda y sin brillo.»

**Ayuda por nivel.** Fácil: la marca de la relación de la ficha se ilumina en el vaso y una cifra flotante dice los ml
de cada componente; la marca se pone verde al acertar. Medio, Difícil y examen: solo las escalas impresas del vaso (como
los vasos de mezcla de verdad, que traen las escalas 2:1, 3:1, 4:1).

**Tests headless.**

- `tests/rutina/test_vertido.gd`: inclinación constante durante un tiempo → volumen esperado; por debajo de θ₀ no cae;
  lata más vacía → hace falta más inclinación; pico fuera de la boca → derrame, no entra; la misma secuencia con la
  entrada del mando y con la del ratón da el mismo volumen.
- `tests/rutina/test_mezcla.gd`: la relación de la ficha a 20 °C da la viscosidad de la ficha (error 0 → factor 1 → sin
  defecto); más diluyente → menos segundos, siempre (monótono); relaciones de todas las fichas de `data/productos/`
  (base bicapa sin endurecedor, esmalte 2 : 1 : 1…) se leen bien.
- `tests/rutina/test_consecuencia_viscosidad.gd`: con la viscosidad de la mezcla, el umbral de descuelgue es el de
  `AjustesPintura` con esa viscosidad; el doble de error da más descuelgue y más piel de naranja, nunca menos; la causa
  del informe nombra la mezcla.

**Solo con gafas.** Que verter sea controlable sin frustrar (θ₀, Δθ, q_max); que las escalas del vaso se lean a la
distancia de la mesa (en la Pico, una marca de 1 cm a 50 cm son ~22 píxeles); que el chorro se vea; la vibración.

**Coste.** Render: vaso (con alfa), líquido del vaso, 3 latas, chorro compartido = **6 mallas, ~900 triángulos**, solo
en la rutina. Código: **grande** (lleva la base de toda la fase: agarre, entrada de mano, adaptador de escritorio, mesa,
gancho, estado de la rutina). Riesgo: **medio**: verter con el ratón es el gesto más torpe del respaldo de escritorio, y
con mandos hay que afinar los ángulos con las gafas.

---

### Paso 2. Medir la viscosidad con la copa

> **Cambiado el 18 nov 2026 tras la prueba de Fede con las Pico:** la copa ya no se coge ni se sumerge. Está **de pie en su trípode** sobre la mesa, con un
> **vaso de recogida** debajo, como en el taller (copa Ford 4 de 100 ml, ASTM D1200). El cálculo de la viscosidad y de la temperatura **no cambia**.

**Qué hace el alumno (mandos).**

1. Acerca la **mano libre por debajo del orificio** y lo **tapa** (la mano a menos de `distancia_tapar_orificio_m`, 4 cm, del orificio). Si el orificio está
   destapado mientras se vierte, lo que entra sale por él: la copa se vacía y no se llena.
2. Coge el **vaso de mezcla** con la otra mano y **vierte en la copa** con el mismo gesto que las latas en el vaso (paso 1). La copa está **llena cuando rebosa
   por el canal** del borde; lo que sobra cae a la **bandeja** (se tira y sale en el informe).
3. **Retira la mano**: empieza el hilo. Arranca el **cronómetro con el gatillo de la otra mano** y lo **para cuando se corta el hilo** (pasa a gotas).
4. Los 100 ml caen al **vaso de recogida**. Por defecto hay que **volcarlo en el vaso de mezcla** (gesto de verter); si no se hace, esos ml **se descuentan de
   la mezcla** (la pistola lleva menos) y lo dice el informe. Con `devolver_copa_sola = true` (`data/rutina/`) vuelven solos al cortarse el hilo.
5. Lee los segundos y, si no son los de la ficha, corrige la mezcla (paso 1) y vuelve a medir.

**Escritorio.** Clic en el vaso de mezcla y **rueda** para verterlo sobre la copa; **T** tapa o destapa el orificio (la otra mano se pone debajo);
**Espacio**, el cronómetro. Clic en el vaso de recogida y rueda para devolverlo a la mezcla.

**Cómo se detecta** (`rutina/copa_viscosidad.gd`, lógica pura). *Tapado*: alguna mano libre a menos de `distancia_tapar_orificio_m` del orificio. *Llena*:
la copa ha rebosado (lo que entra pasa de su capacidad, 100 ml, calculada con su forma: cono de 1,4 cm hasta el orificio de 4 mm y cilindro de 5 cm de diámetro).
*Hilo*: destapada, la copa se vacía a `capacidad ÷ viscosidad` ml/s, así que **llena dura exactamente la viscosidad** de la mezcla que tiene (en segundos);
al vaciarse el hilo se corta (con el instante exacto) y caen gotas.

**Cómo se mide si está bien hecho.**

- Tiempo medido = parada − arranque del cronómetro, frente a lo que dura el hilo de verdad; error en s. Buena con un error ≤ 0,5 s (`error_maximo_medida_s`).
- La medida **no vale** si la copa no rebosó antes de soltar, si el orificio estuvo tapado **menos de 1 s** antes de soltar (`segundos_tapado_minimo`), si se
  **siguió vertiendo** durante la medida o si el cronómetro se paró **antes del corte**.

**Datos que lee.** Ficha: `viscosidad_ford4_s` y el rango (`viscosidad_min/max_ford4_s`, nuevos). La copa es la **Ford 4**
(decisión 9, `PENDIENTE VALIDAR (Fede)` por si en clase se usa otra). `data/rutina/`:
temperatura del taller (rango por sesión), `k_temp`, tiempo de llenado, inclinación máxima, error máximo de una medida
buena.

**Consecuencia y cálculo.** **Medir no cambia la pintura.** Lo que la cambia es la viscosidad de la mezcla (paso 1). Para
que medir **sirva para algo**, la lata no siempre sale como dice la ficha: la ficha es a 20 °C y el taller no siempre
está a 20 °C. Cada intento tiene una temperatura del taller (se ve en el termómetro de la pared), y

```
factor_temperatura = exp(−k_temp · (temperatura − 20 °C))
```

**[Libro, ud. 2, p. 47: viscosidad a 20 °C; la lata viene más espesa de lo que pide la pistola, hay que diluir.
Ud. 11, pp. 328 y 337: diluyente según la temperatura]**. El coeficiente es **[Taller / Provisional]**:
`k_temp = 0,025` (un 2,5 % por grado: a 14 °C la epoxi de 14 s sale a 16,3 s, justo por encima del máximo). Quien mezcla
justo la relación de la ficha y **no mide**, en un día frío pinta con la viscosidad alta y sale piel de naranja; quien
mide, lo ve y diluye un poco. **Aprobado (decisión 2):** la temperatura sale al azar entre 15 y 25 °C en cada intento y
se ve en el termómetro de la pared.

**Mensaje en el informe.**

- «Viscosidad: mediste 16,8 s; la mezcla tenía 16,3 s (error 0,5 s). La ficha pide 12–16 s. Taller a 14 °C.»
- «Viscosidad: no la mediste. La mezcla tenía 16,3 s (la ficha pide 12–16 s) por el frío del taller (14 °C).»
- «Viscosidad: medida no válida: copa inclinada 18°.»
- La consecuencia en la pintura sale en el defecto (ejemplos del paso 1).

**Ayuda por nivel.** Fácil: el cronómetro tiene una **zona verde** con el rango de la ficha y, tras medir, enseña el tiempo
real y «añade unos 15 ml de diluyente». Medio, Difícil y examen: solo el cronómetro.

**Tests headless.** `tests/rutina/test_copa_viscosidad.gd`: tapada se llena hasta rebosar (y lo que sobra va a la bandeja); destapada se vacía y no
llena; el hilo dura la viscosidad de la mezcla; arrancar y parar en el momento justo → error casi 0; con retraso → error del retraso; sin rebosar, tapada
menos de 1 s, vertiendo durante la medida o parando antes del corte → no vale; la forma de la copa da sus 100 ml; más frío → más segundos.
`tests/rutina/test_controlador_rutina.gd`: el mismo flujo con gestos sintéticos en la mesa (tapar con la izquierda, verter el vaso con la derecha), devolver el
vaso de recogida, `devolver_copa_sola`, y la tecla T del ratón.

**Solo con gafas.** Que el corte del chorro se vea a la distancia de la mano (hilo de 3–4 mm a 40 cm: ~10 píxeles en la
Pico); que tapar el orificio con la mano y verter con la otra sea cómodo; que el cronómetro de la muñeca se lea.

**Coste.** Render: copa, cronómetro (texto 3D), gotas (`MultiMesh`), termómetro (texto 3D); el chorro es el compartido =
**4 mallas, ~400 triángulos**. Código: **medio**. Riesgo: **bajo** (el gesto es natural; lo delicado es que el corte se
vea).

---

### Paso 3. Purgar y limpiar la pistola

**Qué hace el alumno (mandos).**

- **Purgar (antes de pintar cada capa):** coge la pistola del gancho con la mano de la pistola (agarre), **apunta** la
  boquilla al **cubo de purga** y **aprieta el gatillo a fondo** unos segundos, hasta que sale la pintura limpia (el chorro
  cambia de color: del gris del disolvente al color del producto).
- **Limpiar (al terminar y entre capas, al cambiar de producto):** vierte disolvente en el depósito (gesto de verter del
  paso 1, con la lata de disolvente) y dispara en el cubo hasta que sale transparente.

**Escritorio.** Igual que pintar: apuntar al cubo con el ratón y clic; verter como en el paso 1.

**Cómo se detecta.** Pistola en la mano; el eje de la boquilla corta la boca del cubo (círculo) a menos de 25 cm;
gatillo por encima del umbral de pintura (`umbral_apertura_pintura`, hoy 35 %). Los ml que salen los da la pistola, que ya
los calcula (caudal × apertura × tiempo). Durante la rutina, la pintura que sale **no se deposita** en la pieza (no ha
empezado la práctica): si se dispara a la pieza, aviso «aún no estás pintando».

**Cómo se mide si está bien hecho.** La pistola lleva un **residuo** *r* (0 = limpia y purgada, 1 = sucia) que baja con
la pintura que sale: `r = r₀ · exp(−ml ÷ ml_purga)`. Purga buena si *r* ≤ r_bueno. **[Provisional]**: ml_purga = 3 ml
(≈ 1,3 s a caudal máximo con la pistola de serie), r_bueno = 0,05 (≈ 4 s de purga). Para limpiar, lo mismo con el
disolvente.

- *r₀* al empezar una capa: 1 si la pistola viene de limpiarse con disolvente (hay que purgar); si no se limpió tras el
  producto anterior, *r₀* = 1 **y el residuo es del color del producto anterior**.

**Datos que lee.** `data/rutina/`: ml_purga, r_bueno, distancia máxima al cubo, densidad máxima de motas; ficha de la
pistola (caudal, ya existe).

**Consecuencia y cálculo.** **Camino B** (3.6) con *s* = *r*: al empezar a pintar con la pistola sin purgar salen **motas**
donde cae la pintura mientras *r* > *u*. Como *r* sigue bajando con la pintura que se gasta en la pieza, **las motas se
concentran en las primeras pasadas**. Sin limpiar entre capas, las motas tienen el **color del producto anterior**.
Al terminar la práctica sin limpiar: **aviso en el informe**, sin nota; con «Repetir», el intento siguiente **del mismo
alumno** empieza con la pistola sucia (*r₀* = 1 y la boquilla con asimetría: ver paso 4). **Nunca pasa al alumno
siguiente.**

**Origen.** Purgar la pistola con disolvente y limpiarla nada más acabar **[Libro, ud. 3, p. 77; apartado 6.2 de
`base-libro.md`]**. Que una pistola sin purgar o sin limpiar «escupa» motas y restos del color anterior **[Taller]** (el
libro no tiene un apartado de motas en el resumen de defectos; causas confirmadas por Fede, decisión 6).

**Mensaje en el informe.**

- Paso: «Purga: 0,9 s en el cubo (2 ml); hacen falta unos 4 s.»
- Defecto: «Motas en la esquina superior izquierda (zona afectada 14 cm², 9 motas): **pistola sin purgar (purgaste 0,9 s;
  hacen falta unos 4 s)**. Salen en las primeras pasadas.»
- Defecto (sistema): «Motas en la capa de barniz (zona afectada 30 cm²): **pistola sin limpiar entre capas (restos de la
  base)**.»
- Aviso: «Pistola sin limpiar al terminar: en el taller, la siguiente pintura saldría con motas.»

**Ayuda por nivel.** Fácil: el chorro del cubo tiene una barra de «limpio» que se llena. Medio: sin barra; aviso
«¿Has purgado la pistola?» la primera vez que se aprieta el gatillo sobre la pieza con *r* > r_bueno (una vez por capa).
Difícil y examen: nada.

**Tests headless.** `tests/rutina/test_purga.gd`: *r* baja con los ml (exponencial) y no baja si el gatillo no pasa del
umbral; disparar fuera del cubo no cuenta como purga en el cubo (pero sí gasta pintura); sin purgar → motas solo en las
primeras pasadas (con el motor de CPU); purga buena → 0 motas; más purga → menos motas (monótono); limpiar al terminar no
cambia la pistola del alumno siguiente; «Repetir» del mismo alumno empieza sucia. `tests/paint/test_defectos_rutina.gd`:
motas en el motor de CPU = en el de GPU (como los tests de GPU de hoy); sitios repetibles con la misma semilla.

**Solo con gafas.** Que coger y dejar la pistola en el gancho sea cómodo; que el cambio de color del chorro se vea; que
las motas de 1 mm se vean en la pieza (PC) y no parezcan suciedad del texel en la Pico.

**Coste.** Render en la rutina: el cubo va horneado en la cabina; el chorro es el **cono de pulverización que ya existe**
(se tiñe) = **0 mallas nuevas**. Pintando: la lectura de sitios del 3.6 solo si hay residuo. Código: **medio** (las motas
son nuevas: sitios, capa, detector por zona afectada). Riesgo: **medio** (lo nuevo es el defecto, no el gesto).

---

### Paso 4. Prueba de abanico en la probeta

**Qué hace el alumno (mandos).** Con la pistola purgada, se pone delante de la probeta (papel en un soporte vertical) a la
distancia de pintar (10–15 cm) y hace **una pasada horizontal** con el gatillo a fondo, o **un disparo corto** sin mover
(≤ 0,5 s) para ver la forma de la elipse. Mira la mancha: simétrica, sin el centro estrecho, sin un lado cargado. Si la
ve torcida, **limpia la boquilla**: la mete en el cubo y **gira la muñeca** dos vueltas (soltando y volviendo a coger si
hace falta). Repite la prueba. También ve si el abanico (regulador) y la presión le dan la anchura que quiere.

**Escritorio.** Apuntar a la probeta y clic (como pintar); limpiar la boquilla: apuntar al cubo y **rueda** para girar.

**Cómo se detecta.** El eje de la boquilla corta el plano de la probeta (una intersección rayo-plano por fotograma);
distancia, ángulo y velocidad como en la telemetría de hoy. *Limpiar la boquilla*: punta de la boquilla dentro del cubo +
giro de muñeca acumulado alrededor del eje de la pistola ≥ 720°.

**Cómo se calcula la mancha.** **No usa el pintor de GPU.** Se calcula **en la CPU, en otro hilo**, con el mismo modelo de
depósito (`ModeloPulverizacion`, la gaussiana elíptica, que ya es igual en CPU y GPU) sobre una rejilla de **64 × 32**
(la probeta de 30 × 20 cm: ~5 mm por celda; la mancha de 18 × 4,5 cm son ~38 × 10 celdas) y se sube como textura cada
0,2 s, como el panel de cobertura (`CoberturaEnVivo`).

**Cómo se mide si está bien hecho.** Hecha = al menos una pasada o disparo sobre la probeta a distancia aceptable y con
ángulo ≤ 10°, **después** de purgar y **antes** de pintar. Si había boquilla sucia: ¿se limpió después de la prueba?

**Datos que lee.** `data/rutina/`: rejilla de la probeta, probabilidad de boquilla sucia, rango de asimetría, giro para
limpiarla. Pistola y ajustes de pintura (los de hoy).

**Consecuencia y cálculo.** La prueba **no tiene defecto propio**: es la ocasión de ver un fallo del equipo antes de la
pieza. El fallo que enseña es la **boquilla sucia**: el reparto del abanico se **desplaza** hacia un lado y ese lado
carga más (un parámetro de asimetría *a* de 0 a 1 en el modelo de depósito, igual en CPU y GPU: unas pocas operaciones
por texel). La boquilla está sucia si el mismo alumno **no la limpió** en el intento anterior (paso 3) o, al azar, con la
probabilidad de `data/rutina/`: **1 de cada 4 intentos en Medio y Difícil, nunca en Fácil ni en feria** (decisión 3,
aprobada). Si no se hace la prueba, o se hace y no se limpia, la pieza sale con
**carga irregular**: lo recogen las métricas que ya existen (uniformidad, % en tolerancia, rayas, exceso y falta), y a sus
defectos se les **añade la causa**. **No hay tipo de defecto nuevo.** Si la boquilla estaba limpia, saltarse la prueba no
tiene consecuencia (no había nada que ver); el informe lo dice igual.

**Origen.** Probeta en las mismas condiciones que la pieza **[Libro, ud. 13, p. 371]**; regulación: rociar a 10–15 cm y
comprobar una elipse simétrica **[Libro, ud. 13, pp. 379–380]**; abanico simétrico y homogéneo **[Libro, ud. 3,
pp. 67–68]**; abanico defectuoso por boquilla o pico sucios **[Libro, ud. 3, pp. 88–89]**. Limpiar la boquilla girándola
en disolvente **[Taller]**.

**Mensaje en el informe.**

- Paso: «Prueba de abanico: hecha (1 pasada a 13 cm). La boquilla estaba sucia y la limpiaste.»
- Defecto: «Falta de espesor en el lado izquierdo de cada pasada (32 cm²): **abanico torcido (boquilla sucia); no
  hiciste la prueba de abanico**.»
- «Prueba de abanico: no la hiciste (la boquilla estaba limpia: esta vez no ha tenido consecuencia).»

**Ayuda por nivel.** Fácil: la probeta enseña la **elipse ideal** dibujada encima y el mapa de calor de la mancha. Medio,
Difícil y examen: la mancha tal cual (color del producto, más oscura donde hay más espesor).

**Tests headless.** `tests/rutina/test_probeta.gd`: la mancha en la rejilla de la probeta coincide con el modelo de depósito
(misma integral, misma anchura); con asimetría, el centro de masas se desplaza y en la pieza la uniformidad baja
(monótono con *a*); *a* = 0 → mancha simétrica y ningún cambio en la pieza; limpiar la boquilla (giro ≥ 720° dentro del
cubo) pone *a* = 0 y con menos giro no; la causa sale en el informe; el cálculo no bloquea el hilo principal.

**Solo con gafas.** Que la mancha se lea (5 mm por celda a 60 cm); que el giro de muñeca para limpiar la boquilla no
canse; que la asimetría inicial se note en la probeta pero no sea tan exagerada que «salte a la vista» en la pieza.

**Coste.** Render: probeta = **1 plano + 1 textura de 8 KB** (la única textura nueva de la fase); el soporte va horneado.
Código: **grande** (la rejilla en otro hilo y la asimetría en el depósito de CPU y GPU). Riesgo: **medio** (tocar el
shader de depósito obliga a repetir los tests GPU = CPU).

---

### Paso 5. Drenar el filtro de aire

**Qué hace el alumno (mandos).** Va al grupo de tratamiento del aire, en el poste junto a la mesa. El vaso del filtro es
transparente y se ve el **agua** acumulada. Coge la **llave de purga** de abajo con el agarre y **gira la muñeca** (en
sentido antihorario) para abrirla: sale el agua (chorro, sonido y vibración) y el nivel baja. Cuando solo sale aire (el
sonido cambia a un silbido), **gira al revés** para cerrarla.

**Escritorio.** Clic en la llave y **rueda** para girarla (15° por muesca); otro clic para soltar.

**Cómo se detecta.** Agarre a menos de 6 cm de la llave; giro de muñeca acumulado alrededor del eje de la llave desde que
se cogió (se puede soltar y volver a coger: la llave se queda donde está). Apertura = `clamp(giro ÷ giro_total, 0, 1)`;
el agua sale a `caudal_purga × apertura`.

**Cómo se mide si está bien hecho.**

- **Agua que queda** en el vaso al empezar a pintar (fracción del agua del principio).
- **Llave abierta al empezar**: apertura > 10 %.

**Datos que lee.** `data/rutina/`: agua inicial (rango por intento), giro total, caudal de purga, caída de presión con la
llave abierta, densidad máxima de cráteres. Ficha del producto: rango de presión (ya existe).

**Consecuencia y cálculo.**

- **Agua sin drenar → cráteres** por toda la pieza: **camino B** con *s* = agua que queda (las gotas de agua salen con el
  aire y caen en la película húmeda). Proporcional al agua; error 0 (filtro drenado) → 0 cráteres. **[Libro, ud. 14,
  p. 407: cráteres por agua en la red; ud. 2, pp. 38–39 y 52–54: el filtro retiene agua y aceite]**.
- **Llave abierta → fuga de aire**: la presión de entrada baja `caída_máxima × apertura` y **se reutiliza el modelo de
  presión** que ya hay (presión baja → más humedad en la película → piel de naranja y descuelgue, con las causas de hoy).
  **[Taller]**.
- **Siempre hay agua al empezar** (el compresor la acumula): rango **[Taller / Provisional]** 40–80 % del vaso. Por eso
  saltarse el paso siempre tiene consecuencia. Que el agua vuelva a acumularse entre capas tras un «Dejar secar» largo
  queda **para más adelante** (decisión 5): en esta fase el filtro se drena una vez por sesión.

**Ojo con el libro.** La tabla 2.4 (ud. 2, p. 54) asocia los cráteres de la membrana con «partículas secas», al revés que
la ud. 14 (p. 407). Se sigue la ud. 14 (apartado 8 de `base-libro.md`).

**Mensaje en el informe.**

- Paso: «Filtro de aire: drenaste el 85 % del agua; quedaba un 9 % del vaso al empezar. Llave cerrada.»
- Defecto: «Cráteres en toda la chapa (zona afectada 210 cm², 14 cráteres): **agua en la red de aire: no drenaste el filtro
  (quedaba el 62 % del agua)**.»
- Defecto: «Piel de naranja en toda la chapa: presión baja (1,6 bar; el producto pide 2,0–2,5) **porque dejaste abierta la
  purga del filtro**.»

**Ayuda por nivel.** Fácil y Medio (decidido: drenar lleva la ayuda de Fácil en Medio): una flecha señala la llave y el
vaso tiene la marca de «vacío». Difícil y examen: nada.

**Tests headless.** `tests/rutina/test_filtro_aire.gd`: girar la llave con un giro sintético abre en proporción; el agua
baja con la apertura y el tiempo; soltar y volver a coger acumula el giro; más agua → más cráteres (monótono); filtro
vacío → 0; llave abierta → presión menor y la causa de la piel de naranja la nombra; los cráteres se agrupan por zona
afectada y una zona pequeña no cuenta en Difícil por debajo de 1 cm². `tests/paint/test_defectos_rutina.gd`: el perfil del
cráter conserva la masa (lo que falta en el centro está en el reborde).

**Solo con gafas.** Que la llave se encuentre y se gire sin mirar el panel; que se distinga el sonido del agua del silbido
del aire; que se vea el nivel a través del vaso; que los cráteres de 2–3 mm se vean en el PC y se reconozcan en la Pico.

**Coste.** Render: nivel de agua (con alfa en el vaso), llave = **2 mallas, ~150 triángulos**; el filtro y el manómetro van
horneados; el chorro es el compartido. Código: **medio** (los cráteres son nuevos, pero reutilizan los sitios y el
detector de las motas). Riesgo: **bajo** en el gesto, **medio** en que los cráteres se vean bien en la Pico.

---

### Paso 6. Colar la pintura

**Qué hace el alumno (mandos).**

1. Coge el **colador** (agarre) y lo pone sobre la **boca del depósito** de la pistola (que está en su gancho): al acercarlo
   a menos de 4 cm, **encaja**.
2. Coge el **vaso de mezcla** y **vierte** dentro del colador, **despacio**: el colador tiene una capacidad y deja pasar la
   pintura a un caudal; si se vierte más deprisa, se llena y **rebosa** (se pierde).
3. Si se vierte directamente en el depósito sin colador, la pintura entra **sin colar**.

**Escritorio.** Clic en el colador y clic sobre el depósito; clic en el vaso, ratón sobre el colador y rueda para verter.

**Cómo se detecta.** Encaje: distancia del colador a la boca del depósito. Vertido: el mismo modelo del paso 1 (inclinación,
punto de vertido del borde más bajo del vaso). Nivel del colador = entra − pasa; si supera la capacidad, lo que sobra
rebosa.

**Cómo se mide si está bien hecho.** ml colados, ml **sin colar**, ml rebosados y ml en el depósito.

**Datos que lee.** `data/rutina/`: capacidad y caudal del colador, densidad máxima de motas. Volumen del depósito de la
pistola (0,61 l en las de gravedad **[Libro, ud. 3, p. 72]**; campo nuevo de la ficha de la pistola).

**Consecuencia y cálculo.** **Camino B** con *s* = fracción sin colar del depósito: **motas (grumos y partículas)** en
**toda** la práctica (no solo al principio, porque toda esa pintura va sin colar). Proporcional a lo que entró sin colar;
todo colado → 0 motas. Lo rebosado va al resumen de ahorro como pintura perdida.

**Origen.** Filtrar el producto al llenar el depósito, tamices de 90 a 220 µm **[Libro, ud. 2, p. 53; ud. 13, p. 371]**
(el escaneo dice 160–240 en la p. 371 ⚠). Que los grumos sin colar salgan como motas **[Taller]**.

**Mensaje en el informe.**

- Paso: «Colado: 260 ml por el colador; rebosaron 15 ml (vertiste demasiado deprisa).»
- Defecto: «Motas en toda la chapa (zona afectada 180 cm², 11 motas): **pintura sin colar (el 100 % de lo que echaste al
  depósito)**.»

**Ayuda por nivel.** Fácil y Medio: el colador se ilumina cuando está bien encajado y una marca dice cuánto cabe. Difícil y
examen: nada.

**Tests headless.** `tests/rutina/test_colado.gd`: encaje por distancia; verter despacio → todo colado; deprisa → rebosa lo
que pasa de la capacidad; sin colador → todo sin colar; motas proporcionales a la fracción sin colar y repartidas por toda
la práctica (no solo al principio, a diferencia de la purga); todo colado → 0.

**Solo con gafas.** Que encajar el colador y verter en un blanco pequeño (boca de ~8 cm) sea cómodo; que se vea el nivel del
colador.

**Coste.** Render: colador + líquido del colador = **2 mallas, ~200 triángulos** (el chorro es el compartido). Código:
**pequeño** (reutiliza verter y las motas). Riesgo: **bajo**.

---

### Paso 7. Desengrasar la pieza (dos trapos)

**Decidido por Fede (16 nov 2026):** se desengrasa con **dos trapos**: uno **húmedo** con antisilicona para aplicar
(disuelve la grasa y la silicona) y otro **limpio y seco** para retirar (se lleva lo disuelto).

**Qué hace el alumno (mandos).**

1. Coge el **trapo húmedo** (el azul) con una mano y la **botella de antisilicona** con la otra. Aprieta el **gatillo** de
   la mano de la botella apuntando al trapo: el trapo queda **empapado**. Deja la botella.
2. **Frota** toda la pieza con el trapo húmedo: lo apoya en la superficie y lo pasa sin dejar zonas. El trapo se va
   secando con la superficie frotada y, seco, ya no disuelve: se vuelve a humedecer con la botella.
3. Coge el **trapo seco** (el blanco) y **repasa** la pieza para **retirar** lo que dejó el húmedo. Se puede hacer con un
   trapo en cada mano, el seco detrás del húmedo, como se hace en el taller. Si el trapo seco recibe antisilicona, se
   moja y ya no sirve para secar (hay que cogerlo seco de nuevo).

**Escritorio.** Clic en el trapo húmedo; **E** lo humedece con antisilicona; **clic mantenido y arrastrar** sobre la pieza
para frotar; clic fuera de la pieza para dejarlo. Igual con el trapo seco (sin E). Con el ratón solo se lleva un trapo a la
vez: primero el húmedo y después el seco.

**Cómo se detecta (sin colisiones de física).** Al montar la pieza ya se calcula su geometría horneada (punto y normal de
cada texel, `MapaGeometria`). Se reduce a **64 × 64 celdas** con su punto y su normal, y se ordenan en una rejilla del
espacio (celdas de 5 cm) para buscar rápido. En cada fotograma, **para cada trapo que se lleva**: las celdas a menos del
radio del trapo (5 cm) y a menos de 1,5 cm de la superficie **por delante o por detrás** (en VR la mano atraviesa la pieza:
no hay tope) suman la distancia recorrida al frotado **de ese trapo**; si va muy deprisa, cuenta la mitad. Con dos trapos
son dos búsquedas por fotograma en la misma rejilla. Con el ratón, el rayo de la cámara busca la celda más cercana en esa
misma rejilla.

**Cómo se mide si está bien hecho.** Cada celda guarda dos cosas:

- **Frotado con el húmedo** (solo cuenta con el trapo húmedo). Lo que se disuelve es la fracción
  `d = min(1, frotado_húmedo ÷ frotado_mínimo)` de la contaminación de la celda. Lo disuelto **no desaparece**: queda en la
  superficie como **residuo** (antisilicona con la grasa disuelta).
- **Frotado con el seco** (solo cuenta con el trapo seco **sobre residuo**: pasar el seco antes que el húmedo no hace
  nada). Retira la fracción `min(1, frotado_seco ÷ frotado_mínimo_seco)` del residuo. Si después se vuelve a pasar el
  húmedo, deja residuo nuevo y hay que volver a secar.

Medidas que salen: **% de la pieza frotada con el húmedo**, **% de lo frotado que se secó** (los dos con el peso de cada
zona), contaminación que queda sin disolver y residuo que queda sin retirar.

**Datos que lee.** `data/rutina/`: número y tamaño de las manchas de grasa (huellas) por m², contaminación de fondo,
radio de cada trapo, distancia de contacto, frotado mínimo del húmedo y del seco, velocidad máxima, superficie que frota
un trapo húmedo antes de secarse, **factor del residuo** y densidad máxima de cráteres. **[Provisional]**: 4–8 huellas por
m² de 2–6 cm; radio 5 cm los dos trapos; frotado mínimo 10 cm (≈ 2 pasadas) el húmedo y 10 cm el seco; velocidad máxima
1 m/s; un trapo húmedo frota 0,5 m² antes de secarse; factor del residuo 0,3.

**Consecuencia y cálculo.** **Camino C** (3.6), con una **contaminación efectiva** por celda:

```
contaminación efectiva = contaminación sin disolver  +  factor_residuo · residuo sin retirar
```

- **Zona sin frotar con el húmedo** → queda la contaminación entera → **cráteres y ojos de pez** en esa zona, con la
  densidad completa. **[Libro, ud. 14, p. 407: cráteres y ojos de pez por silicona; desengrasar con antisilicona]**.
- **Zona frotada con el húmedo pero sin secar con el seco** → queda el residuo → **cráteres en esa zona, pero menos**: la
  densidad se multiplica por el factor del residuo (0,3: un 30 % de la que daría la zona sin desengrasar). Es la
  consecuencia menor que pidió Fede, y no es un defecto nuevo: son los mismos cráteres, con otra causa. **[Taller]**.
- Las dos son **proporcionales**: la mitad de frotado deja la mitad de contaminación o de residuo; toda la pieza frotada y
  secada → 0 cráteres.
- **Desengrasar después de pintar no sirve** (la contaminación ya está bajo la pintura).

La técnica de los dos trapos (uno húmedo para aplicar y otro seco para retirar) es **[Taller]**: el resumen del libro
solo dice «desengrasar con antisilicona».

**Mensaje en el informe.**

- Paso: «Desengrase: frotaste con el trapo húmedo el 92 % de la pieza y secaste con el seco el 70 % de lo frotado. Quedó
  sin frotar la franja de abajo y sin secar la mitad derecha.»
- Defecto: «Cráteres en el borde inferior (zona afectada 40 cm², 6 cráteres): **silicona o grasa en la superficie: zona sin
  desengrasar con el trapo húmedo**.»
- Defecto: «Cráteres en la mitad derecha (zona afectada 60 cm², 3 cráteres): **restos de desengrasante: no los retiraste
  con el trapo seco**.»

**Ayuda por nivel.** Fácil y Medio: en el panel de la práctica (2D, no en la pieza) el mapa de 64 × 64 con tres colores:
**gris** (sin desengrasar), **azul** (frotado con el húmedo, falta secar) y **verde** (desengrasado y seco). Difícil y
examen: nada. La contaminación y el residuo **no se ven en la pieza** (como la silicona de verdad); dibujar la huella
húmeda del trapo sobre la pieza costaría render en las Pico y queda fuera.

**Tests headless.** `tests/rutina/test_desengrase.gd`:

- frotar una franja con el húmedo (trayectoria sintética) disuelve solo esa franja y deja residuo en ella;
- el trapo seco sobre la franja retira el residuo; el seco **antes** que el húmedo no hace nada; volver a pasar el húmedo
  deja residuo nuevo;
- un trapo húmedo que se ha secado no disuelve; el trapo seco mojado con antisilicona no seca;
- muy deprisa frota menos; las celdas se encuentran también con la mano por detrás de la superficie (hasta 1,5 cm);
- cráteres: sin frotar → densidad completa; frotado sin secar → el factor del residuo (0,3); frotado y secado → 0;
  la mitad de frotado → menos cráteres que nada de frotado (monótono); el informe da la causa de cada zona;
- con dos trapos a la vez, el trabajo por fotograma sigue por debajo de 2 ms en el peor caso (pieza más grande).

**Solo con gafas.** Que frotar sin tope físico se sienta natural (la vibración hace de tope); que llevar un trapo en cada
mano sea cómodo; que los dos trapos se distingan a simple vista (color); que el radio y la distancia de contacto no dejen
zonas «imposibles» (pestañas, remaches, curva del carenado); que no canse en la sección de fuselaje.

**Coste.** Render: trapo húmedo, trapo seco y botella = **3 mallas, ~400 triángulos**; el mapa solo en el panel (que ya
existe). Código: **grande** (antes medio-grande: la búsqueda en la geometría horneada sin física, ahora con dos trapos,
dos medidas por celda, el residuo y dos causas). Riesgo: **medio** (piezas con pestañas y curvas; el gesto de dos manos).

---

### Resumen de costes

| Paso | Mallas nuevas (rutina) | Triángulos | Pintando | Código | Riesgo |
|---|---|---|---|---|---|
| 1. Mezclar (incluye la base común) | 6 | ~900 | 0 | Grande | Medio |
| 2. Viscosidad | 4 | ~400 | 0 | Medio | Bajo |
| 3. Purgar / limpiar | 0 | 0 | lectura de sitios si hay residuo | Medio | Medio |
| 4. Probeta | 1 + textura 8 KB | 2 | asimetría en el depósito (unas operaciones) | Grande | Medio |
| 5. Filtro de aire | 2 | ~150 | lectura de sitios si hay agua | Medio | Bajo / medio |
| 6. Colar | 2 | ~200 | lectura de sitios si hay sin colar | Pequeño | Bajo |
| 7. Desengrasar (dos trapos) | 3 | ~400 | lectura de sitios si hay contaminación o residuo | Grande | Medio |
| **Total** | **18** | **~2.050** | **0 de render** | | |

---

## 5. El informe

- **JSON:** una sección nueva `"rutina"` con `pedida` (sí/no), el nivel, si era examen y un apartado por paso con lo que
  hizo y lo medido. Ejemplo:

  ```json
  "rutina": {
    "pedida": true, "nivel": "medio", "examen": false, "temperatura_taller_c": 14,
    "pasos": {
      "mezcla":     {"hecho": true, "base_ml": 210, "endurecedor_ml": 62, "diluyente_ml": 0,
                     "relacion": "3,4 : 1", "relacion_ficha": "3 : 1", "diluyente_pct": 0,
                     "viscosidad_s": 16.3, "viscosidad_ficha_s": [12, 16], "derramado_ml": 6},
      "viscosidad": {"medida": true, "medido_s": 16.8, "real_s": 16.3, "error_s": 0.5, "valida": true},
      "purga":      {"hecho": true, "segundos": 0.9, "ml": 2, "residuo": 0.51},
      "probeta":    {"hecha": false, "boquilla_sucia": false},
      "filtro":     {"agua_restante": 0.09, "llave_abierta": 0.0},
      "colado":     {"colado_ml": 260, "sin_colar_ml": 0, "rebosado_ml": 15},
      "desengrase": {"frotado_humedo_pct": 92, "secado_pct": 70}
    }
  }
  ```

- Cada **defecto** de la rutina lleva además `"origen": "rutina"`, `"paso"` y, para cráteres y motas, `"numero"` y
  `"area_cm2"` (zona afectada). Su `"descuento"` es 0 en Fácil y lo dice: «sin descuento en Fácil».
- **CSV:** una fila por paso (`paso;hecho;medida;valor;ficha;consecuencia`) a continuación de las métricas.
- **Pantalla de resultados:** los defectos con su causa como hoy; un apartado «Antes de pintar» con una línea por paso.
- **Mapa de calor PNG:** sin cambios (los cráteres y motas ya están en el espesor).

---

## 6. Pasos y partes descartados

| Qué | Por qué se descarta | Qué queda |
|---|---|---|
| **Prueba de goteo** con las orejetas en vertical (rociar sin mover hasta que gotee y ver si el goteo es parejo) **[Libro, ud. 13, pp. 379–380]** | Haría falta simular el descuelgue en la probeta (otro cálculo de película húmeda); la pasada horizontal ya enseña la asimetría | La pasada o el disparo corto del paso 4 |
| **Remover la mezcla** con la varilla **[Taller]** | El gesto es barato (dar vueltas dentro del vaso), pero su consecuencia (viscosidad y curado que cambian a lo largo del depósito) obligaría a una viscosidad que varía durante la práctica, y el umbral de descuelgue se guarda por texel. Decisión 8: **más adelante** | Nada; se puede añadir después |
| **Reposo / tiempo de inducción** (dejar reposar para que salgan las burbujas **[Libro, ud. 13, p. 371]**; inducción de 30 min de la epoxi, hoja técnica) | Es esperar, no un gesto | Puede ir en la ficha como aviso |
| **Gamuza atrapapolvo** **[Libro, ud. 13, p. 372]** | Es el mismo gesto que desengrasar; no estaba en la lista de esta fase | En la lista «Hecho», sin consecuencia. Siguiente candidata |
| **Pieza a tierra** **[Libro, ud. 13, p. 372]** | Su consecuencia (polvo por electricidad estática) no se puede medir con datos | En la lista «Hecho» |
| **Comprobar juntas y piezas de la pistola** **[apartado 6.2 de `base-libro.md`]** | Es mirar; desmontar la pistola en piezas pequeñas es caro de modelar y de manejar | En la lista «Hecho» |

De los 7 pasos pedidos, **ninguno se descarta entero**: todos son un gesto con los mandos sin física y sin coste de render
pintando.

---

## 7. Orden de implementación (3 PR)

Cada PR deja `tools/check.sh` en verde, se prueba entero en escritorio y apunta lo que queda con gafas en
`docs/pruebas-pendientes-gafas.md`. Orden de Fede: mezclar, viscosidad, purgar, probeta; después drenar, colar,
desengrasar.

### PR 3d-1: mesa, mezclar y copa

- **Contenido:** mesa y objetos (Blender, horneados y sin sombreado); módulo nuevo `rutina/` (se añade a la lista de
  carpetas de `CLAUDE.md`); coger y soltar sin física; entrada de mano y adaptador de escritorio; contexto `"rutina"` de
  los controles; pistola en el gancho; `EstadoRutina`; `data/rutina/por_defecto.tres`; campos de mezcla y viscosidad en
  `data/productos/`; pasos 1 y 2; guía del panel «Antes de pintar» (marca lo que el simulador **ve** hecho; en examen, nada);
  sección `"rutina"` del informe; ocultar la mesa al pintar y test de presupuesto.
- **Temperatura del taller** (decisión 2): al azar entre 15 y 25 °C en cada intento, con el termómetro de la pared.
- **Depósito de la pistola** (decisión 4): ~~al empezar, toda la mezcla del vaso pasa sola al depósito~~ el alumno **lo llena a mano** vertiendo el
  vaso en su boca (arreglos del 18 nov, 2.ª tanda: ver el final de este documento; el colador del paso 6 llega en el PR 3d-3). Si se acaba, la pistola
  echa solo aire → zonas sin cubrir con la causa «te quedaste sin pintura». **«Rellenar»** abre la mesa **con el reloj en marcha**: se mezcla más
  (pasos 1 y 2) y se vierte en el depósito.
- **Copa Ford 4** (decisión 9), la de las fichas: los rangos de viscosidad que se añaden a `data/productos/` son de copa
  Ford 4 y llevan `PENDIENTE VALIDAR (Fede)` por si en clase se usa otra copa.
- **Reutiliza:** `AjustesPintura.factor_viscosidad_descuelgue` (con la viscosidad de la mezcla), la piel de naranja de hoy,
  `CalculadorVelocidad`, `RigAlumno.vibrar`, el panel «Antes de pintar», `RutinaPrevia`, la contabilidad de ml de la
  pistola y el detector de «sin cubrir».
- **Modelo nuevo:** vertido (inclinación → caudal); ley de dilución y de temperatura; término de piel de naranja por
  viscosidad (dibujo y detector); volumen del depósito.
- **Sin defectos nuevos** (ni cráteres ni motas todavía).
- **Medida obligatoria con gafas tras implementarlo:** volver a medir los **FPS en las Pico** (APK, escala 1,0) en la
  **escena de preparación con la mesa y todos sus objetos a la vista**, vertiendo y con la copa en la mano (objetivo
  72 FPS sin tirones; anotar el tiempo de GPU como en `docs/rendimiento.md`). Medir también **«Rellenar»**: la mesa a la
  vista con la pieza recién pintada oreando. Las medidas de hoy (72 FPS, GPU 4,5 ms en el menú) son **sin** la mesa: no
  valen para la fase 3d. Se apunta en `docs/pruebas-pendientes-gafas.md` en el mismo PR, y si no llega a 72 FPS se
  recorta la mesa (menos objetos o menos triángulos) antes de seguir con el PR 3d-2.

### PR 3d-2: purgar, limpiar y probeta + motas

- **Contenido:** pasos 3 y 4; cubo (horneado); residuo de la pistola; sitios de defectos y capa `"motas"`; detector por
  zona afectada; probeta en CPU 64 × 32; asimetría del abanico en el depósito (CPU y GPU); aviso de purga en Medio;
  pistola sucia con «Repetir» del mismo alumno; boquilla sucia al azar 1 de cada 4 intentos en Medio y Difícil (nunca en
  Fácil ni en feria; decisión 3).
- **Motas** (decisión 6): las causas de la propuesta y `penalizacion_defectos` 0,2 (motas) y 0,3 (cráteres) en
  `data/evaluacion/`, con `PENDIENTE VALIDAR (Fede)`.
- **Reutiliza:** el cono de pulverización (tinte), la contabilidad de ml de la pistola, `ModeloPulverizacion`,
  `CoberturaEnVivo` (subida de textura en otro hilo), las métricas de uniformidad y su causa.
- **Modelo nuevo:** defectos que salen con el chorro (camino B), **motas**, agrupación por zona afectada, asimetría del
  abanico.

### PR 3d-3: filtro de aire, colar y desengrasar + cráteres

- **Contenido:** pasos 5, 6 y 7; el depósito se llena **a mano** a través del colador (sustituye al llenado automático
  del PR 3d-1, también al rellenar); **cráteres** (perfil con reborde) en el depósito y en el detector; contaminación de la
  pieza y su mapa de 64 × 64; capa `"crateres"`; la lista «Hecho» se queda solo con gamuza, tierra y juntas.
- **Dos trapos** (decisión 7): húmedo para aplicar y seco para retirar; residuo con factor 0,3. Es el paso más caro del
  PR: el desengrase pasa de medio-grande a **grande**, y el PR 3d-3 es el más grande de los tres (antes, parecido al 3d-2).
- **Reutiliza:** verter (paso 1), sitios, capas y zona afectada (PR 3d-2), modelo de presión (fuga), geometría horneada de
  la pieza (`MapaGeometria`), panel de cobertura (para el mapa del desengrase en Fácil y Medio).
- **Modelo nuevo:** cráteres (en el chorro y pegados a la superficie), contaminación y frotado.

---

## 8. Libro y taller: resumen

| Paso | Viene del libro | Es criterio de taller (o provisional) |
|---|---|---|
| Mezclar | Mezclar según el fabricante (ud. 13, p. 371); relaciones de ejemplo (ud. 8, p. 269; ud. 11, p. 330); exceso de dilución → descuelgue (ud. 14, p. 409); exceso de activador → cuarteado (ud. 14, p. 412) | Vaso graduado con escalas; ley exponencial de la dilución; tolerancias de dosificación; ángulos y caudal de verter |
| Viscosidad | Copa de 4 mm a 20 °C, tiempo de vaciado (ud. 2, p. 47; ud. 13, p. 379); viscosidad alta → piel de naranja (ud. 2, p. 47; ud. 14, p. 409); la lata viene espesa (ud. 2, p. 47); diluyente según la temperatura (ud. 11, pp. 328, 337) | Parar el cronómetro cuando se corta el chorro; ±0,5 s; coeficiente de temperatura; temperatura del taller por intento |
| Purgar / limpiar | Purgar con disolvente; limpiar nada más acabar (ud. 3, p. 77) | Motas por pistola sin purgar o sin limpiar; ml de purga |
| Probeta | Probeta en las mismas condiciones (ud. 13, p. 371); elipse simétrica (ud. 13, pp. 379–380; ud. 3, pp. 67–68); boquilla sucia → abanico defectuoso (ud. 3, pp. 88–89) | Limpiar la boquilla girándola en disolvente; probabilidad de boquilla sucia |
| Filtro de aire | El filtro retiene agua y aceite (ud. 2, pp. 38–39, 52–54); cráteres por agua en la red (ud. 14, p. 407) | Agua inicial; fuga de presión con la llave abierta; manejo de la llave |
| Colar | Filtrar al llenar el depósito, tamices 90–220 µm (ud. 2, p. 53; ud. 13, p. 371 ⚠) | Motas por pintura sin colar; capacidad y caudal del colador |
| Desengrasar | Cráteres y ojos de pez por silicona; desengrasar con antisilicona (ud. 14, p. 407) | Dos trapos (húmedo para aplicar, seco para retirar); residuo que cuenta un 30 %; trapo húmedo que se seca; 2 pasadas; huellas por m² |

---

## 9. Valores iniciales propuestos (`PENDIENTE VALIDAR (Fede)`)

Todos van a `data/rutina/por_defecto.tres` salvo los que dicen otro fichero. Se pueden cambiar después sin tocar código.

| Valor | Propuesto | Origen |
|---|---|---|
| Agarre: coger / soltar / radio | 0,7 / 0,3 / 8 cm | Provisional (comodidad) |
| Vertido: θ lleno / θ vacío / Δθ / caudal máximo | 50° / 110° / 40° / 30 ml/s | Provisional |
| Ley de dilución `k_dil` / `k_end` | 2 / 0,5 | Taller / provisional |
| Temperatura del taller por intento / `k_temp` | 15–25 °C / 2,5 % por °C | Taller / provisional (rango aprobado: decisión 2) |
| Copa: llenado / inclinación máx. / error de una medida buena | 1 s / 10° / 0,5 s | Taller |
| Purga: ml_purga / residuo bueno | 3 ml / 0,05 (≈ 4 s) | Provisional |
| Boquilla sucia: probabilidad por nivel / asimetría | Fácil 0 · Medio 0,25 · Difícil 0,25 / 20–40 % | Decidido (decisión 3) / provisional |
| Limpiar la boquilla | 2 vueltas (720°) | Taller |
| Filtro: agua inicial / caída de presión con la llave abierta | 40–80 % / 0,4 bar | Taller / provisional |
| Colador: capacidad / caudal | 60 ml / 8 ml/s | Provisional |
| Depósito de la pistola (ficha de la pistola) | 610 ml | Libro, ud. 3, p. 72 |
| Desengrase: huellas / radio de cada trapo / frotado mínimo húmedo y seco / velocidad máx. | 4–8 por m² de 2–6 cm / 5 cm / 10 cm y 10 cm / 1 m/s | Taller / provisional |
| Desengrase: superficie que frota el trapo húmedo antes de secarse / factor del residuo sin retirar | 0,5 m² / 0,3 | Provisional (decisión 7: dos trapos) |
| Cráteres: diámetro / densidad máxima | 2–3 mm / 4 por dm² | Decidido «pequeños» / provisional |
| Motas: diámetro / densidad máxima | ~1 mm / 3 por dm² | Decidido «pequeñas» / provisional |
| Zona afectada: radio de agrupación / densidad mínima (`data/evaluacion/`) | 3 cm / 1 por dm² | Provisional |
| `penalizacion_defectos` de cráter / mota (`data/evaluacion/`) | 0,3 / 0,2 | Decidido (decisión 6); PENDIENTE VALIDAR (Fede) |
| Copa de viscosidad | Ford 4 (la de las fichas) | Decidido por ahora (decisión 9); PENDIENTE VALIDAR (Fede) por si en clase se usa otra |
| Niveles sin descuento por la rutina | `["facil"]` | Decidido |

---

## 10. Decisiones de Fede

### 10.1 Aprobadas el 16 nov 2026

| # | Pregunta | Decisión | Qué cambia en la propuesta |
|---|---|---|---|
| 1 | Endurecedor fuera de la relación | **Aviso en el informe** | Cambia un poco la viscosidad (`k_end`) y sale como aviso («en el taller la pintura quedaría blanda y sin brillo»). **No** hay defecto de falta de brillo |
| 2 | Temperatura del taller | **Al azar entre 15 y 25 °C en cada intento, con termómetro visible** | El termómetro de la pared (texto 3D) enseña la temperatura del intento; `factor_temperatura` del paso 2. Va en el PR 3d-1 |
| 3 | Boquilla sucia «sembrada» | **1 de cada 4 intentos en Medio y Difícil; nunca en Fácil ni en el modo feria** | Probabilidad 0,25 **por nivel** en `data/rutina/` (Fácil 0, Medio 0,25, Difícil 0,25). Va con el nivel elegido: en examen con Medio o Difícil sí sale; en examen con Fácil, no. La feria no pide la rutina (el equipo sale limpio). La boquilla sucia por no haber limpiado la pistola en el intento anterior del mismo alumno (paso 3) sale en todos los niveles: es su propio fallo, no uno sembrado. Va en el PR 3d-2 |
| 4 | Depósito que se vacía | **Sí, y se rellena con el reloj en marcha** | Si se acaba la pintura del depósito, la pistola echa solo aire: quedan zonas sin cubrir con la causa «te quedaste sin pintura: mezclaste X ml y la pieza pedía unos Y». El botón **«Rellenar»** abre la mesa sin parar el reloj (la mano sigue oreando). Va en el PR 3d-1 (ver apartado 7) |
| 5 | Agua del filtro entre capas | **Más adelante** | En esta fase el filtro se drena **una vez por sesión** (no se vuelve a llenar tras «Dejar secar») |
| 8 | Remover la mezcla | **Más adelante** | Sigue descartado en esta fase (apartado 6) |

### 10.2 Aprobadas el 16 nov 2026 (segunda tanda)

| # | Pregunta | Decisión | Qué cambia en la propuesta |
|---|---|---|---|
| 6 | Motas | **Las causas y los pesos de la propuesta** | Causas: pistola sin purgar o sin limpiar, pintura sin colar. `penalizacion_defectos` en `data/evaluacion/`: **0,2 las motas y 0,3 los cráteres** (un descuelgue grave resta 0,5), con `PENDIENTE VALIDAR (Fede)`. Va en el PR 3d-2 |
| 7 | Desengrase | **Dos trapos**: uno húmedo con antisilicona para aplicar y otro limpio y seco para retirar | Paso 7 reescrito: el gesto con dos trapos, el frotado de cada uno por celda, cráteres completos donde no se frotó con el húmedo y un 30 % (factor del residuo, provisional) donde no se secó con el seco. El PR 3d-3 sube de coste (apartado 7) |
| 9 | Copa de viscosidad | **Ford 4 por ahora**, como las fichas | La copa del simulador es la Ford 4; los rangos de viscosidad nuevos de `data/productos/` son de Ford 4 y llevan `PENDIENTE VALIDAR (Fede)` por si en clase se usa otra (el libro habla de la DIN 4 mm, discrepancia 13 de `base-libro.md`). Va en el PR 3d-1 |
| — | Boquilla sucia por no limpiar la pistola en el intento anterior | **Se queda así** | Sale sucia en **cualquier nivel** (es el fallo del propio alumno, no uno sembrado). Solo el mismo alumno con «Repetir»; nunca pasa al alumno siguiente |

Además, **comprueba el sitio en el aula**: la mesa va en el lado de la mano libre, a un paso del caballete. Hace falta ~1 m²
libre a ese lado dentro del área de juego de las gafas. La posición se cambia en `data/rutina/` si no cabe.


---

## PR 3d-1: lo que se hizo y en qué se aparta de la propuesta (16 nov 2026)

Hecho: módulo `rutina/`, la mesa con sus objetos, coger y soltar sin física, la entrada de mano y su adaptador de escritorio, la pistola
colgada de su gancho, `EstadoRutina`, `data/rutina/por_defecto.tres`, los campos de mezcla y viscosidad de `data/productos/`, los pasos 1 y
2, la guía del panel (marca lo que el simulador ve hecho; en examen, nada), la sección `rutina` del informe (JSON, CSV y pantalla de
resultados), ocultar la mesa al pintar y el test de presupuesto, el depósito de la pistola que se vacía y **«Rellenar»**. Sin defectos nuevos
(ni cráteres ni motas). Tests en `tests/rutina/`, `tests/feria/test_feria_sin_rutina.gd` y `tests/rendimiento/test_coste_escena_pico.gd`.

**En qué se aparta de la propuesta** (todo para que Fede lo sepa y lo cambie si no le gusta):

1. **La mesa no está horneada en la cabina.** La propuesta decía «Blender, horneados»; aquí no hay Blender, así que la mesa se construye con código
   (cajas y cilindros fusionados con el color en los vértices, 3 materiales sin sombreado). Cuesta **+11 mallas y +1.200 triángulos** en el peor
   caso (`docs/rendimiento.md`). Hornearla en la malla de la cabina es una mejora posterior.
2. **El cronómetro** va en el cuadro de la mesa (junto al termómetro), no en la muñeca de la mano que no lleva la copa. Decidirlo con las gafas.
3. **El objeto «pistola»** no se puede coger del gancho ni colgar en este PR (empieza colgada y vuelve sola a la mano al empezar la cuenta
   atrás; hasta el PR 3d-2, que purga, no hace falta cogerla). El resto de objetos, sí.
4. **«Rellenar» añade ml, pero la viscosidad de la pintura del intento sigue siendo la de la primera mezcla** (paint/ fija el umbral de descuelgue al
   empezar). Lo mezclado de nuevo, con su viscosidad, queda anotado en el informe (`rutina.pasos.deposito.rellenos`). El llenado a mano con el
   colador llega en el PR 3d-3.
5. **Sin mezclar nada, el depósito sale vacío** (la pistola solo echa aire): es la consecuencia de «todos los pasos existen siempre». «Empezar»
   no se bloquea; en aprendizaje, el pie de «Antes de pintar» avisa («Aún no has mezclado nada…»; en examen, nada).
6. **En Fácil, solo los defectos de la rutina no restan** (descuelgue, chorreras, piel de naranja por la mezcla; zonas sin cubrir por quedarse sin
   pintura). Las métricas de espesor (en tolerancia, sin cubrir) cuentan lo que hay en la pieza, también en Fácil: si el alumno se queda sin
   pintura, esa falta de cubrición sí baja la nota del apartado de espesor.
7. **«Repetir»** con la rutina pedida vuelve a «Antes de pintar» (otra mezcla, otra temperatura), en vez de empezar directamente. **«Reiniciar pieza»**
   (menú de pausa) conserva la mezcla y llena el depósito.
8. **Un intento recuperado** tras un cierre brusco no lleva la rutina (no se guarda): pinta con el depósito sin límite y sin informe de rutina.
9. **«Siguiente paso ›»** y la franja de «hecho» siguen en «Antes de pintar», pero la nota de la franja de «hecho» pasó al rótulo para que quepan los 7
   pasos (`docs/menus.md`).
10. **Los rangos de viscosidad de las fichas** son de copa Ford 4 (decisión 9); varios están **estimados** porque la hoja los da en DIN 4 / ISO 4 mm
    (`data/productos/`, comentarios de cada ficha; `docs/docente/valores-pendientes-validar.md`, sección 11).
11. **Se puede apagar todo** con `rutina_fisica_activa = false` en `data/sesion/por_defecto.tres` (las capturas de documentación y las mediciones
    de pintura lo hacen: son de pintura, no de la mesa).

## PR 3d-2: lo que se hizo y en qué se aparta de la propuesta (17 nov 2026)

**Qué entra:** pasos 3 y 4 (purgar y limpiar la pistola, prueba de abanico en la probeta) y las **motas** (camino B): la pistola se coge del gancho; cubo
de purga, probeta y trapo con disolvente en la mesa; `PurgaPistola`, `LimpiezaPistola`, `ProbetaAbanico` (`rutina/`); `SitiosDefectos` y la capa
`"motas"` (`paint/`); `DetectorMotas` (`evaluation/`); asimetría del abanico en el depósito (CPU y GPU); pasos `purga`, `limpieza` y `probeta` del informe;
contexto `"rutina"` de `data/controles/`. Tests: `tests/rutina/test_purga.gd`, `test_limpieza.gd`, `test_probeta.gd`, `test_motas.gd`.

**En qué se aparta** (para que Fede lo sepa y lo cambie si no le gusta):

1. **Limpiar la pistola es con el trapo con disolvente**, no vertiendo disolvente en el depósito y disparando al cubo (lo pidió así el encargo del PR; la
   propuesta decía lo segundo). La boquilla se limpia girando la muñeca en el cubo, como decía la propuesta. Verter disolvente (paso 1) sigue siendo posible
   añadirlo después.
2. **El modelo del abanico no tenía asimetría** (el encargo decía «que ya existe»): se ha añadido (`ModeloPulverizacion.asimetria_abanico`): inclina
   el reparto de forma lineal, sin cambiar la masa. Cambia `deposito.glsl` (una línea y un parámetro): hay que repetir `test_motor_gpu.gd` con GPU.
3. **La mancha de la probeta se calcula en otro hilo** (`TareaSegundoPlano`, un lote cada 0,2 s) y el «torcida» se mide al llegar el cálculo. Con el cálculo en
   el hilo principal costaba ~2 ms por fotograma en un PC (unos 10 ms en las Pico).
4. **«Limpiar al terminar»** (decisión de Fede, 18 nov): botón **«Limpiar la pistola»** en la pantalla de resultados, con el aviso «pistola sin limpiar: en el taller,
   la siguiente pintura saldría con motas» (sin restar nota y sin tocar el informe ya hecho). **Entre intentos («Repetir») y con un alumno nuevo la pistola llega
   limpia** (cambia lo que decía el apartado 10.2: «Repetir» del mismo alumno ya no empieza sucio); la pistola sucia solo se hereda **entre capas de un sistema**.
   **Tiempo de purga: 2–3 s** (`ml_purga` 1,9 ml → ~2,5 s con la pistola de serie; el doble si viene sin limpiar de la capa anterior).
5. **El color de las motas** no es el del producto anterior: una mota es solo espesor de más (la pintura no guarda de qué color era cada grano); el informe sí
   dice «restos de la base».
6. **La probeta cuenta aunque se haga antes de purgar** (la propuesta decía «después de purgar y antes de pintar»): no se ve inconveniente, la prueba sirve igual.
7. **Los sitios** se reparten por celdas de una rejilla UV de referencia (128 × 128) para no depender de la resolución del mapa (2048 o 512). Si dos sitios caen
   en el mismo texel (solo con mapas muy bajos) el texel guarda el de menor `u`.
8. **Presupuesto de la mesa:** +16 mallas (tope 18), ~+1.450 triángulos (tope 3.000), **6 materiales** (antes 4: papel con textura y chorro de la purga) y
   6 etiquetas 3D (antes 5). El test de presupuesto lo recoge. La mesa sigue sin estar horneada en la cabina.
9. **La capa `"motas"`** es un **conteo** (al agrupar en bloques se suma, no se hace la media) y `CapasPintura.VERSION` pasa a 3. La cuenta de motas va en el canal
   libre (A) de la textura `aplicacion` del motor de GPU; la textura de sitios (R32F) es la 12.ª del motor (el test de «sin coste por capa» pasa de 11 a 12).
10. **El aviso «¿Has purgado la pistola?»** sale solo en aprendizaje (en examen no hay avisos), en los niveles de `niveles_con_aviso_purga`.
11. **«Limpiar la pistola»** de la lista de «hecho» de «Antes de pintar» ya no se marca a mano con la rutina física: el simulador lo ve (purgada, y limpiada si venía sin
    limpiar).

## Arreglos de la mezcla tras la prueba de Fede con las Pico (18 nov 2026)

**Qué entra:** (1) arreglo de los FPS al coger y verter (`docs/rendimiento.md`, «Mesa: coger y verter»: los avisos de la mesa y los textos 3D a 10 Hz y solo si
cambian, la pantalla «Antes de pintar» solo toca su tema si cambia, el material del chorro y la vibración ya no se rehacen en cada fotograma, el cono guía no se
dibuja con la pistola colgada; test `tests/rendimiento/test_coste_verter.gd`); (2) pulsador **«Empezar la mezcla de nuevo»** (R sin gafas): vacía vaso, copa y
vaso de recogida, llena los botes y pone a cero lo medido y el cronómetro; lo tirado cuenta en el **ahorro** («tiraste X ml al reiniciar», `ResumenAhorro`) y en el
informe de la rutina, también en examen; (3) **etiquetas** en los botes (textos en `data/rutina/`, `textos` y `nombres_etiqueta`); (4) **formas reales**: lata de
1 l (pintura) y de 0,5 l (endurecedor) con tapa y asa de alambre, botellas de diluyente y de disolvente de limpieza, copa Ford 4 de aluminio sobre trípode con
canal de rebosadero, orificio de 4 mm y «Ford Cup» con número de serie grabados; (5) **vaso de mezcla con escalas** (tronco de cono; escala de ml cada 50 con
números cada 100 hasta 550 y columnas 2:1–5:1 con dos marcas, V y V × (1 + 1/n); alturas calculadas con la forma); en Fácil se ilumina la columna de la ficha;
(6) **paso 2 con la copa sobre trípode** (arriba, «Paso 2»).

**En qué se aparta de lo pedido o de la propuesta** (para que Fede lo sepa y lo cambie si no le gusta):

1. **Sin fotos de referencia** en `assets/referencias/` (no existe la carpeta): las medidas del vaso Würth, la copa Ford y los botes son de catálogo y de memoria,
   todas `PENDIENTE VALIDAR (Fede)`.
2. **El vaso de mezcla ahora se coge** (para verterlo en la copa) y los botes vierten en él esté donde esté. Al inclinarlo, su líquido se inclina con él (no se
   simula la superficie horizontal).
3. **El texto de los botes redondos es geometría enrollada** en el bote (no un texto flotante): se lee pegado a la etiqueta, sin transparencia ni llamadas de dibujo
   nuevas, pero cuesta ~18 triángulos por letra. Por eso la etiqueta de la pintura lleva un **nombre corto** del producto (`nombres_etiqueta`, p. ej. «APAREJO 2K»)
   y «ENDURECEDOR» sale a ~0,9 cm en vez de 1,2 cm (no cabe en el frente de la lata de 0,5 l). Las etiquetas de las botellas (caras planas) y el cartel del
   pulsador son textos 3D.
4. **Lo que cae fuera** de la copa (rebosado a la bandeja) y lo que se derrama salen en el informe; lo **rebosado no se suma** al ahorro (solo lo tirado al reiniciar,
   como se pidió).
5. **Se tapa el orificio con cualquier mano libre** (la que no lleva nada), no solo la contraria a la pistola; el cronómetro es el gatillo de cualquier mano que no
   lleve la pistola (la que tapaba, normalmente).
6. **Rellenar** (pintando) abre la mesa como antes: botes llenos y vasos vacíos.


## Arreglos de la mezcla tras la prueba de Fede con las Pico, 2.ª tanda (18 nov 2026)

**Qué ya existía en `main`** (se comprobó antes de empezar y no se ha rehecho): el pulsador **«Empezar la mezcla de nuevo»**, las **etiquetas de los botes**,
la **escala de ml** del vaso (cada 50 con números cada 100) y las **columnas 2 : 1 a 5 : 1 con dos marcas**, y la **copa Ford 4 sobre su trípode** con canal de
rebosadero. Lo que faltaba y entra ahora:

1. **Nivel legible con cualquier color.** El líquido de la rutina (vaso, copa, vaso de recogida, depósito de la pistola y el chorro) es gris azulado oscuro
   de `data/rutina/` (`color_liquido`); un **anillo fino** sobre la superficie (amarillo; verde con la copa o el depósito llenos); el **borde de las bocas
   marcado**; en la copa, la **zona del orificio iluminada** al taparlo y, **llena, el exceso en el canal** y el hilo que cae, con el mismo tono. Cada estado
   es una malla ya hecha y se cambia de una a otra: nada se rehace en el fotograma.
2. **Vaso con porcentajes de diluyente.** Sobre cada columna, las marcas del **5, 10 y 20 %** del volumen de la mezcla (base + endurecedor) con su rótulo, y la
   columna **2 : 1 : 1** para el esmalte (200 → 300 → 400 ml). Las alturas salen de la forma del vaso (`EscalasVaso`); números y posiciones en
   `data/rutina/`. Cada escala va sobre una tira de papel claro (con el líquido oscuro, la tinta negra sobre el cristal no se leería). En **Fácil** el vaso
   nace con la columna de la ficha de cara al alumno y su tira se ilumina (verde al llegar a la marca); en Medio, Difícil y examen, nada.
3. **Coger la pistola.** Bola translúcida en cada mando (azul / verde con algo al alcance, y un pulso corto de vibración), zona de agarre de la pistola de
   **15 cm** que se ve y se resalta, cartel sobre el gancho con la mano que la coge (y «G» sin gafas) que cambia de lado con la elección, y aviso con la otra
   mano (texto y vibración). **Bug encontrado y corregido:** coger la pistola con el mando la volvía a colgar al instante (`core/principal.gd`: cambiar el anclaje
   del rig disparaba «colgar la pistola si hace falta», que no miraba si estaba en la mano). Tests con gestos sintéticos con la mano derecha y con la izquierda
   (`tests/rutina/test_coger_pistola.gd`) y en la escena principal, y que el gancho está al alcance real desde el sitio del alumno en las dos configuraciones.
4. **Rellenar la pistola con un gesto físico.** El vaso ya no pasa solo al depósito: se **vierte a mano** en la boca de la taza (colgada o en la mano; la boca sale de
   la telemetría de la pistola), con el mismo sistema de vertido (inclinar la muñeca; con el ratón, clic, Mayús + rueda para subir la mano y rueda para inclinar;
   Ctrl + rueda gira lo que se lleva). El depósito tiene **nivel visible** con el mismo tono de contraste, anillo y marca de «lleno» (el borde de la boca, que pasa a
   verde). **Solo lo que llega a la taza cuenta** como pintura disponible; **lo que se derrama o no cabe** (600 ml) cuenta como derrame; **lo que queda en el vaso**
   se ve y se anota en el informe (*«te sobraron X ml en el vaso»*). Sin llenarlo, la pistola echa solo aire; llenado de menos, se acaba antes. **«Rellenar»**
   usa el mismo gesto y solo cabe lo que falta. La viscosidad con la que se pinta es la de **lo que hay en el depósito**.
5. **Guía de la rutina** en el cuadro de la mesa (no es una lista de casillas): título y qué hacer del paso en que estás, deducido de lo hecho, sin bloquear ni
   obligar a un orden. Fácil: completa; Medio: solo el título; Difícil y examen: sin guía. Textos en `data/rutina/`.

**Hueco para el colador (paso 6 del PR 3d-3, NO implementado).** Hoy el vertido llega al depósito por un único punto: `ControladorRutina._destino()` devuelve
`DESTINO_DEPOSITO` cuando el pico del recipiente está sobre la boca (`pose_boca_deposito()`, a menos de `tolerancia_vertido_deposito_m`) y `_echar()` suma lo que
cabe en `_deposito` (un `VasoMezcla`). El colador será **un objeto más** de `AgarreObjetos` (como el trapo) que se encaja cuando su sitio queda a menos de 4 cm de
`pose_boca_deposito()` y cuya malla se coloca allí; con él encajado, `_destino()` devolverá `DESTINO_COLADOR` (nuevo) en vez de `DESTINO_DEPOSITO`, y `_echar()` hará
pasar al depósito lo que deje pasar el colador por segundo (capacidad y caudal en `data/rutina/`; lo que rebose se derrama). Para contar lo «sin colar»
(`motas`, camino B) bastará con que `_deposito` guarde, además de los ml de cada componente, cuántos entraron **sin colador** (un campo más en `VasoMezcla` o en un
diccionario aparte), que `estado_mesa()` ya envía a `GestorSesion.registrar_recipientes()` dentro de `"deposito"`. Nada de lo de ahora se tendrá que rehacer.

**En qué se aparta de lo pedido** (para que Fede lo sepa y lo cambie si no le gusta; las decisiones, como preguntas numeradas en el PR):

1. **El líquido es opaco, no translúcido.** La mesa solo admite un objeto con transparencia visible a la vez (apartado 3.7): el vidrio del vaso. Las bolas de las manos
   y la zona de agarre de la pistola sí son «translúcidas», pero **por tramado** (`ALPHA_HASH`), que se dibuja en la pasada opaca, en **un solo multimalla**.
2. **La pistola cuelga con la taza hacia arriba** (giro 0°), no con la boquilla hacia abajo y la taza hacia la pieza (−90°): así la boca del depósito queda arriba y se
   puede verter dentro colgada. El gancho baja a 95 cm de altura (antes 1,15 m) y se acerca al alumno 10 cm del centro del fondo de la mesa del puesto de la pared.
3. **Presupuesto de dibujo** (apartado 3.7: ≤ 18 mallas y ≤ 3.000 triángulos): estaba al límite (15 mallas y 2.943 triángulos). Para caber: se quita el número de
   serie de la copa y la línea «PINTURA» de la etiqueta del bote (que lleva solo el nombre del producto), los rótulos del vaso pasan a una **fuente de segmentos**
   (4–14 triángulos por cifra), el líquido del vaso de recogida va en la malla del propio vaso, la copa y las cajas llevan menos lados y las bolas son esferas de 6 × 3. Las
   etiquetas 3D suben de 8 a 10 (la propuesta no las limita; cada una es una llamada de dibujo en la pasada opaca). `CosteEscena` cuenta ahora los multimallas.
4. **La purga y la prueba de abanico no gastan pintura del depósito** (hoy tampoco: salen de una pistola «virtual» ilimitada mientras la mesa está abierta). Gastarla
   sería más real pero obligaría a llenar el depósito antes de purgar.
5. **Las fichas sin columna** (las bases sin endurecedor y el wash primer, 4 : 1 con el 50 % de diluyente) usan la escala de ml; solo el esmalte (2 : 1 : 1) tiene columna
   propia con diluyente.
6. **Las columnas dan la vuelta entera al vaso** (cinco de 34°): para leer cada una hay que girar el vaso con la muñeca (con el ratón, Ctrl + rueda). En Fácil el vaso
   nace con la de la ficha de cara.

## 3.ª tanda (18 nov 2026): puesto más cerca del centro y vaso medidor en escalera

- **Puesto más cerca del centro de la cabina.** La mesa pasa de 5 a **55 cm de la pared** (`distancia_pared_mesa_m`): el alumno de pie delante queda a 0,7 m de donde
  empieza y el gancho (lo más lejano del puesto), a 1,2 m, dentro del área de las gafas. El gancho ya no va unido a la pared por un brazo (con 55 cm quedaba un voladizo
  de casi 1 m): va sobre un **poste hasta el suelo**. Si aún se sale, se sube ese valor.
- **Vaso medidor con escalera** (foto de un vaso Mafer). Sustituye a las columnas por relación: **una parte fija** (70 ml), la base hasta *n* partes y el endurecedor hasta
  *n* + 1 (la línea del endurecedor de una relación es la de la base de la siguiente), y a la derecha la **regla de diluyente** (cada 5 %, de 5 a 30 %, con número en
  10 y 20 y marcas extra para el 2:1:1 del esmalte y el wash primer). **Es válida** (con la altura calculada desde el volumen sirve para cualquier forma de vaso) y **más fácil
  de aprender** que una columna por relación: se cuenta. El vaso pasa a ser **alto y estrecho** (Ø 5,4 → 7,2 × 24 cm) porque con el de antes las marcas de 5 % quedaban a 2 mm.
  Dibujo del resultado (la propia malla, vista de frente): `docs/capturas/vaso_escalera.png`. En Fácil se ilumina el escalón de la ficha; el vaso ya no nace girado.
