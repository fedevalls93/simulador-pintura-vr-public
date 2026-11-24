# core/ — arranque, sesión y contratos compartidos

**Responsabilidad:** arrancar el simulador, orquestar la sesión de práctica y definir
los contratos que comparten todos los módulos. Es el único módulo del que dependen
los demás.

## Contenido actual

| Fichero | Qué es |
|---|---|
| `event_bus.gd` | Autoload `EventBus`: las señales con las que se hablan los módulos. |
| `tipos/telemetria_pistola.gd` | `TelemetriaPistola`: estado de la pistola en un instante (también el eje y las medidas del abanico y los reguladores). |
| `tipos/mapa_espesor.gd` | `MapaEspesor`: el mapa de espesor de la pieza, la única fuente de verdad (lo produce paint/ y lo usa evaluation/). |
| `tipos/ficha_producto.gd` | `FichaProducto`: producto de pintura (sólidos, espesores). |
| `tipos/ficha_pistola.gd` | `FichaPistola`: pistola y su abanico. |
| `tipos/ficha_pieza.gd` | `FichaPieza`: pieza a pintar y su especificación. |
| `tipos/criterios_evaluacion.gd` | `CriteriosEvaluacion`: todo lo que decide la nota (técnica, defectos, pesos, niveles, informes), en un solo fichero de `data/evaluacion/`. |
| `tipos/zona_evaluacion.gd` | `ZonaEvaluacion`: zona de una pieza (bordes, remaches…) en UV, con peso. |
| `tipos/configuracion_sesion.gd` | `ConfiguracionSesion`: cuenta atrás, rango del caballete, historial. |
| `gestor_sesion.gd` | Autoload `GestorSesion`: flujo de la práctica e historial de intentos. Lo que entrega el asistente de la práctica: `seleccionar_sistema(id, productos)` (el producto elegido para cada capa: `SistemaPintado.con_productos`), `establecer_colores_capas(colores)` (un color por capa), `seleccionar_pistola(id)` / `pistola_id()`. También sabe el equipo de la pistola (boquilla, pomos y presión, por `EventBus`) y mantiene al día la velocidad de pasada correcta (`velocidad_correcta_m_s()`, señal `velocidad_correcta_cambiada`), que pone en los criterios de la práctica. |
| `rutina_previa.gd` | `RutinaPrevia`: la rutina previa a pintar (leer la ficha → boquilla → viscosidad → presión → abanico → mano y color) con lo que dice la ficha del producto: `estado_*()` (BIEN si cumple `boquillas_adecuadas_mm`, el rango de presión o la viscosidad de la ficha; AVISO si no; INFO si no hay nada que comparar) y `avisos()`. Define también los pasos de «hecho» (`HECHOS`: limpiar la pistola, drenar el filtro de aire) que `GestorSesion.marcar_hecho()` / `esta_hecho()` guardan: no cuentan para la nota; «limpiar la pistola» se vuelve a pedir con cada capa y «drenar el filtro», con cada sesión. Lo enseña `ui/menu/pantalla_equipo.gd`. |
| `ayuda_oreo.gd` | `AyudaOreo`: ayuda de oreo del modo aprendizaje. Con la mano anterior terminada (pasa `separacion_manos_s` de `AjustesPintura` sin salir pintura) y aún húmeda (menos que el `tiempo_oreo_s` del producto desde la última pintura, contando lo que se salta con «Dejar secar»), `texto()` dice «Mano húmeda: espera 10 min antes de repasar». `GestorSesion.aviso_oreo()` la da solo pintando y en aprendizaje. |
| `velocidad_correcta.gd` | `VelocidadCorrecta`: velocidad de pasada que deposita el espesor seco objetivo del producto por mano con un equipo dado, calculada con las fórmulas de `paint/` y `gun/` (no es un valor fijo). La usan la bola guía, la ventana de velocidad de la nota, los textos y el informe. |
| `tipos/equipo_pulverizacion.gd` | `EquipoPulverizacion`: boquilla, pomo de caudal, pomo de abanico y presión de aire con los que se pinta. |
| `tipos/resultado_evaluacion.gd` | `ResultadoEvaluacion`: nota, métricas y defectos de una práctica. |
| `tipos/preset_calidad.gd` | `PresetCalidad`: preset de calidad gráfica de una plataforma. |
| `fichas.gd` | `Fichas`: carga las fichas de `data/` por identificador. |
| `calidad/calidad.gd` | Autoload `Calidad`: elige el preset de la plataforma y lo aplica. |
| `calidad/monitor_rendimiento.gd` | `MonitorRendimiento`: FPS y tiempo de frame en pantalla (F3) y en consola. |
| `calidad/estadisticas_frame.gd` | `EstadisticasFrame`: cálculo de FPS, tiempo medio y peor frame. |
| `calidad/coste_escena.gd` | `CosteEscena`: recuento de lo que cuesta dibujar una escena (luces, sombras, sondas, mallas, triángulos…), también sin tarjeta. |
| `rendimiento/rendimiento.gd` | Autoload `Rendimiento`: presupuesto de frame, contador de tirones, coste por sistema (ver `docs/rendimiento.md`). |
| `rendimiento/registro_errores.gd` | `RegistroErrores`: cuenta los errores distintos y calla los que se repiten en cada frame (en las Pico), para que logcat sea legible. |
| `rendimiento/tarea_segundo_plano.gd` | `TareaSegundoPlano`: trabajo en otro hilo con aviso en el principal; carriles en orden. |
| `rendimiento/trabajo_repartido.gd` | `TrabajoRepartido`: trabajo del hilo principal repartido entre frames con presupuesto en ms. |
| `robustez/guardado_intento.gd` | `GuardadoIntento`: guardado automático del intento y recuperación al reiniciar. |
| `robustez/escritura_segura.gd` | `EscrituraSegura`: ficheros que no se rompen con un corte de luz. |
| `robustez/codec_telemetria.gd` | `CodecTelemetria`: telemetría compacta para guardarla y repetirla. |
| `principal.tscn` / `.gd` | Escena principal: monta cabina, caballete, menús, rig con la pistola, evaluación y tutorial, y los conecta (acciones de los mandos, pausa automática al quitarse las gafas, menú de mano, ayudas visuales, giro de la pieza, ajustes del jugador, destinos de la portada con `abrir_destino()`). |
| (nodo `Feria` de `principal.tscn`) | `ControladorFeria` (feria/): modo feria. `principal.gd` le pasa el control con `feria.vincular(self)` y, con él activo, ignora las acciones de los mandos que llevan a menús. `GestorSesion.historial_activo = false` en feria (no se anota nada). |
| `ajustes_jugador.gd` | `AjustesJugador`: volumen, mano dominante y estatura. Una sola instancia, `AjustesJugador.compartidos()`, para la portada y el menú de pausa; se guarda en `user://ajustes_jugador.cfg`. |
| `tipos/configuracion_jugador.gd` | `ConfiguracionJugador`: límites de esos ajustes (`data/jugador/`). |
| `tipos/perfil_dificultad.gd` | `PerfilDificultad`: nivel de dificultad (`data/dificultad/`); `aplicar(criterios)` da una copia de los criterios con sus tolerancias (también la anchura **relativa** de la ventana de velocidad y cuánto resta la falta de uniformidad). `GestorSesion.dificultad`, `establecer_dificultad(id)` y `criterios_practica(pieza)` (los que usan la nota, el panel de cobertura y las ayudas; en el tutorial, siempre con `dificultad_tutorial`, Fácil). El menú empieza en `dificultad_por_defecto` (Fácil). |
| `tipos/ficha_asistente.gd`, `tipos/ficha_paso_asistente.gd` | `FichaAsistente`: los pasos de un asistente por pasos (`data/asistente/practica.tres`: nombre, dificultad, pieza, pintura, producto, equipo y resumen), sus títulos y textos, los sistemas que ofrece el paso «Pintura» y la duración de la pulsación larga. Lo dibuja `ui/asistente/`. |
| `tipos/configuracion_contraste.gd` | `ConfiguracionContraste`: umbrales de la regla de contraste de colores y opacidad con la que una capa lleva color (`data/contraste_colores/`). |
| `eleccion/` | Lo que elige el alumno en el asistente de la práctica, sin nodos: `EleccionPractica` (lo elegido, coherente tras cada cambio; `aplicar(GestorSesion)` y `aplicar_a_pistola()` al empezar; `a_diccionario()` / `preparar_para()` para recordarlo), `OpcionesPintura` (sistemas que admite la pieza, productos y colores de cada capa, regla de contraste) y `ContrasteColores` (ΔE CIE76 y relación de luminancias). |
| `jugadores/` | `ListaJugadores`: los nombres del paso «Nombre» (añadir, listar en orden alfabético, borrar) y lo último que eligió cada uno (`ConfiguracionSesion.ruta_jugadores`). `BorradoJugador`: borra del disco todos los datos de un nombre (informes, repeticiones, tutorial). `GestorSesion.jugadores` y `GestorSesion.borrar_jugador(nombre, todos_los_datos)`. |
| `tipos/parametros_ahorro.gd` | `ParametrosAhorro`: lo que costaría la práctica en la cabina real (`data/ahorro/`), para el resumen de ahorro. |
| `tipos/paleta_colores.gd` | `PaletaColores`: colores del menú de mano (`data/colores/`). `GestorSesion.establecer_color()` solo deja cambiarlo entre piezas y `producto_de_sesion()` pinta con él (una copia del producto). |

## Interfaz pública

### Señales (`EventBus`)

| Señal | Emite | Escuchan |
|---|---|---|
| `sesion_iniciada(id_sesion, ficha_pieza, ficha_producto, ficha_pistola)` | core | gun, paint, evaluation, ui |
| `sesion_terminada(id_sesion, motivo)` | core | paint, evaluation, ui |
| `pieza_seleccionada(ficha_pieza)` | ui | core, pieces |
| `gatillo_cambiado(pulsado, telemetria)` | gun | evaluation, ui |
| `telemetria_pistola_actualizada(telemetria)` | gun | paint, evaluation, audio, replay, tutorial |
| `pintura_aplicada(telemetria, volumen_emitido_ml, volumen_depositado_ml)` | paint | evaluation, ui |
| `mapa_espesor_listo(id_sesion, mapa)` | paint (al completarse la práctica) | evaluation |
| `evaluacion_lista(resultado)` | evaluation | core, ui, pieces |
| `boton_pulsado(texto, ventana_profesor)` | ui (también en tutorial/ y replay/, con los botones de ui/) | audio |
| `presion_aire_cambiada(presion_bar)` | gun (pomo de presión) | paint, core (velocidad correcta) |
| `boquilla_cambiada(diametro_mm)` | gun | paint, evaluation, core (velocidad correcta) |
| `reguladores_cambiados(regulacion_caudal, regulacion_abanico)` | gun (pomos de caudal y abanico) | core (velocidad correcta) |
| `lectura_mapa_pedida(lado_maximo)` / `lectura_mapa_lista(mapa)` | ui (menú de mano) / paint | paint / ui |
| `portada_*`, `menu_elemento_*`, `menu_pantalla_cambiada`, `ajustes_jugador_cambiados` | portada | (sonido de la portada) |
| `menu_principal_pedido` | ui (botón Menú, menú de pausa) | portada (arranque) |
| `rutina_aplicada(estado)` | core (al empezar a pintar, antes de `sesion_iniciada`) | gun (depósito), evaluation (informe) |
| `deposito_rellenado(volumen_ml, viscosidad_s)` | core («Rellenar» con la mesa) | gun, evaluation |
| `feria_pedida(activar)` | ui (botón del panel del profesor), feria | portada (arranque: guarda el modo y cambia de escena) |

### Tipos compartidos que viajan por el bus

- `TelemetriaPistola`: posición, eje, velocidad, gatillo, caudal, impacto en la pieza y, del
  abanico, `eje_abanico` (eje mayor real, dice si va vertical u horizontal),
  `anchura_abanico_m` / `alto_abanico_m` (con el regulador) y `regulacion_caudal` /
  `regulacion_abanico`. paint/ y evaluation/ usan el abanico real, no lo suponen.
- `MapaEspesor`: por texel, espesor húmedo (µm), área de pieza (m²; 0 = fuera) y punto de la
  pieza (m); además `fraccion_solidos`, `tamano_m` (metros del cuadrado UV) y
  `volumen_emitido_ml`. `desde_texels()` agrupa en bloques conservando el volumen;
  `proyectar(punto)` pasa un punto de la pieza a UV (sirve para cualquier forma de pieza).
- `ResultadoEvaluacion`: nota, apartados, métricas, defectos con causa, `recomendaciones`,
  `motivo_tope_nota`, `mapa_calor` (imagen en UV para pintar sobre la pieza) y
  `rutas_informe` (dónde se guardó el informe).

### Calidad gráfica (autoload `Calidad`)

- Al arrancar elige `pico_standalone` en Android y `pc_alta` en el resto
  (`data/calidad/`). Para forzar otro: arrancar con `-- --calidad=<id>`.
- Aplica él mismo: MSAA, nivel de detalle, atlas y filtro de sombras, escala de
  resolución (`escala_resolucion`: con gafas, el tamaño de imagen que se pide a OpenXR;
  sin gafas, la escala 3D de la ventana), frecuencia de la física y, con gafas, foveado y
  frecuencia de refresco.
- Señal `preset_aplicado(preset: PresetCalidad)`: cada módulo ajusta lo suyo
  (booth/: focos del techo o luz simple, sombras, sonda de reflejos, materiales de la
  cabina y glow).
- `Calidad.preset_actual`, `Calidad.aplicar(preset)`.
- `Calidad.resolucion_mapa_pintura(ficha_pieza) -> int`: resolución del mapa de espesor
  para esa pieza en esta plataforma (para paint/).
- `Calidad.mostrar_monitor(bool)`, `Calidad.monitor_visible()`; tecla **F3**. En consola, la
  línea `[rendimiento]` dice además la fase de la práctica y el resumen de errores.
- `Rendimiento.emitir_midiendo(señal, valor, prefijo)`: emite midiendo a cada receptor por
  separado (lo usa la telemetría de la pistola); la línea de un tirón lleva los ms de cada
  sección y lo medido en el hilo principal.
- `Rendimiento.registro_errores` (`RegistroErrores`): errores distintos, `resumen()`,
  `veces_que_contienen(texto)`, errores conocidos e inofensivos (`CONOCIDOS`, p. ej. el
  botón 734 de las Pico); señales `error_nuevo` y `error_repetido`. Opciones del preset: `silenciar_errores_repetidos`,
  `intervalo_muestreo_errores_s`.

### Métodos

- `Fichas.producto(id)`, `Fichas.pistola(id)`, `Fichas.pieza(id)`, `Fichas.criterios(id)` → ficha o `null`.
- `Fichas.dificultad(id)`, `Fichas.dificultades()` (ordenadas) y
  `Fichas.criterios_con_dificultad(criterios_id, dificultad_id)` (copia ajustada, guardada).
- `Fichas.listar(carpeta)` → identificadores disponibles (`Fichas.CARPETA_PRODUCTOS`, etc.).
- Cada ficha tiene `validar() -> PackedStringArray` (lista de problemas; vacía = correcta).

### `GestorSesion` (autoload)

Fases: `menu` → `cuenta_atras` → `pintando` → `evaluando` → `resultados`, y `recuperando` al
recuperar un intento interrumpido (constantes `ESTADO_*`).

- Menú de pausa: `reiniciar_pieza()` (anula el intento y empieza otro con la pieza limpia),
  `cambiar_de_pieza()`, `practica_en_marcha()`. Color del menú de mano: `paleta`,
  `puede_cambiar_color()`, `establecer_color(indice)` (solo entre piezas), `color_pintura()`,
  `nombre_color()`, `producto_de_sesion()`; señal `color_cambiado`.
- La pausa no usa `get_tree().paused`: la imagen, los mandos y los menús siguen vivos; el reloj
  de la práctica y la pistola se paran.
- Nuevo: `siguiente_alumno()` / `practica_rapida_lista()` / `salir_de_practica_rapida()`,
  `pausar(id, texto)` / `reanudar(id)` / `en_pausa()`, `forzar_menu()`, `ofrecer_recuperacion()` /
  `recuperar_intento(continuar)` / `descartar_intento_recuperable()`, `esperar_guardados()`.
  Señales `pausa_cambiada`, `recuperacion_*`. El historial se guarda en segundo plano.
- Preparación de la pintura (25 nov 2026; paso «Preparación» del asistente): `establecer_preparacion(PREPARACION_MESA | PREPARACION_YA_PREPARADA)`,
  `mesa_pedida()` (se prepara en la mesa), `preparacion_ya_hecha()`, `rutina_pedida()` (lleva preparación: todo menos la feria y el tutorial),
  `relleno_con_mesa()`, `reponer_deposito()` («Rellenar» con la pintura ya preparada: necesita `consulta_deposito_ml`, que pone core/principal) y
  `registrar_antiestatico(cobertura)`. El estado de la preparación es siempre un `EstadoRutina` (core/tipos/), venga de la mesa o de
  `EstadoRutina.preparar_perfecta()`; ya no hay «Practicar la rutina» (`practicar_rutina()` se ha quitado: la práctica rápida usa el paso «Preparación»).

- Preparar: `establecer_alumno(nombre)`, la pieza llega por `EventBus.pieza_seleccionada`
  (pone el producto recomendado y la altura de trabajo de la ficha), `seleccionar_producto(id)`,
  `establecer_modo(&"aprendizaje" | &"examen" | &"tutorial")` (`MODO_TUTORIAL`: lo pone tutorial/), `establecer_altura_soporte(m)` /
  `ajustar_altura_soporte(pasos)`, `requisitos_pendientes()`.
- Práctica: `iniciar_sesion(pieza_id = "")` (cuenta atrás y después `EventBus.sesion_iniciada`),
  `terminar_sesion(&"completada" | &"cancelada")` (emite `EventBus.sesion_terminada`),
  `repetir()`, `volver_al_menu()`, `cambiar_alumno()`, `ayudas_visuales_activas()`.
- Resultados: escucha `EventBus.evaluacion_lista` (solo el de su `id_sesion`). Si evaluation/
  no contesta en `segundos_max_espera_evaluacion`, muestra resultados sin nota.
  `establecer_vista_pieza(vista, manual)` / `alternar_vista_pieza()`.
- Historial: `historial` (lista de diccionarios), `intentos_de(alumno)`, `alumnos_recientes(n)`;
  se guarda en JSON en `ruta_historial` (por defecto `user://historial/intentos.json`).
- Señales propias: `estado_cambiado`, `cuenta_atras_actualizada`, `configuracion_cambiada`,
  `altura_soporte_cambiada`, `vista_pieza_cambiada`, `resultado_recibido`, `historial_actualizado`.
- `id_sesion` legible: `AAAAMMDD-HHMMSS_nombre-del-alumno`.
- Configuración en `data/sesion/por_defecto.tres`.
- **Rutina de preparación** (fase 3d, `rutina/`): `rutina_activa()` / `rutina_pedida()` (la práctica normal la pide; la práctica rápida
  —salvo `practicar_rutina()`—, el modo feria (`en_feria`) y el tutorial, no), `pedir_mesa(visible, capa)` (la pantalla «Antes de
  pintar» la pide al abrirse; se oculta al empezar la cuenta atrás), `registrar_mezcla()` / `registrar_medida()` (lo que cuenta la mesa),
  `estado_mesa()` / `estado_preparando()` / `estado_rutina_actual()` (`EstadoRutina`), `paso_de_rutina_hecho()` (las marcas de la
  guía), `puede_rellenar()` / `abrir_relleno()` / `cerrar_relleno()` («Rellenar» pintando, con el reloj en marcha). La temperatura del
  taller sale al azar entre 15 y 25 °C en cada intento (`azar_rutina`). Al empezar a pintar emite `EventBus.rutina_aplicada` (antes de
  `sesion_iniciada`) y `producto_de_sesion()` lleva la viscosidad de la mezcla del alumno. Señal propia: `mesa_cambiada`. Se desactiva con
  `rutina_fisica_activa` en `data/sesion/`. Tipos: `ConfiguracionRutina` (`data/rutina/`), `EstadoRutina`, `EntradaMano`.
  **PR 3d-2** (purgar, limpiar, probeta y motas): `registrar_purga()` / `registrar_limpieza()` / `registrar_probeta()`; cada intento nuevo siembra la
  pistola (`_sembrar_pistola`: sin limpiar solo si viene de la capa anterior de un sistema, boquilla sucia por eso o sembrada al azar según el nivel) y tras
  pintar la deja sucia (`_ensuciar_pistola`; «Repetir» y el alumno siguiente la reciben limpia); `limpiar_pistola_al_terminar()` (botón de resultados); la semilla de las motas es una por intento; el aviso «¿Has purgado la
  pistola?» (Medio, aprendizaje) sale por `aviso_oreo()`; la marca «Limpiar la pistola» de «Antes de pintar» la ve el simulador (`esta_hecho`).

### Escena principal (`principal.tscn`)

Monta `booth/cabina.tscn`, `pieces/puesto_pieza.tscn`, `ui/interfaz_sesion.tscn`,
`xr/rig.tscn`, `gun/pistola.tscn`, un `RegistroSesion` (evaluation/) y un
`ControladorTutorial` (tutorial/, nodo `Tutorial`). Al arrancar
(`principal.gd`):

- Coloca el caballete y los menús en `Cabina.obtener_punto_pieza()` y el rig en
  `Cabina.obtener_punto_alumno()`.
- El rig sujeta la pistola y la pistola lee el gatillo del rig.
- Con gafas, cuelga un rayo de menú (`PunteroMando`) de cada mando.
- **Clic sobre el menú:** mientras el ratón, o el rayo del mando de la pistola, apunta a un
  panel, bloquea el gatillo (`RigAlumno.establecer_gatillo_bloqueado`): ese clic es del menú.
- El cono de pulverización solo se ve con ayudas (aprendizaje y tutorial), nunca en examen.
- Sin gafas, encuadra la cámara mirando la pieza de frente, con el menú a la vista, y deja la
  pistola a `distancia_inicial_boquilla_m` (17 cm) de la pieza.
- Si se desconectan las gafas, pasa el manejo del menú al ratón (y abre el menú de pausa si
  había un intento en marcha). Si el alumno se las quita, pausa y abre el menú de pausa; al
  volver, el menú espera a *Continuar*.
- Acciones de `data/controles/` (`RigAlumno.accion_pedida`): pausa, menú de mano, ayudas
  visuales (cono e indicador de distancia, solo en aprendizaje), coger paneles; joysticks
  (listas y menú de mano; giro de la pieza en el soporte giratorio).
- Ajustes del jugador (`AjustesJugador.compartidos()`): mano de la pistola y altura de la pieza
  según la estatura (también al elegir pieza).
- `abrir_destino(&"tutorial" | &"repeticion")`: lo llama la portada al entrar.
- Al salir de la escena quita sus motivos de pausa (no se quedan colgados en GestorSesion).

paint/ no aparece: pieces/ añade a cada pieza su `SuperficiePintable`.

### Calidad y frecuencia de la física

El autoload `Calidad` es el **único** que cambia `Engine.physics_ticks_per_second`: el valor
del preset al arrancar y, con gafas, la frecuencia real de las gafas (una muestra de
telemetría por imagen).

## Convenciones

- Escala del mundo: **1 unidad = 1 metro** (valor nativo de Godot y OpenXR;
  `XROrigin3D.world_scale` se deja en 1.0).
- Unidades en el nombre de cada campo: `_m`, `_s`, `_um` (µm), `_ml`, `_ml_min`, `_grados`, `_pct`.
- Los tipos de `tipos/` solo definen la forma de los datos: los valores reales van en `data/`.

## Sistemas de pintado y editor de fichas (Fase 3)

- `tipos/sistema_pintado.gd` (`SistemaPintado`) y `tipos/capa_sistema.gd` (`CapaSistema`): un sistema es
  una lista ordenada de capas (data/sistemas/). `CapaSistema.producto_efectivo()` da una copia de la ficha
  del producto con el espesor, las manos y el oreo de la capa: con ella cada capa es una práctica normal.
- `tipos/criterios_sistema.gd` (`CriteriosSistema`, data/evaluacion_sistemas/): pesos de la nota del
  sistema, puntos de cada error de orden y de secado y sus causas.
- `ventana_repintado.gd` (`VentanaRepintado`): la ventana de secado de un producto (entre manos: del oreo al
  máximo de repintado; antes de pintar encima: del mínimo al máximo; 0 = sin máximo), juzgar lo dejado secar
  (bien / corto / largo), textos de tiempo y la hoja técnica resumida.
- `tipos/configuracion_secado.gd` (`ConfiguracionSecado`, data/secado/): los tiempos de «Dejar secar» y la
  ayuda de cada nivel (ventana, hoja técnica o nada; en examen, la de examen).
- `tipos/resultado_sistema.gd` (`ResultadoSistema`): lo que publica evaluation/ al evaluar un sistema.
- `practica_sistema.gd` (`PracticaSistema`): lógica pura de un sistema en marcha (capas aplicadas, orden,
  manos, «Dejar secar» —el reloj solo avanza con él: no hay esperas reales— y los errores con su causa y sus
  números). La usa `GestorSesion`.
- `robustez/guardado_intento.gd`: guarda cada «Dejar secar» con su momento y lo repite al recuperar.
- `GestorSesion`: estado nuevo `ESTADO_ENTRE_CAPAS`; `seleccionar_sistema()`, `quitar_sistema()`,
  `empezar_capa(k)`, `terminar_sistema()`, `dejar_secar(s)` (también con un producto suelto),
  `puede_dejar_secar()`, `tiempos_secado()`, `secado_actual()`, `ayuda_secado()`, `texto_ayuda_secado()`,
  `hoja_tecnica_secado()`, `texto_capa_y_mano()`, `elegir_mapa_calor_sistema(k)`, `puede_editar_fichas(profesor)` y
  `recargar_fichas()`; señales `sistema_cambiado` y `resultado_sistema_recibido`. En `EventBus`:
  `secado_adelantado`, `sistema_terminado`, `evaluacion_sistema_lista` y `mapa_calor_elegido`.
- `sobrescrituras.gd` (`Sobrescrituras`) y `tipos/configuracion_editor_fichas.gd`: cambios del profesor a
  productos, pistolas, sistemas y «Dejar secar», en user:// (data/ no se toca); `Fichas` los aplica al cargar. Validación
  (rangos de data/editor/ + `validar()` de cada ficha), exportar / importar JSON y restaurar. En los tests
  están apagadas (`Sobrescrituras.activas`).
