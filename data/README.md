# data/ — fichas de configuración

**Responsabilidad:** todos los valores técnicos de pintura (productos, pistolas,
piezas, criterios de evaluación). **Ningún valor técnico va en el código**: el código
lee estas fichas con `Fichas.producto(id)`, `Fichas.pistola(id)`, etc. (core/).

| Carpeta | Tipo de ficha | Fichas por defecto |
|---|---|---|
| `productos/` | `FichaProducto` | `anclaje_wash_primer`, `imprimacion_epoxi`, `aparejo_2k`, `base_bicapa`, `barniz_2k`, `acabado_poliuretano` (esmalte monocapa): hojas técnicas reales con su fuente en cada valor; `intermedia_perlada` (capa intermedia del tricapa, a partir de la base bicapa) |
| `asistente/` | `FichaAsistente` (core/) | `practica`: los pasos del asistente de la práctica en orden (nombre → dificultad → pieza → pintura → producto → equipo → preparación → resumen), sus títulos y textos, los sistemas que se ofrecen en «Pintura», la preparación de partida («mesa») y lo que dura la pulsación larga para borrar un nombre; `practica_rapida`: los de la práctica rápida (nombre → preparación → resumen; textos de `practica`) (ver `docs/menus.md`, «Asistente de la práctica») |
| `contraste_colores/` | `ConfiguracionContraste` (core/) | `por_defecto`: la regla de contraste de colores (ΔE y relación de luminancias mínimas) y con qué opacidad una capa lleva color |
| `sistemas/` | `SistemaPintado` (capas `CapaSistema`) | `capa_unica` (una sola capa de un fondo o del esmalte: la «monocapa» del asistente), `monocapa` (dos capas: imprimación + esmalte; no se ofrece), `bicapa`, `tricapa`, `aeronautico` (cuatricapa): capas en orden con producto (y `productos_validos`, otros que se pueden elegir para la capa), manos, espesor y por qué va cada una antes |
| `evaluacion_sistemas/` | `CriteriosSistema` | `por_defecto`: pesos de la nota de un sistema (capas / conjunto), lo que resta cada error de orden y de secado y sus causas |
| `secado/` | `ConfiguracionSecado` | `por_defecto`: tiempos que se pueden elegir en «Dejar secar» y la ayuda de cada nivel |
| `editor/` | `ConfiguracionEditorFichas` | `por_defecto`: qué valores se pueden cambiar con el editor de fichas, sus rangos razonables y dónde se guardan los cambios (user://) |
| `pistolas/` | `FichaPistola` | `hvlp_gravedad_1_3` (la de serie, calibrada), `hvlp_gravedad_economica_1_3` |
| `piezas/` | `FichaPieza` | `panel_plano`, `panel_carenado`, `panel_remachado` |
| `evaluacion/` | `CriteriosEvaluacion` | `por_defecto`: **todos** los criterios de la nota en un solo fichero |
| `sesion/` | `ConfiguracionSesion` | `por_defecto` (cuenta atrás, caballete, historial) |
| `calidad/` | `PresetCalidad` | `pc_alta`, `pico_standalone` |
| `cabina/` | `FichaCabina` (booth/) | `por_defecto` (cabina modelada en Blender: medidas, puertas, foso, luminarias, brillo de la luz horneada y de las luminarias, presupuesto; lo usa `tools/blender/crear_cabina.py`) |
| `modelo_pistola/` | `FichaModeloPistola` (gun/) | `por_defecto` (modelo 3D de la pistola: escala, agarre, punta de la boquilla, presupuesto de triángulos; proporciones, texturas horneadas; lo usa `tools/blender/convertir_pistola.py`) |
| `ajustes_pistola/` | `AjustesPistola` (gun/) | `por_defecto` (carrera del gatillo, reguladores, vibración) |
| `ajustes_pintura/` | `AjustesPintura` (paint/) | `por_defecto` (modelo de depósito, descuelgues, aspecto del acabado) |
| `audio/` | `AjustesAudio` (audio/) | `por_defecto` (volúmenes, cómo suena la pistola con el gatillo y el caudal, compresor, extracción) |
| `tutorial/` | `FichaTutorial` (tutorial/) | `por_defecto` (pasos del tutorial, sus umbrales y las guías visuales; ver `docs/tutorial.md`) |
| `controles/` | `ConfiguracionControles` (xr/) | `por_defecto`: qué hace cada botón de los mandos y cada tecla (ver `docs/controles.md`) |
| `colores/` | `PaletaColores` (core/) | `por_defecto`: colores que se pueden elegir en el menú de mano (solo aspecto) |
| `jugador/` | `ConfiguracionJugador` (core/) | `por_defecto`: límites de volumen y estatura y dónde se guardan los ajustes del jugador |
| `dificultad/` | `PerfilDificultad` (core/) | `facil`, `medio`, `dificil`: tolerancias de la nota en cada nivel |
| `ahorro/` | `ParametrosAhorro` (core/) | `por_defecto`: lo que cuesta una práctica real (resumen de ahorro) |
| `legibilidad/` | `ConfiguracionLegibilidad` (ui/estilo/) | `por_defecto`: mínimos de legibilidad de los menús en las gafas (ángulo visual del texto, títulos y botones, aire hasta el borde, distancia del menú de mano); los comprueba `tools/comprobar_menus.sh` |
| `panel_practica/` | `ConfiguracionPanelPractica` (ui/estilo/) | `por_defecto`: tamaño del mapa de calor en directo del panel de la práctica. Dónde va el panel (pared, altura, tamaño) está en `anclaje_paneles/`. `PENDIENTE VALIDAR (Fede)` con las gafas |
| `anclaje_paneles/` | `ConfiguracionAnclajes` (ui/anclaje/) | `por_defecto`: los paneles de menú (portada, menú, práctica, feria y pausa) anclados a una pared de la cabina: pared por defecto, sitio y tamaño de cada uno, imán y radio de acople, qué pasa al cambiar de pantalla, cuándo sale la pausa delante. Todo `PENDIENTE VALIDAR (Fede)` con las gafas |
| `feria/` | `ConfiguracionFeria` (feria/) | `por_defecto`: modo feria (ferias y exposiciones): duraciones (tutorial, reto, gafas quitadas), pieza, producto y nivel del reto, pasos del mini tutorial, consejos por tipo de fallo, umbral de celebración, combinación de botones para salir y textos. Todo `PENDIENTE VALIDAR (Fede)` |
| `rutina/` | `ConfiguracionRutina` (core/tipos/) | `por_defecto`: la mesa de preparación (fase 3d): agarre, sitio de la mesa y de cada objeto, vertido, viscosidad de la mezcla (diluyente, endurecedor, temperatura 15–25 °C), copa de viscosidad (con su cronómetro automático), cartón de pruebas (`carton_pruebas.tres`, una pieza plana), trapo antiestático, manos del ratón y qué niveles llevan ayuda y no restan nota. Todo `PENDIENTE VALIDAR (Fede)` (ver `rutina/README.md` en data/) |
| `portada/` | `ConfiguracionPortada` (portada/) | `por_defecto`: nombre, destinos, tiempos, práctica rápida y calidad de la portada |

Cómo añadir una pieza nueva solo con una ficha: ver `pieces/README.md`.

**Sistemas de pintado (Fase 3).** Cada fichero de `sistemas/` es una lista ordenada de capas
(`CapaSistema`, sub-recursos del mismo fichero): `producto_id`, `manos`, `espesor_seco_objetivo_um` /
`_min_um` / `_max_um`, `peso` (en la nota de las capas) y `motivo_orden`. Los valores de partida son los de
la ficha de cada producto (la fuente va en el comentario de cada capa). Cuánto hay que dejar secar es del
**producto**: su ventana de repintado (`tiempo_oreo_s` entre manos, `tiempo_repintado_min_s` y
`tiempo_repintado_max_s` antes de pintar encima; máximo 0 = sin máximo), con su fuente. No hay esperas
reales: el alumno elige cuánto deja secar con «Dejar secar» (`secado/`) y el tiempo salta de golpe.
`espesor_total_*` = 0 → la suma de las capas. Añadir un sistema = copiar uno y cambiar las capas (el
`id` debe coincidir con el nombre del fichero; `orden` decide el puesto en el menú).

**Cambios desde el simulador (editor de fichas).** Productos, pistolas, sistemas y «Dejar secar» se pueden cambiar
también con el editor del profesor, sin tocar estos ficheros: los cambios se guardan en
`user://fichas/sobrescrituras.json` y `Fichas` los aplica al cargar cada ficha (una copia; data/ queda
igual). Ver `docs/docente/manual-profesor.md`, apartado 7.5. Los tests prueban siempre los valores de
data/ (en los tests las sobrescrituras están apagadas).

**Aplicación y aspecto de cada producto (Fase 2).** Cada ficha de `productos/` lleva además, con su
fuente: manos (`manos_recomendadas`), **oreo** entre manos (`tiempo_oreo_s`: la película húmeda pasa a
seca, húmedo × sólidos, con este tiempo), **viscosidad** en copa Ford 4 (`viscosidad_ford4_s`: menos
viscoso, descuelga antes), **poder cubriente** (`espesor_cubricion_total_um`, `opacidad_maxima`: con menos
espesor se ve el fondo), el **fondo** que deja ver (`capa_anterior_id`: el producto de debajo en el
sistema de pintado, o vacío = aluminio), su aspecto seco (`aspecto_seco`: brillante o mate) y la
**capa fina** (`capa_fina_objetivo_um`, `_min_um`, `_max_um`; 0 = no se aplica en capa fina). Antes las
manos, el oreo y el aspecto iban por tipo de producto en `ajustes_pintura/`.

**Fuente de cada valor de producto y pistola.** Junto a cada valor, en el comentario `;` de la
línea anterior, va la fuente (producto y enlace a la hoja técnica) y la marca `PENDIENTE VALIDAR
(Fede)`. Las marcas comerciales solo aparecen ahí: `nombre` (lo que ve el alumno) es genérico.
Los datos de la hoja técnica que no tienen campo propio (viscosidad, relación de mezcla, oreo
entre manos, distancia, manos de la hoja y la boquilla con la que se calibra) van como
`metadata/…` al final de la ficha del producto.

**Calibración.** `tests/calibracion/` comprueba, con las fichas reales de esta carpeta, que una
mano bien dada (distancia óptima, 50 % de solape, boquilla y presión de la ficha) da el espesor por
mano de la hoja técnica a la **velocidad correcta** que calcula `core/velocidad_correcta.gd` (0,30–0,60
m/s con el equipo de serie), que esa fórmula coincide con lo que deposita el motor de pintura
(`test_velocidad_correcta.gd`), que una boquilla o una presión fuera de rango produce el defecto
esperado, que una práctica bien hecha en nivel Medio saca buena nota y que quien sigue la bola guía
saca 7 o más en Fácil y en Medio (`test_practicas_guiadas.gd`).
Si cambias un valor y ese test falla, el mensaje dice cuál ya no cuadra. Cuánto da cada producto:
`docs/docente/valores-pendientes-validar.md`.

Los criterios de evaluación (`evaluacion/por_defecto.tres`) llevan los rangos de técnica, los
umbrales de defectos, los 5 pesos principales de la nota, el reparto de la técnica, lo que resta
cada defecto, el tope por zona crítica, los niveles y las recomendaciones. El peso de cada zona
de la pieza y si es crítica van en la ficha de la pieza (`piezas/`). Explicación completa en
`docs/evaluacion.md`.

El nombre del fichero (sin `.tres`) es el identificador y debe coincidir con su campo `id`.

## Cómo editar los valores (Fede)

Son ficheros de texto: se abren con cualquier editor (TextEdit, VS Code…). Cada valor
está en una línea `nombre = valor`, con el punto como separador decimal (`0.15`, no `0,15`).
Las líneas que empiezan por `;` son comentarios.

**Importante:** si se guarda una ficha desde el editor de Godot, Godot borra los
comentarios `;` (y con ellos las marcas "PENDIENTE VALIDAR"). Por eso mejor editarlas
con un editor de texto. Después, `tools/check.sh` comprueba que siguen siendo coherentes.

Los presets de `calidad/` no son valores de pintura sino de rendimiento (sombras, MSAA,
foveado, frecuencia, resolución máxima del mapa de pintura); se ajustarán al probar con
las gafas (`docs/pruebas-pendientes-gafas.md`).

## Valores pendientes de validar por Fede

Los de CLAUDE.md, y otros que el modelo necesita y que se han puesto provisionalmente
(marcados "no viene de CLAUDE.md" en la ficha).

| Ficha | Campo | Valor | Origen |
|---|---|---|---|
| los 6 productos | espesor seco objetivo (mín–máx) · manos · sólidos · boquillas · presión · €/l · COV | ver `docs/docente/valores-pendientes-validar.md` (sección 1) | hoja técnica (9 nov 2026) |
| imprimacion_epoxi | espesor seco objetivo / mín / máx | 20 / 15 / 23 µm | CLAUDE.md + hoja técnica |
| acabado_poliuretano | espesor seco objetivo / mín / máx | 60 / 51 / 76 µm | CLAUDE.md + hoja técnica |
| hvlp_gravedad_1_3 | tipo / boquilla | HVLP de gravedad / 1,3 mm | CLAUDE.md |
| hvlp_gravedad_1_3 | caudal máximo | 135 ml/min | provisional (calibrado a 10–15 cm) |
| hvlp_gravedad_1_3 | anchura de abanico | 18 cm a 15 cm | provisional (calibrado) |
| hvlp_gravedad_economica_1_3 | caudal / abanico / eficiencia | 115 ml/min / 17 cm a 15 cm / 60 % | JAT-500 + provisional (caudal recalibrado a 10–15 cm) |
| hvlp_gravedad_1_3 | alto/ancho de la elipse | 0,25 | provisional |
| hvlp_gravedad_1_3 | sigma de la gaussiana (fracción del semieje) | 0,4 | provisional |
| hvlp_gravedad_1_3 | eficiencia de transferencia base | 65 % | provisional |
| evaluacion/por_defecto | distancia óptima / aceptable | 10–15 cm / 8–20 cm | libro de pintura (ud. 3, pp. 91–92; ud. 13, p. 379) |
| evaluacion/por_defecto | anchura de la ventana de velocidad óptima (sin nivel) | ± 30 % de la velocidad correcta (calculada con el equipo; con el de serie, 0,3–0,6 m/s) | provisional |
| dificultad/* | anchura de la ventana de velocidad / tolerancia de espesor / uniformidad | ± 45, 30, 20 % / × 2, 1,5, 1 / × 0,4, 0,7, 1 (Fácil, Medio, Difícil) | provisional |
| sesion/por_defecto | nivel con el que empieza el menú / nivel del tutorial | Fácil / Fácil | provisional |
| evaluacion/por_defecto | solape objetivo / tolerancia | 50 % / ±15 % | CLAUDE.md / provisional |
| evaluacion/por_defecto | ángulo máximo respecto a la normal | ±10° | CLAUDE.md |
| evaluacion/por_defecto | descuelgue | película húmeda de una mano > 2 × su húmeda objetivo, en vertical (más en superficies tumbadas, menos con productos poco viscosos: `ajustes_pintura/`) | CLAUDE.md + Fase 2 |
| evaluacion/por_defecto | piel de naranja | la mitad de la pintura a más de 25 cm, a más de 1,5 × la velocidad correcta o con presión bajo el mínimo del producto | provisional (Fase 2) |
| evaluacion/por_defecto | pulverizado seco | la mitad de la película llegó seca | provisional (Fase 2) |
| evaluacion/por_defecto | eficiencia que puntúa entera | 65 % de la de la pistola (≈ 42 %) | provisional (Fase 2) |
| productos (los 6) | oreo · viscosidad · cubrición · capa anterior · capa fina | ver `docs/docente/valores-pendientes-validar.md` (sección 8) | hoja técnica + estimado (Fase 2) |
| ajustes_pintura/por_defecto | viscosidad de referencia / exponentes de viscosidad y pendiente / forma de la curva de cubrición | 18 s Ford 4 / 0,5 / 0,5 / 2 | provisional (Fase 2) |
| evaluacion/por_defecto | "falta de cubrición" | seco < 10 % del objetivo | provisional |
| evaluacion/por_defecto | pesos de la nota (espesor, uniformidad, técnica, eficiencia, defectos) | 30 / 15 / 35 / 10 / 10 % (antes 35 / 20 / 25 / 10 / 10) | provisional |
| piezas (las tres) | peso de cada zona: general / bordes / nervio / remaches | 1 / 1,5 / 1,5 / 2 | provisional |
| piezas (las tres) | anchura de la zona "bordes" | 3 cm (2,5 cm arriba y abajo en el panel remachado) | provisional |
| piezas (las tres) | consejos de cada zona (texto para el alumno) | ver fichas | provisional |
| piezas (las tres) | altura de trabajo del centro de la pieza | 1,2 m | provisional |
| sesion/por_defecto | cuenta atrás / espera máx. evaluación / alternancia acabado–espesor | 3 s / 15 s / 4 s | provisional |
| sesion/por_defecto | rango de altura del caballete | 0,8–1,7 m (pasos de 5 cm) | provisional |
| evaluacion/por_defecto | uniformidad 0 cuando desviación / media llega a | 0,5 | provisional |
| evaluacion/por_defecto | reparto de la técnica (distancia, velocidad, ángulo, solape, gatillo) | 30 / 25 / 15 / 20 / 10 % | provisional |
| evaluacion/por_defecto | crédito por distancia aceptable (no óptima) | 50 % | provisional |
| evaluacion/por_defecto | longitud mínima de una pasada | 15 cm | provisional |
| evaluacion/por_defecto | área mínima de un defecto | 2 cm² | provisional |
| evaluacion/por_defecto | penalización (descuelgue, exceso, falta, sin cubrir, piel de naranja, pulverizado seco) | 0,5 / 0,2 / 0,2 / 0,4 / 0,15 / 0,25 | provisional |
| evaluacion/por_defecto | parada que se señala como causa | 0,5 s | provisional |
| evaluacion/por_defecto | pasadas sobre la misma zona = solape excesivo | 3 | provisional |
| evaluacion/por_defecto | tope si una zona crítica queda sin cubrir | > 5 % → nota máx. 4,5 | provisional |
| evaluacion/por_defecto | niveles apto / bien / excelente | 5 / 7 / 9 | provisional |
| calidad/pc_alta, pico_standalone | lado máximo del mapa de espesor | 2048 / 512 texels | provisional (gafas) |
| tutorial/por_defecto | paso 1: tiempo seguido a distancia óptima / temblor que no reinicia | 3 s / 0,3 s | provisional |
| tutorial/por_defecto | paso 2: pasadas buenas seguidas / recorrido mínimo | 2 / 80 % del ancho | provisional |
| tutorial/por_defecto | paso 2: variación de velocidad / desviación de la recta / inclinación | 25 % / 3 cm / 10° | provisional |
| tutorial/por_defecto | paso 3: solapes buenos seguidos (con el 50 % del solape y la tolerancia del nivel Fácil) | 2 | provisional |
| tutorial/por_defecto | paso 4: nota mínima / % en tolerancia (0 = no se mira) / % sin cubrir | 5 / 0 / ≤ 10 % | provisional |
| tutorial/por_defecto | línea guía fuera de la chapa / primera pasada | 8 cm / apuntando al borde de arriba | provisional |
| tutorial/por_defecto | paso 5 «Bordes primero»: franja de borde / tramos / contorno antes del plano / tiempo que cuenta como empezar el plano | 4 cm / 5 cm / 85 % / 1 s | provisional (Fase 3) |
| tutorial/por_defecto | paso 5: nota mínima / % sin cubrir / % de bordes sin cubrir | 5 / ≤ 10 % / ≤ 5 % | provisional (Fase 3) |
| sistemas (los 4) | capas, manos, espesor y tolerancia, por qué va cada capa antes | ver `docs/docente/valores-pendientes-validar.md` (sección 9) | hojas técnicas de cada producto + estimado (Fase 3) |
| productos (los 7) | ventana de repintado: mínimo antes de pintar encima y máximo (epoxi 5–48 h, aparejo 2–24 h; los demás sin máximo) | ver sección 9.2 | hojas técnicas (Fase 3) |
| secado/por_defecto | tiempos de «Dejar secar» / ayuda por nivel | 5 min … 7 días / Fácil ventana, Medio hoja técnica, Difícil y examen nada | provisional (Fase 3) |
| productos/intermedia_perlada | todo (a partir de la base bicapa): 15 µm (12–18) en 2 manos, opacidad 35 % | ver sección 9 | estimado (Fase 3) |
| evaluacion_sistemas/por_defecto | pesos capas / conjunto; dentro del conjunto, tolerancia / uniformidad | 70 / 30 %; 70 / 30 % | provisional (Fase 3) |
| evaluacion_sistemas/por_defecto | puntos por error: orden / secado entre capas / secado entre manos / capa sin aplicar / manos de menos; causas | 1,5 / 1 / 0,5 / 2 / 0 | provisional (Fase 3) |
| rutina/por_defecto | agarre (coger / soltar / radio), vertido (inclinación llena / vacía / rango / caudal), coeficientes de la viscosidad (diluyente / endurecedor / temperatura), temperatura del taller, copa (inmersión / error de una buena medida), mesa y manos del ratón | 0,7 / 0,3 / 8 cm; 50° / 110° / 40° / 30 ml/s; 2 / 0,5 / 0,025 por °C; 15–25 °C; 70 % / 0,5 s | provisional (rutina de preparación, fase 3d) |
| productos/* | relación de mezcla, diluyente recomendado y su rango, tolerancia del endurecedor y rango de viscosidad en copa Ford 4 | ver `docs/docente/valores-pendientes-validar.md` (sección 11) | hoja técnica + estimado (fase 3d) |
| ajustes_pintura/por_defecto | piel de naranja por viscosidad alta: exponente / exceso con el que toda la pintura cuenta como mala | 1,0 / 30 % | provisional (fase 3d) |
| feria/por_defecto | duraciones: tutorial / reto / gafas quitadas / sin elegir mano / nota a la vista | 45 / 90 / 5 / 30 / 60 s | provisional (modo feria) |
| feria/por_defecto | pieza / producto / nivel del reto | panel_plano / acabado_poliuretano (esmalte monocapa) / facil | provisional (modo feria) |
| feria/por_defecto | pasos del mini tutorial (apuntar, distancia en verde, gatillo, velocidad en verde) y sus tiempos | 1 s / 2 s / 1 s / 2 s seguidos (máx. 12 / 15 / 12 / 15 s) | provisional (modo feria) |
| feria/por_defecto | nota mínima para celebrar la mejor del día / consejos que se enseñan / nota por debajo de la cual «casi no ha pintado» | 40 / 3 / 5 (de 100) | provisional (modo feria) |
| feria/por_defecto | combinación para salir (y para entrar desde la portada) / tiempo | grips izq. + der. + botón de menú izq. / tecla F9 en el PC / 5 s | provisional (modo feria) |
| dificultad/* | cuánto restan los errores de orden y de secado | Fácil 0 (solo avisa) / Medio 0,5 / Difícil 1 | provisional (Fase 3) |
| editor/por_defecto | rangos razonables de cada campo editable | ver el fichero | provisional (Fase 3) |

Además, `ajustes_pistola/por_defecto.tres` (carrera de solo aire del gatillo, reguladores de
caudal y abanico, vibración) y `ajustes_pintura/por_defecto.tres` (modelo de depósito,
descuelgues y aspecto del acabado) llevan sus propias marcas `PENDIENTE VALIDAR (Fede)`,
explicadas en cada línea del fichero. `audio/por_defecto.tres` lleva los volúmenes del sonido
(de comodidad, para ajustar con las gafas) y unas pocas marcas `PENDIENTE VALIDAR (Fede)` sobre
cómo suena la pistola real (tramo de solo aire del gatillo, golpe de la aguja, compresor).
