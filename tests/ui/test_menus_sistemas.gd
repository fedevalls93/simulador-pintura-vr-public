extends GutTest
## Menús de los sistemas de pintado con los menús reales (MenuSesion + GestorSesion): elegir
## un sistema en «Producto y modo», la pantalla entre capas (reloj de espera, capa elegida,
## acelerar en aprendizaje y no en examen), pintando (capa, mano, «Mano terminada», oreo), el
## menú de mano con la capa y la mano, y los resultados del sistema (capas, conjunto, errores
## con su causa y el mapa de calor de cada capa). Y el botón «Fichas» (editor), que no sale en
## examen.

const RUTA_HISTORIAL := "user://tests/historial_menus_sistemas.json"

var _menu: MenuSesion
var _mapas: Array = []


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_max_espera_evaluacion = 1000.0
	config.segundos_cuenta_atras = 0.0
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)


func after_all() -> void:
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	GestorSesion.restablecer()
	_menu = MenuSesion.new()
	_menu.size = Vector2(1280, 800)
	add_child_autofree(_menu)
	_mapas.clear()
	EventBus.mapa_calor_elegido.connect(_al_elegir_mapa)


func after_each() -> void:
	EventBus.mapa_calor_elegido.disconnect(_al_elegir_mapa)


func _al_elegir_mapa(imagen: Image) -> void:
	_mapas.append(imagen)


func _pantalla() -> Control:
	return _menu.pantalla_actual


func _llegar_a_producto(nombre: String) -> PantallaProductoModo:
	var alumno := _pantalla() as PantallaAlumno
	alumno.campo.text = nombre
	alumno.campo.text_changed.emit(nombre)
	alumno.boton_siguiente.pressed.emit()
	var pieza := _pantalla() as PantallaPieza
	(pieza.botones_pieza["panel_plano"] as Button).pressed.emit()
	pieza.boton_siguiente.pressed.emit()
	return _pantalla() as PantallaProductoModo


static func _muestra_pintando() -> TelemetriaPistola:
	var t := TelemetriaPistola.new()
	t.gatillo_pulsado = true
	t.apunta_a_pieza = true
	t.caudal_ml_min = 150.0
	return t


## Termina la capa en curso y le entrega una evaluación fabricada (con mapa de calor).
func _terminar_capa_con_nota(nota: float) -> void:
	assert_true(GestorSesion.terminar_sesion())
	var r := ResultadoEvaluacionCompleto.new()
	r.id_sesion = GestorSesion.id_sesion
	r.nota = nota
	r.nota_maxima = 10.0
	r.espesor_medio_um = 17.0
	r.mapa = MapaEspesor.crear(8, 4, Vector2(1.0, 0.5), 1.0)
	r.espesor_seco_um.resize(32)
	r.espesor_seco_um.fill(17.0)
	r.mapa_calor = Image.create(8, 4, false, Image.FORMAT_RGBA8)
	EventBus.evaluacion_lista.emit(r)


func test_elegir_sistema_en_el_paso_producto() -> void:
	var paso := _llegar_a_producto("Eva Ruiz")
	assert_eq(paso.botones_sistema.size(), Fichas.listar(Fichas.CARPETA_SISTEMAS).size(), "un botón por sistema de data/")
	assert_false(paso.botones_sistema.values()[0].is_visible_in_tree(), "se ven los productos sueltos")
	paso.boton_ver_sistemas.pressed.emit()
	assert_true(paso.boton_siguiente.disabled, "falta elegir el sistema")
	(paso.botones_sistema["bicapa"] as Button).pressed.emit()
	assert_eq(GestorSesion.sistema.id, "bicapa")
	assert_false(paso.boton_siguiente.disabled)
	# Volver a «Producto suelto» quita el sistema.
	paso.boton_ver_productos.pressed.emit()
	assert_null(GestorSesion.sistema)


func test_sistema_en_aprendizaje_de_principio_a_fin() -> void:
	var paso := _llegar_a_producto("Eva Ruiz")
	paso.boton_ver_sistemas.pressed.emit()
	(paso.botones_sistema["bicapa"] as Button).pressed.emit()
	(paso.botones_modo[GestorSesion.MODO_APRENDIZAJE] as Button).pressed.emit()
	assert_true(GestorSesion.iniciar_sesion())
	var entre := _pantalla() as PantallaEntreCapas
	assert_not_null(entre, "entre capas: elegir la primera")
	assert_eq(entre.botones_capa.size(), 2)
	assert_eq(entre.capa_elegida, 0, "en aprendizaje viene marcada la que toca")
	assert_eq(entre.etiqueta_reloj.text, "LISTO", "pieza limpia: nada que esperar")
	assert_true(entre.boton_acelerar.visible and not entre.boton_acelerar.disabled, "se puede acelerar")
	entre.boton_empezar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)

	var pintando := _pantalla() as PantallaPintando
	assert_not_null(pintando.etiqueta_capa)
	assert_string_contains(pintando.etiqueta_capa.text, "Capa 1 de 2 · Base bicapa (color) · mano 1 de 2")
	assert_eq(pintando.boton_terminar.text, "TERMINAR CAPA")
	assert_true(pintando.boton_mano.disabled, "sin pintura todavía no hay mano que terminar")
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	assert_false(pintando.boton_mano.disabled)
	pintando.boton_mano.pressed.emit()
	pintando._refrescar_oreo()
	assert_string_contains(pintando.etiqueta_oreo.text, "Oreo: faltan")
	# Menú de mano: la capa y la mano, también aquí.
	var mano := MenuMano.new()
	add_child_autofree(mano)
	mano.refrescar()
	assert_true(mano.filas_disponibles().has(MenuMano.FILA_MANO))
	assert_true((mano.filas[MenuMano.FILA_MANO] as Control).visible)
	assert_string_contains(mano.etiqueta_capa.text, "CAPA 1 DE 2")
	assert_string_contains(mano.etiqueta_oreo.text, "OREO")
	# Segunda mano sin esperar el oreo: error (se ve entre capas, en aprendizaje).
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	assert_string_contains(mano.etiqueta_capa.text, "MANO 2 DE 2")
	_terminar_capa_con_nota(8.0)

	entre = _pantalla() as PantallaEntreCapas
	assert_not_null(entre, "capa evaluada: a elegir la siguiente")
	assert_eq(entre.botones_capa.size(), 1)
	assert_ne(entre.etiqueta_reloj.text, "LISTO", "la base aún no se puede barnizar")
	assert_string_contains(entre.etiqueta_espera.text, "necesita 15 min")
	assert_string_contains(entre.etiqueta_avisos.text, "Diste la 2.ª mano")
	# Acelerar el reloj al máximo y esperar un poco: ya se puede.
	var factores := GestorSesion.criterios_sistema.factores_aceleracion
	while GestorSesion.factor_reloj() < factores[factores.size() - 1]:
		entre.boton_acelerar.pressed.emit()
	GestorSesion.avanzar(2.0)
	entre._refrescar_reloj()
	assert_eq(entre.etiqueta_reloj.text, "LISTO")
	entre.boton_empezar.pressed.emit()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	EventBus.telemetria_pistola_actualizada.emit(_muestra_pintando())
	_terminar_capa_con_nota(6.0)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_EVALUANDO, "se evalúa el sistema")
	var practica := GestorSesion.practica_sistema
	var r := EvaluadorSistema.evaluar(practica, GestorSesion._contexto_sistema())
	EventBus.evaluacion_sistema_lista.emit(r)

	var resultados := _pantalla() as PantallaResultadosSistema
	assert_not_null(resultados)
	assert_eq(resultados.nota.text, FormatoUI.decimal(r.nota, 1))
	assert_eq(resultados.botones_ver.size(), 3, "dos capas y el conjunto")
	assert_eq(resultados.lineas_errores.size(), 2, "el oreo de la base y el barniz con una sola mano")
	assert_string_contains(resultados.lineas_errores[0], "Aviso:", "en Fácil solo avisa")
	assert_string_contains(resultados.lineas_errores[0], "Diste la 2.ª mano de «Base bicapa (color)»")
	assert_string_contains(resultados.lineas_errores[0], "riesgo de descuelgue")
	assert_string_contains(resultados.lineas_errores[1], "Terminaste «Barniz 2K» con 1 mano de 2")
	(resultados.botones_ver[0] as Button).pressed.emit()
	assert_eq(_mapas[_mapas.size() - 1], r.mapa_calor_de(0), "el mapa de calor de la capa 1 sobre la pieza")
	assert_eq(GestorSesion.vista_pieza, GestorSesion.VISTA_ESPESOR)
	resultados.boton_acabado.pressed.emit()
	assert_eq(GestorSesion.vista_pieza, GestorSesion.VISTA_ACABADO)
	resultados.boton_espesor.pressed.emit()
	assert_eq(_mapas[_mapas.size() - 1], r.mapa_calor, "el del conjunto")
	resultados.boton_repetir.pressed.emit()
	assert_is(_pantalla(), PantallaEntreCapas, "repetir el sistema")


func test_en_examen_el_reloj_no_se_acelera_y_no_hay_pistas() -> void:
	var paso := _llegar_a_producto("Eva Ruiz")
	(paso.botones_modo[GestorSesion.MODO_EXAMEN] as Button).pressed.emit()
	paso.boton_ver_sistemas.pressed.emit()
	(paso.botones_sistema["monocapa"] as Button).pressed.emit()
	assert_false(_menu.boton_editor.visible, "en examen no se ve el botón «Fichas»")
	assert_true(GestorSesion.iniciar_sesion())
	var entre := _pantalla() as PantallaEntreCapas
	assert_eq(entre.capa_elegida, -1, "en examen no se marca la que toca")
	assert_true(entre.boton_empezar.disabled)
	assert_true(entre.boton_acelerar.disabled, "a tiempo real")
	assert_string_contains(entre.boton_acelerar.text, "tiempo real")
	entre.elegir(1)
	assert_false(entre.boton_empezar.disabled)
	# Atrás pide confirmación y la segunda vez abandona.
	entre.atras()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_ENTRE_CAPAS)
	entre.atras()
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_MENU)
	assert_false(GestorSesion.sistema_en_marcha())


func test_boton_fichas_abre_el_editor_fuera_de_examen() -> void:
	_llegar_a_producto("Eva Ruiz")
	assert_true(_menu.boton_editor.visible)
	_menu.boton_editor.pressed.emit()
	assert_is(_pantalla(), PantallaEditorFichas)
	assert_false((_pantalla() as PantallaEditorFichas).escritura_libre, "en las gafas, con − / +")
	(_pantalla() as PantallaEditorFichas).boton_atras.pressed.emit()
	assert_is(_pantalla(), PantallaProductoModo, "Atrás vuelve donde estaba")
