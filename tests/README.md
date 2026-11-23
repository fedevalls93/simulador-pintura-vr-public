# tests/ — tests automatizados

**Responsabilidad:** comprobar en headless (sin ventana ni gafas) la lógica de pintura,
evaluación, informes y la coherencia de las fichas de `data/`.

- Framework: **GUT 9.7.1** con **Godot 4.7.2** (se instala en `addons/gut/` con
  `tools/instalar_dependencias.sh`).
- Cada fichero se llama `test_*.gd` y empieza por `extends GutTest`.
- Cada función de test se llama `test_*`.
- Se ejecutan todos con `tools/check.sh`.

Tests actuales:

| Fichero | Qué comprueba |
|---|---|
| `test_esqueleto.gd` | Que GUT funciona y la configuración básica del proyecto (OpenXR, renderers). |
| `test_escena_principal.gd` | **La escena principal en escritorio, de principio a fin**: módulos colocados en la cabina, pistola delante de la pieza, el clic sobre el menú no dispara la pistola, y una práctica completa (menús → pintar moviendo el ratón → terminar → evaluación → mapa de espesor sobre la pieza → informe JSON + CSV + PNG). |
| `test_event_bus.gd` | Que `EventBus` está registrado y declara todas las señales acordadas. |
| `test_fichas_por_defecto.gd` | Que todas las fichas de `data/` cargan y son coherentes. |
| `test_tipos.gd` | Cálculos y serialización a JSON de los tipos de `core/tipos/`. |
| `test_zonas_evaluacion.gd` | Zonas de evaluación: puntos UV, máscaras, validación y uso desde la ficha. |
| `test_generadores_piezas.gd` | Piezas generadas: medidas, UV sin solapes y con densidad de texel uniforme, triángulos bien orientados, remaches y bordes dentro de sus zonas, y cantos pintables en la superficie 0 (franja en UV con su área real y su redondeo). |
| `test_puesto_pieza.gd` | Caballete: altura, cambio de pieza, mapa de calor y zonas críticas como ayuda. |
| `test_gestor_sesion.gd` | Flujo de la práctica (cuenta atrás, pintar, evaluar, repetir, cancelar) e historial. |
| `test_panel_menu_3d.gd` | Paneles 3D: cálculo del rayo y clic simulado que llega a los botones. |
| `test_flujo_menus.gd` | Recorre los menús reales de principio a fin (asistente de la práctica → Antes de pintar → resultados → repetir). |
| `ui/test_asistente_practica.gd` | Asistente de la práctica: orden de los pasos (data/asistente/), Siguiente apagado hasta elegir, sin Atrás en el paso 1, salir con doble confirmación, lo elegido se conserva atrás y adelante y se recuerda entre sesiones, lista de nombres alfabética, pulsación larga y borrado (solo de la lista / todos sus datos / cancelar), colores apagados por contraste, productos por capas (1–4) y lo que entrega Empezar. `ui/conductor_asistente.gd` lo rellena para los tests que no prueban el asistente. |
| `eleccion/test_contraste_colores.gd` | Regla de contraste: ΔE y luminancia, colores apagados con su motivo, y para cada pieza, cada color de pieza posible y cada sistema hay un color con contraste; con cualquier color debajo, siempre queda uno elegible en cada capa. |
| `eleccion/test_eleccion_practica.gd` | `EleccionPractica`: valores de partida, productos por capas (1–4), coherencia tras cada cambio, recordar y preseleccionar, y que `aplicar()` entrega a GestorSesion y a la pistola exactamente lo elegido. |
| `jugadores/test_lista_jugadores.gd` | Lista de nombres (orden alfabético, guardar, primera vez con el historial) y borrado «solo de la lista» (los datos se quedan) o «todos sus datos» (historial, informes, repeticiones y tutorial). |
| `piezas/test_piezas_sistemas.gd` | Tabla pieza → pintura del asistente (sistemas y productos de una capa por pieza) y espesor coherente de todo lo que admite cada pieza. |
| `test_monitor_y_recomendaciones.gd` | Indicadores en directo, recomendaciones y formato de números en español. |
| `test_calidad.gd` | Presets de calidad, elección por plataforma, autoload `Calidad`, monitor de rendimiento (también su línea de logcat con fase y errores), recortes del preset de las Pico y ajustes de OpenXR de `project.godot` que necesita la Pico 4 (`target_api_version="1.0.0"`, foveado sin ojos, sin imágenes submuestreadas, `hand_tracking`): falla si alguno se quita. |
| `test_vistas_gafas.gd` | En la escena principal ningún SubViewport se dibuja con la vista de las gafas (multivista). |
| `rendimiento/test_tirones_telemetria.gd` | Tirones (docs/rendimiento.md, *Práctica larga*): cada receptor de la telemetría medido y nombrado en la línea del tirón, grabación por bloques (sin copias), registro de la evaluación sin un objeto por muestra, análisis de pasadas en otro hilo, zonas críticas preparadas al montar la pieza, letras precalentadas y resultados construidos por partes. |
| `rendimiento/medicion_practica_larga.gd` | Medición (no la ejecuta check.sh): práctica simulada larga con la escena principal; tiempo de cada receptor de las señales que más trabajan y tirones. |
| `xr/test_filtro_mandos_android.gd` | Error del botón 734: los botones de gamepad se quitan de las acciones de Godot y la portada no los cuenta. |
| `piezas/test_pieza_en_segundo_plano.gd` | La pieza elegida se genera en otro hilo, avisa con `preparacion_pintura` y, si se empieza a pintar antes, se espera. |
| `evaluacion/test_dificultad_chorreras_solape.gd` | Niveles de dificultad (tolerancias, nota e informe), chorreras (restan por número y largo, con tope y causa; también pintando de verdad con el motor de CPU) y solape (márgenes por encima y por debajo, un repaso cruzado no rompe la serie). |
| `ui/test_equipo_y_colores.gd` | Preparación del equipo: boquillas (caudal y descuelgue), presión con el rango del producto, abanico y colores, con los mismos valores que el menú de mano. |
| `ui/test_legibilidad_menus.gd` | Legibilidad de TODOS los menús con la distancia real de cada panel a los ojos: texto ≥ 1°, títulos ≥ 1,5°, botones ≥ 2,5°, 5 % de aire hasta el borde y nada cortado (`data/legibilidad/`). Comprueba también que el comprobador detecta un texto pequeño, un botón bajo y un texto pegado al borde. |
| `ui/test_puntero_paneles.gd` | El rayo oblicuo al centro de cada botón de cada menú (con los paneles flotantes a la resolución de las Pico) aprieta ese botón y no otro; el botón de menú y Atrás cierran la pausa sin apuntar. |
| `ui/test_pausa_gafas_puntero.gd` | La pausa que se abre al quitarse las gafas (OpenXR simulado): al volver y al recentrar está delante de los ojos de ahora y el rayo acierta en cada botón. |
| `ui/test_navegacion_menus.gd` | Navegación común de los menús, con el tamaño de panel de las Pico: todos tienen Atrás (menos la portada), ningún control se sale de su panel, cada lista responde al joystick izquierdo y al derecho, Atrás/Aceptar por mando (A/B) y teclado (Esc/Intro), y el mapeo se espeja con la mano izquierda. Usa `ui/recorrido_menus.gd` (pone cada menú a la vista) y `ui/encaje_menus.gd` (comprueba que cabe), lo mismo que `tools/comprobar_menus.sh`. |
| `rutina/test_*.gd` | **Rutina de preparación** (fase 3d, `rutina/`): la ficha de `data/rutina/` y los campos de mezcla de los productos, vertido (ángulo y tiempo → ml), mezcla → viscosidad (ley de dilución, endurecedor, temperatura), agarre (umbrales, histéresis, vuelta al sitio), copa de viscosidad (llenado, chorro, cronómetro, medida válida o no), la mesa con gestos sintéticos y con el adaptador del ratón (mismo vaso con los dos), el depósito de la pistola (se vacía, solo aire, rellenar, colgada), consecuencias en pintura e informe (descuelgue y piel de naranja proporcionales, causas con el vocabulario del libro, Fácil sin descuento, examen siempre resta, endurecedor solo aviso, sin pintura), el flujo de la sesión (cuándo se pide y se ve la mesa, se oculta al empezar la cuenta atrás, temperatura 15–25 °C, «Rellenar», repetir) y la escena principal sin gafas. |
| `feria/test_feria_sin_rutina.gd` | El modo feria sigue arrancando como antes de la rutina: no la pide, sin mesa, depósito sin límite, viscosidad de la ficha. |
| `feria/test_*.gd` | **Modo feria** (`feria/`): flujo completo espera → tutorial → reto → resultado → siguiente persona, reinicio al quitarse las gafas, contador y mejor nota del día, salida solo con la combinación, el modo se mantiene al reiniciar, nada se guarda, ningún botón lleva a menús, arranque y panel del profesor, y legibilidad de sus pantallas. |
| `ui/test_cobertura_ahorro_espectador.gd` | Panel de cobertura en directo (solo aprendizaje, en otro hilo, no en cada frame), resumen de ahorro y vista de espectador (solo PC, frecuencia, suavizado, cámaras). |
| `rendimiento/test_registro_errores.gd` | Registro de errores: cuenta los distintos, avisa una vez de los repetidos, los calla (solo si el preset lo pide), muestreo cada 30 s, desde varios hilos. |
| `calibracion/test_calibracion_productos.gd` | **Calibración con las fichas reales de `data/`** (no las fabrica): fichas de los 6 productos y 2 pistolas completas, con fuente y sin marcas; una mano bien dada da el espesor por mano de la hoja técnica a 0,30–0,60 m/s; boquilla de 1,7 mm o 1 bar descuelgan y 3,5 bar da menos espesor; y una práctica bien hecha en nivel Medio saca buena nota. Tarda unos 2,5 min (motor de CPU). Si falla tras cambiar un valor, el mensaje dice cuál ya no cuadra (ver `docs/docente/valores-pendientes-validar.md`). `banco_calibracion.gd` es el banco que pinta las manos. |
| `calibracion/test_velocidad_correcta.gd` | **La velocidad correcta frente al motor de pintura**: pinta con el motor de CPU a la velocidad que calcula `core/velocidad_correcta.gd` y comprueba que sale el espesor por mano, para cada producto y pistola de `data/`, con otra boquilla, pomos, presión, distancia y solape; y que el reparto del abanico suma lo que sale de la boquilla × la eficiencia. |
| `calibracion/test_practicas_guiadas.gd` | **Prácticas simuladas** (motor de CPU, fichas reales) que siguen la bola guía y la línea del tutorial, y de un principiante decente que no las sigue: la guía saca 7 o más en Fácil y en Medio, el principiante un 5–6 en Fácil, y los niveles quedan ordenados. |
| `test_velocidad_equipo.gd` | `GestorSesion` recalcula la velocidad correcta al momento al cambiar boquilla, pomos, presión o producto (por `EventBus`) y los criterios de la práctica la llevan; el tutorial se evalúa siempre en Fácil y el menú empieza en Fácil. |
| `test_cartel.gd` | El cartel de titulaciones de la pared izquierda: texto de `data/`, una sola malla sin sombreado ni transparencia, legible a 3 m, contraste, sin tapar la puerta ni los mandos. |
| `test_colocacion_cabina.gd` | Colocación de la cabina con todo montado: menús 0,8 m más atrás, nada se solapa (menús, cartel, puesto, puerta, mandos, pieza), el puesto al alcance de cada mano con la pistola en las dos, zona de juego, cartel en feria. |
| `test_cabina.gd` | Cabina: medidas, preparación para el horneado, reflejos, puntos de pieza/alumno y calidad (en las Pico, luz simple, sin sonda y materiales por vértice). |
| `test_teclado_sistema.gd` | Ningún campo de texto abre el teclado del sistema (en las Pico tapaba la escena): `ComponentesUI.campo_texto()`, el panel 3D y una revisión de todo el código y las escenas. |
| `rendimiento/test_coste_escena_pico.gd` | Presupuesto de dibujo del menú con el preset de las Pico (una luz, sin sombras, sin sonda, sin decals ni partículas, mallas y triángulos acotados), que el PC sigue con la iluminación completa y, de la mesa de preparación (fase 3d): ≤ 18 mallas y ≤ 3.000 triángulos más, pocos materiales sin sombreado, ninguna luz ni partícula nueva y **0 pintando**. |
| `test_rampa_gatillo.gd` | La rampa que convierte el clic en gatillo analógico (xr/). |
| `test_calculador_velocidad.gd` | El cálculo de la velocidad de la boquilla y su suavizado (gun/). |
| `test_grabacion_telemetria.gd` | La grabación de la telemetría de una sesión y su CSV (gun/). |
| `test_calculos_pistola.gd` | Caudal, abanico, ángulo, vibración, reguladores y gatillo del mando (gun/, xr/). |
| `test_pistola.gd` | La escena de la pistola: telemetría por EventBus, gatillo, reguladores, rayo y grabación por sesión. |
| `test_rig_escritorio.gd` | El rig sin gafas: modo escritorio, clic con rampa, teclas y rueda. |
| `paint/test_modelo_pulverizacion.gd` | Modelo de depósito con valores conocidos: tasa en el centro, simetría, integral = eficiencia, coseno, 1/z², subpasos. |
| `paint/test_mapa_geometria.gd` | Horneado de la malla en espacio UV: posiciones, normales, áreas, relleno. |
| `paint/test_horneado_pieza.gd` | Horneado en otro hilo igual que el normal, caché (misma pieza = no se repite), horneado al montar la pieza y al moverla, aviso a la cuenta atrás, y mapa asíncrono igual que el síncrono. |
| `paint/test_superficie_pintable.gd` | Pieza completa (motor de CPU): 1 s parado a 15 cm, pasada a 0,45 m/s, overspray, reinicio, guardar/cargar, datos para evaluation/, descuelgues, bus de eventos. |
| `paint/test_cantos.gd` | **Cantos**: una pasada a 45° del canto (pistola en la bisectriz) deja en el canto, su arista y la cara de al lado al menos `fraccion_minima_canto_45` (data/) de la misma pasada de frente, en una chapa de 1,6 mm y en una caja; sin cargar de más; la pasada de frente da lo de siempre; y el factor de arista no depende de la resolución del mapa. |
| `paint/test_motor_gpu.gd` | El motor de GPU da lo mismo que el de CPU. Necesita GPU: en headless queda pendiente (ver `paint/README.md`). |
| `evaluacion/test_evaluacion_espesor.gd` | Métricas de espesor por zona con un mapa de manchas conocidas. |
| `evaluacion/test_evaluacion_tecnica.gd` | Distancia, velocidad, ángulo, pasadas, solape y gatillo con telemetría fabricada. |
| `evaluacion/test_evaluacion_defectos.gd` | Que cada defecto fabricado se detecta, en su zona y con la causa correcta. |
| `evaluacion/test_cantos_evaluacion.gd` | **Cantos en la evaluación**: distancia al borde, muestras que apuntan a un canto, la franja del canto cuenta en la zona de al lado (no en «resto»), 45° en un canto es ángulo correcto, y una pieza pintada de verdad (motor de CPU) con una pasada a 45° por canto no tiene nada sin cubrir en las aristas (solo de frente, sí). |
| `evaluacion/test_evaluacion_nota.gd` | Nota ponderada, niveles, tope por borde sin cubrir y recomendaciones. |
| `evaluacion/test_evaluacion_informe.gd` | Informe JSON + CSV + PNG, histórico de intentos y colores del mapa de calor. |
| `tutorial/test_tutorial_comprobadores.gd` | Tutorial con telemetría fabricada: detección de pasadas en directo (igual que la evaluación, con ventana acotada) y cuándo se supera cada paso y qué se le dice al alumno. |
| `tutorial/test_tutorial_planificador.gd` | Dónde va la línea de la siguiente pasada, y que una pasada sobre ella da el solape objetivo en la evaluación. |
| `tutorial/test_tutorial_fichas.gd` | La ficha `data/tutorial/por_defecto.tres`: carga, pasos en orden, piezas y criterios existentes, marcas `PENDIENTE VALIDAR` y validación. |
| `tutorial/test_tutorial_progreso.gd` | El progreso de cada alumno en JSON. |
| `tutorial/test_tutorial_flujo.gd` | El tutorial con los menús reales: entrar desde el menú principal, superar un paso en directo, resultados, siguiente paso, pieza entera con la nota, salir, y guías nunca en examen. |
| `tutorial/test_tutorial_escena.gd` | El tutorial en la escena principal: línea pegada a la pieza, anillo de distancia, bola de ritmo, dos pasadas con el ratón que superan el paso 2 con la evaluación real, y sin guías en examen. |
| `evaluacion/test_evaluacion_registro.gd` | `RegistroSesion` con `EventBus`: acumula la práctica, evalúa sola al llegar el mapa de paint/ (`mapa_espesor_listo`) y anota dónde guardó el informe. |
| `audio/test_generador_sonidos.gd` | Sonidos generados por código: formato, bucles sin costura, nivel sin saturar y carácter de cada uno medido con números (aire más agudo que la pintura, compresor a 25 Hz…). |
| `audio/test_modelo_sonido_pistola.gd` | Volumen y tono del aire y de la pintura según gatillo y caudal: tramo de solo aire, suavizado, golpe de la aguja. |
| `audio/test_ciclo_compresor.gd` | Compresor de calderín: arranca al vaciarse por el aire de la pistola, para al llenarlo, sin arrancar ni parar en seco. |
| `audio/test_ajustes_audio.gd` | Que `data/audio/por_defecto.tres` carga y es coherente (también con el umbral de pintura de la pistola). |
| `audio/test_audio_cabina.gd` | `AudioCabina` con el EventBus: buses y volúmenes, sonido 3D en la boquilla, capas según el gatillo, caudal de la ficha, ambiente, clics de los botones (no los de otras ventanas) y generación en otro hilo. |
| `audio/test_audio_escena_principal.gd` | El sonido en la escena principal: sigue a la boquilla de la pistola real, suena al apretar el gatillo con el ratón y los botones del menú 3D hacen clic. |
| `audio/test_demo_audio.gd` | La demo de audio (`audio/demo/`) arranca y suena con el deslizador del gatillo. |

`paint/ayudas_pintura.gd` no es un test: son utilidades compartidas por los de paint/.
`rendimiento/medicion_tirones_pintura.gd` tampoco es un test (no empieza por `test_`): mide
con el contador de tirones el recorrido elegir pieza → Empezar → pintar → nota (ver
`docs/rendimiento.md`).
`rendimiento/medicion_escena_pico.gd` tampoco: mide llamadas de dibujo, triángulos y tiempo de
GPU del menú con el preset de las Pico y el renderizador Mobile (necesita Vulkan; comando
dentro del fichero; cifras en `docs/rendimiento.md`).
`capturas/` tampoco son tests: es el guion de `tools/capturas.sh` que renderiza las capturas
de `docs/capturas/` con la escena principal (necesita pantalla y GPU o Vulkan por software).
`tutorial/fabrica_tutorial.gd` tampoco: fabrica los pasos y la telemetría de los tests del tutorial.
`evaluacion/fabrica_sesiones.gd` no es un test: fabrica las fichas, mapas y telemetría
sintéticos que usan los tests de evaluación.

GUT hace fallar un test si aparece un error (`push_error`) o un aviso del motor que el
test no espera; los avisos esperados se declaran con `assert_engine_error` / `assert_push_error`.
