extends GutTest
## Editor de fichas del profesor: sobrescrituras en user:// (sin tocar data/), validación con
## mensajes claros, exportar / importar en JSON, restaurar los valores de data/, que Fichas
## aplique los cambios y que el alumno no pueda abrirlo en modo examen.

const RUTA := "user://tests/sobrescrituras_prueba.json"
const RUTA_INTERCAMBIO := "user://tests/fichas_intercambio_prueba.json"
const RUTA_HISTORIAL := "user://tests/historial_editor.json"

var _activas_antes: bool = false


func before_all() -> void:
	# El último test empieza un sistema con el autoload: su historial, a un fichero de prueba.
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	GestorSesion.inicializar(config)


func before_each() -> void:
	DirAccess.remove_absolute(RUTA)
	DirAccess.remove_absolute(RUTA_INTERCAMBIO)
	_activas_antes = Sobrescrituras.activas
	Sobrescrituras.activas = true
	Sobrescrituras.usar_ruta(RUTA)
	Sobrescrituras.configuracion().ruta_intercambio = RUTA_INTERCAMBIO
	GestorSesion.restablecer()


func after_each() -> void:
	Sobrescrituras.restaurar_todo()
	Sobrescrituras.activas = _activas_antes
	Sobrescrituras.usar_ruta(Sobrescrituras.configuracion().ruta_sobrescrituras)
	Sobrescrituras.configuracion().ruta_intercambio = ConfiguracionEditorFichas.por_defecto().ruta_intercambio
	DirAccess.remove_absolute(RUTA)
	DirAccess.remove_absolute(RUTA_INTERCAMBIO)
	GestorSesion.restablecer()


func after_all() -> void:
	# La configuración del editor es un recurso compartido: vuelve a su fichero de intercambio.
	Sobrescrituras.configuracion().ruta_intercambio = "user://fichas/fichas_editadas.json"
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func test_la_configuracion_del_editor_de_data_es_valida() -> void:
	var config := ConfiguracionEditorFichas.por_defecto()
	assert_eq(config.validar(), PackedStringArray())
	assert_true(config.ruta_sobrescrituras.begins_with("user://"), "los cambios nunca van a data/")
	for carpeta in ["productos", "pistolas", "sistemas", "capas", "secado"]:
		assert_false(config.campos(carpeta).is_empty(), carpeta)
	# Cada campo existe en su ficha y el valor de data/ está dentro del rango razonable.
	for par in [["productos", Fichas.CARPETA_PRODUCTOS], ["pistolas", Fichas.CARPETA_PISTOLAS], ["sistemas", Fichas.CARPETA_SISTEMAS],
			["secado", Fichas.CARPETA_SECADO]]:
		for id in Fichas.listar(par[1]):
			var ficha: Resource = load(Fichas.ruta(par[1], id))
			for d: Dictionary in config.campos(par[0]):
				assert_true(str(d["campo"]) in ficha, "%s/%s tiene el campo %s" % [par[1], id, d["campo"]])
				assert_eq(ConfiguracionEditorFichas.error_valor(d, ficha.get(str(d["campo"]))), "",
					"%s/%s: el valor de data/ de %s está en su rango" % [par[1], id, d["campo"]])
	for sistema in Fichas.sistemas():
		for capa in sistema.capas:
			for d: Dictionary in config.campos("capas"):
				assert_eq(ConfiguracionEditorFichas.error_valor(d, capa.get(str(d["campo"]))), "",
					"%s: capa %s, %s" % [sistema.id, capa.producto_id, d["campo"]])


func test_un_cambio_se_guarda_aparte_y_fichas_lo_aplica_sin_tocar_data() -> void:
	var original := (load(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, "base_bicapa")) as FichaProducto).tiempo_oreo_s
	var texto_data := FileAccess.get_file_as_string(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, "base_bicapa"))
	var errores := Sobrescrituras.guardar_ficha("productos", "base_bicapa", {"tiempo_oreo_s": 420.0})
	assert_eq(errores, PackedStringArray())
	assert_true(FileAccess.file_exists(RUTA))
	assert_almost_eq(Fichas.producto("base_bicapa").tiempo_oreo_s, 420.0, 1e-6, "Fichas devuelve el valor del profesor")
	assert_almost_eq((load(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, "base_bicapa")) as FichaProducto).tiempo_oreo_s, original, 1e-6,
		"el recurso de data/ no se toca")
	assert_eq(FileAccess.get_file_as_string(Fichas.ruta(Fichas.CARPETA_PRODUCTOS, "base_bicapa")), texto_data, "ni su fichero")
	assert_eq(Fichas.producto("base_bicapa"), Fichas.producto("base_bicapa"), "la misma copia mientras no cambie nada")
	# Otro programa (o un reinicio) lee el mismo fichero.
	Sobrescrituras.recargar()
	assert_almost_eq(Fichas.producto("base_bicapa").tiempo_oreo_s, 420.0, 1e-6)
	Sobrescrituras.restaurar_ficha("productos", "base_bicapa")
	assert_almost_eq(Fichas.producto("base_bicapa").tiempo_oreo_s, original, 1e-6, "restaurado")


func test_capas_de_un_sistema() -> void:
	var errores := Sobrescrituras.guardar_ficha("sistemas", "bicapa", {"capas": {"1": {"manos": 3, "peso": 2.0}}})
	assert_eq(errores, PackedStringArray())
	var sistema := Fichas.sistema("bicapa")
	assert_eq(sistema.capa(1).manos, 3)
	assert_eq(sistema.capa(0).manos, 2, "la otra capa sigue igual")
	assert_eq(sistema.capa(1).producto_efectivo().manos_recomendadas, 3, "y la capa lo pasa a la pintura")


func test_validacion_con_mensajes_claros() -> void:
	var fuera := Sobrescrituras.guardar_ficha("productos", "base_bicapa", {"solidos_volumen_pct": 150.0})
	assert_eq(fuera.size(), 1)
	assert_string_contains(fuera[0], "«Sólidos en volumen» debe estar entre 5 y 100 %")
	var incoherente := Sobrescrituras.guardar_ficha("productos", "base_bicapa", {"espesor_seco_min_um": 19.0})
	assert_string_contains(" ".join(incoherente), "mínimo ≤ objetivo ≤ máximo", "la validación de la propia ficha")
	var vacio := Sobrescrituras.guardar_ficha("productos", "base_bicapa", {"nombre": "  "})
	assert_string_contains(" ".join(vacio), "«Nombre» es obligatorio")
	var no_editable := Sobrescrituras.guardar_ficha("productos", "base_bicapa", {"color": "rojo"})
	assert_string_contains(" ".join(no_editable), "«color» no se puede editar")
	var capa := Sobrescrituras.guardar_ficha("sistemas", "bicapa", {"capas": {"0": {"manos": 9}}})
	assert_string_contains(" ".join(capa), "Capa 1 (Base bicapa (color)): «Manos» debe estar entre 1 y 6")
	var minutos := Sobrescrituras.guardar_ficha("pistolas", "hvlp_gravedad_1_3", {"anchura_abanico_m": 0.9})
	assert_string_contains(" ".join(minutos), "entre 5 y 45 cm", "en la unidad que ve el profesor")
	assert_false(Sobrescrituras.tiene("productos", "base_bicapa"), "nada de lo incorrecto se ha guardado")
	assert_false(FileAccess.file_exists(RUTA))


func test_ventana_de_repintado_editable_con_validacion() -> void:
	# Una ventana correcta se guarda y la usa todo (Fichas, VentanaRepintado).
	assert_eq(Sobrescrituras.guardar_ficha("productos", "imprimacion_epoxi",
		{"tiempo_repintado_min_s": 8 * 3600.0, "tiempo_repintado_max_s": 24 * 3600.0}), PackedStringArray())
	assert_eq(VentanaRepintado.de(Fichas.producto("imprimacion_epoxi"), VentanaRepintado.ENTRE_CAPAS), Vector2(8 * 3600.0, 24 * 3600.0))
	# Sin máximo (0).
	assert_eq(Sobrescrituras.guardar_ficha("productos", "imprimacion_epoxi", {"tiempo_repintado_max_s": 0.0}), PackedStringArray())
	assert_eq(VentanaRepintado.de(Fichas.producto("imprimacion_epoxi"), VentanaRepintado.ENTRE_CAPAS).y, 0.0)
	# El mínimo no puede ser mayor que el máximo.
	var al_reves := Sobrescrituras.guardar_ficha("productos", "imprimacion_epoxi",
		{"tiempo_repintado_min_s": 24 * 3600.0, "tiempo_repintado_max_s": 8 * 3600.0})
	assert_string_contains(" ".join(al_reves), "el máximo no puede ser menor que el mínimo")
	# Valores positivos: fuera del rango razonable, en horas (la unidad del editor).
	var negativo := Sobrescrituras.guardar_ficha("productos", "imprimacion_epoxi", {"tiempo_repintado_max_s": -3600.0})
	assert_string_contains(" ".join(negativo), "«Repintado: tiempo máximo (0 = sin máximo)» debe estar entre 0 y 720 h")
	var cero := Sobrescrituras.guardar_ficha("productos", "imprimacion_epoxi", {"tiempo_repintado_min_s": 0.0})
	assert_string_contains(" ".join(cero), "«Repintado: tiempo mínimo antes de pintar encima» debe estar entre")
	assert_eq(Sobrescrituras.cambios("productos", "imprimacion_epoxi"), {"tiempo_repintado_max_s": 0.0},
		"lo incorrecto no se ha guardado")


func test_lista_de_tiempos_y_ayuda_editables_con_validacion() -> void:
	var desordenada := Sobrescrituras.guardar_ficha("secado", "por_defecto", {"tiempos_s": [3600.0, 600.0]})
	assert_string_contains(" ".join(desordenada), "de menor a mayor")
	var no_positiva := Sobrescrituras.guardar_ficha("secado", "por_defecto", {"tiempos_s": [0.0, 600.0]})
	assert_string_contains(" ".join(no_positiva), "mayores que 0")
	var vacia := Sobrescrituras.guardar_ficha("secado", "por_defecto", {"tiempos_s": []})
	assert_string_contains(" ".join(vacia), "no puede estar vacía")
	var ayuda_mala := Sobrescrituras.guardar_ficha("secado", "por_defecto", {"ayuda_por_dificultad": {"facil": "toda"}})
	assert_string_contains(" ".join(ayuda_mala), "debe ser una de: ventana, hoja_tecnica, ninguna")
	assert_eq(Sobrescrituras.guardar_ficha("secado", "por_defecto", {"tiempos_s": [600.0, 7200.0, 172800.0],
		"ayuda_por_dificultad": {"facil": "hoja_tecnica", "medio": "ninguna", "dificil": "ninguna"}}), PackedStringArray())
	var secado := Fichas.ficha(Fichas.CARPETA_SECADO, "por_defecto") as ConfiguracionSecado
	assert_eq(secado.tiempos_s, PackedFloat32Array([600.0, 7200.0, 172800.0]))
	GestorSesion.recargar_secado()
	assert_eq(GestorSesion.tiempos_secado(), PackedFloat32Array([600.0, 7200.0, 172800.0]), "el menú usa la lista nueva")
	GestorSesion.establecer_dificultad("facil")
	assert_eq(GestorSesion.ayuda_secado(), ConfiguracionSecado.AYUDA_HOJA_TECNICA)
	Sobrescrituras.restaurar_todo()
	GestorSesion.recargar_secado()


func test_pantalla_del_editor_secado() -> void:
	var editor := PantallaEditorFichas.new(Callable(), true, true)
	add_child_autofree(editor)
	editor.elegir_carpeta("secado")
	assert_eq(editor.id_ficha, "por_defecto")
	var lista: LineEdit = editor.campos["tiempos_s"]
	assert_eq(lista.text, "5 min; 10 min; 15 min; 30 min; 1 h; 2 h; 5 h; 8 h; 24 h; 7 días")
	assert_true(lista.editable, "en el PC se escribe")
	lista.text = "5 min; 1,5 h; 3 d"
	editor._leer_texto("tiempos_s", -1, lista)
	assert_eq(editor.pendientes["tiempos_s"], [300.0, 5400.0, 259200.0])
	lista.text = "5 min; mucho"
	editor._leer_texto("tiempos_s", -1, lista)
	assert_string_contains(editor.etiqueta_mensaje.text, "no entiendo «mucho»")
	# Ayuda de cada nivel con − / + (sale una fila por nivel de data/dificultad/).
	assert_true(editor.campos.has("ayuda_por_dificultad:dificil"))
	assert_eq((editor.campos["ayuda_por_dificultad:dificil"] as LineEdit).text, "sin ayuda")
	editor._pasar_ayuda("ayuda_por_dificultad", "dificil", 1)
	assert_eq(str(editor.pendientes["ayuda_por_dificultad"]["dificil"]), "ventana", "da la vuelta: ninguna → ventana")
	assert_eq(editor.guardar(), PackedStringArray())
	var secado := Fichas.ficha(Fichas.CARPETA_SECADO, "por_defecto") as ConfiguracionSecado
	assert_eq(secado.tiempos_s, PackedFloat32Array([300.0, 5400.0, 259200.0]))
	assert_eq(str(secado.ayuda_por_dificultad["dificil"]), "ventana")
	assert_eq(str(secado.ayuda_por_dificultad["facil"]), "ventana", "los otros niveles no cambian")
	# En las gafas la lista solo se ve.
	var gafas := PantallaEditorFichas.new(Callable(), false, false)
	add_child_autofree(gafas)
	gafas.elegir_carpeta("secado")
	assert_false((gafas.campos["tiempos_s"] as LineEdit).editable)
	Sobrescrituras.restaurar_todo()
	GestorSesion.recargar_secado()


func test_exportar_importar_y_restaurar_todo() -> void:
	Sobrescrituras.guardar_ficha("productos", "barniz_2k", {"tiempo_oreo_s": 240.0})
	Sobrescrituras.guardar_ficha("pistolas", "hvlp_gravedad_1_3", {"caudal_maximo_ml_min": 210.0})
	assert_eq(Sobrescrituras.exportar(RUTA_INTERCAMBIO), OK)
	assert_eq(Sobrescrituras.restaurar_todo(), OK)
	assert_false(Sobrescrituras.tiene("productos", "barniz_2k"))
	assert_almost_eq(Fichas.pistola("hvlp_gravedad_1_3").caudal_maximo_ml_min, 135.0, 1e-6, "valores de data/")
	assert_eq(Sobrescrituras.importar(RUTA_INTERCAMBIO), PackedStringArray())
	assert_almost_eq(Fichas.producto("barniz_2k").tiempo_oreo_s, 240.0, 1e-6)
	assert_almost_eq(Fichas.pistola("hvlp_gravedad_1_3").caudal_maximo_ml_min, 210.0, 1e-6)


func test_importar_un_fichero_con_errores_no_cambia_nada() -> void:
	Sobrescrituras.guardar_ficha("productos", "barniz_2k", {"tiempo_oreo_s": 240.0})
	var f := FileAccess.open(RUTA_INTERCAMBIO, FileAccess.WRITE)
	f.store_string(JSON.stringify({"productos": {"barniz_2k": {"tiempo_oreo_s": 1.0}, "no_existe": {"manos_recomendadas": 2}}}))
	f.close()
	var errores := Sobrescrituras.importar(RUTA_INTERCAMBIO)
	assert_gt(errores.size(), 1)
	assert_string_contains(" ".join(errores), "No existe la ficha «no_existe»")
	assert_almost_eq(Fichas.producto("barniz_2k").tiempo_oreo_s, 240.0, 1e-6, "se queda lo que había")
	assert_string_contains(" ".join(Sobrescrituras.importar("user://tests/no_existe.json")), "No existe el fichero")


func test_pantalla_del_editor_guardar_validar_y_restaurar() -> void:
	var salido := [false]
	var editor := PantallaEditorFichas.new(func() -> void: salido[0] = true, true, true)
	add_child_autofree(editor)
	assert_true(editor.puede_editar())
	editor.elegir_carpeta("productos")
	editor.elegir_ficha("base_bicapa")
	assert_true(editor.campos.has("tiempo_oreo_s"))
	assert_eq((editor.campos["tiempo_oreo_s"] as LineEdit).text, "5", "el oreo se ve en minutos")
	editor._pasar("tiempo_oreo_s", -1, 1)
	assert_almost_eq(float(editor.pendientes["tiempo_oreo_s"]), 330.0, 1e-6, "+ sube un paso (30 s)")
	assert_eq(editor.guardar(), PackedStringArray())
	assert_almost_eq(Fichas.producto("base_bicapa").tiempo_oreo_s, 330.0, 1e-6)
	assert_string_contains((editor.botones_ficha["base_bicapa"] as Button).text, "★", "marca la ficha cambiada")
	# Un valor fuera de rango no se guarda y dice por qué.
	editor.poner_valor("solidos_volumen_pct", 2.0)
	assert_gt(editor.guardar().size(), 0)
	assert_string_contains(editor.etiqueta_mensaje.text, "No se ha guardado")
	assert_string_contains(editor.etiqueta_mensaje.text, "Sólidos en volumen")
	editor.elegir_ficha("base_bicapa")
	editor.restaurar_ficha()
	assert_false(Sobrescrituras.tiene("productos", "base_bicapa"))
	# Sistemas: los campos de cada capa.
	editor.elegir_carpeta("sistemas")
	editor.elegir_ficha("tricapa")
	assert_true(editor.campos.has("2/manos"), "campos de la capa 3")
	editor.poner_valor("manos", 3, 2)
	assert_eq(editor.guardar(), PackedStringArray())
	assert_eq(Fichas.sistema("tricapa").capa(2).manos, 3)
	assert_eq(editor.exportar(), OK)
	assert_true(FileAccess.file_exists(RUTA_INTERCAMBIO))
	editor.atras()
	editor.atras()
	assert_true(salido[0], "Atrás sale")


func test_en_examen_el_alumno_no_accede_y_con_practica_en_marcha_nadie() -> void:
	assert_true(GestorSesion.puede_editar_fichas())
	GestorSesion.establecer_modo(GestorSesion.MODO_EXAMEN)
	assert_false(GestorSesion.puede_editar_fichas(), "el alumno, en examen, no")
	assert_true(GestorSesion.puede_editar_fichas(true), "el profesor, desde su ventana, sí")
	var editor := PantallaEditorFichas.new(Callable(), false, false)
	add_child_autofree(editor)
	assert_false(editor.puede_editar())
	assert_true(editor.boton_guardar.disabled)
	assert_string_contains(editor.etiqueta_mensaje.text, "en modo examen el alumno no puede cambiar")
	assert_gt(editor.guardar().size(), 0)
	# Con una práctica en marcha, ni el profesor.
	GestorSesion.establecer_modo(GestorSesion.MODO_APRENDIZAJE)
	GestorSesion.establecer_alumno("Prueba")
	EventBus.pieza_seleccionada.emit(Fichas.pieza("panel_plano"))
	assert_true(GestorSesion.seleccionar_sistema("bicapa"))
	assert_true(GestorSesion.iniciar_sesion())
	assert_false(GestorSesion.puede_editar_fichas(true))
	GestorSesion.forzar_menu()
	TareaSegundoPlano.esperar_todas()
