extends GutTest
## Paso «Bordes primero» del tutorial (PasoTutorialBordes / ComprobadorTutorialBordes): el
## contorno por tramos, cuándo se empieza la superficie plana y el criterio de aprobado. Y en
## la escena principal: el contorno y la línea guía sobre la pieza con la bola a la velocidad
## correcta calculada con la física.

const F := preload("res://tests/tutorial/fabrica_tutorial.gd")
const RUTA := "res://data/tutorial/por_defecto.tres"
## Panel de la fábrica: 1 × 0,5 m.
const ANCHO := 1.0
const ALTO := 0.5


static func paso() -> PasoTutorialBordes:
	var p := PasoTutorialBordes.new()
	p.id = "bordes_primero"
	p.titulo = "Bordes primero"
	p.pieza_id = "panel_plano"
	p.guia_ritmo = true
	p.linea_guia = PasoTutorial.LINEA_SIGUIENTE
	p.anchura_franja_bordes_m = 0.04
	p.longitud_tramo_m = 0.05
	p.fraccion_contorno_minima = 0.85
	p.segundos_plano_para_empezar = 1.0
	p.nota_minima = 5.0
	p.porcentaje_sin_cubrir_maximo = 10.0
	p.porcentaje_sin_cubrir_bordes_maximo = 5.0
	return p


func _comprobador() -> ComprobadorTutorialBordes:
	var c := F.comprobador(paso()) as ComprobadorTutorialBordes
	assert_not_null(c, "el comprobador de los bordes")
	return c


## Muestra pintando en (x, y) de la pieza (centrada en el origen), en el instante t.
static func _muestra(t: float, x: float, y: float, gatillo: bool = true) -> TelemetriaPistola:
	var m := TelemetriaPistola.new()
	m.tiempo_s = t
	m.gatillo_pulsado = gatillo
	m.apunta_a_pieza = true
	m.caudal_ml_min = 150.0 if gatillo else 0.0
	m.punto_impacto_m = Vector3(x, y, 0.0)
	return m


## Recorre el contorno (a 1 cm del canto) a 0,45 m/s, empezando en el instante t. Devuelve el final.
func _contorno(c: ComprobadorTutorialBordes, t: float, fraccion: float = 1.0) -> float:
	var a := ANCHO / 2.0 - 0.01
	var b := ALTO / 2.0 - 0.01
	var esquinas := [Vector2(-a, b), Vector2(a, b), Vector2(a, -b), Vector2(-a, -b), Vector2(-a, b)]
	var perimetro := 4.0 * (a + b)
	var recorrido := 0.0
	for k in 4:
		var desde: Vector2 = esquinas[k]
		var hasta: Vector2 = esquinas[k + 1]
		var largo := desde.distance_to(hasta)
		var pasos := ceili(largo / 0.005)
		for i in pasos + 1:
			if recorrido + largo * float(i) / pasos > fraccion * perimetro:
				return t
			var p := desde.lerp(hasta, float(i) / pasos)
			c.registrar_telemetria(_muestra(t, p.x, p.y))
			t += 0.005 / 0.45
		recorrido += largo
	return t


## Pinta la superficie plana (lejos de los bordes) "segundos".
func _plano(c: ComprobadorTutorialBordes, t: float, segundos: float) -> float:
	var n := int(segundos * 90.0)
	for i in n:
		c.registrar_telemetria(_muestra(t, lerpf(-0.3, 0.3, float(i) / n), 0.0))
		t += 1.0 / 90.0
	return t


static func _resultado(nota: float, sin_cubrir: float, sin_cubrir_bordes: float) -> ResultadoEvaluacionCompleto:
	var r := ResultadoEvaluacionCompleto.new()
	r.nota = nota
	r.nota_maxima = 10.0
	r.porcentaje_sin_cubrir = sin_cubrir
	r.zonas = [{"id": "general", "tipo": "general", "area_pct": 100.0, "sin_cubrir_pct": sin_cubrir},
		{"id": "bordes", "tipo": "borde", "area_pct": 18.0, "sin_cubrir_pct": sin_cubrir_bordes}] as Array[Dictionary]
	return r


func test_la_ficha_de_data_tiene_el_paso_con_sus_marcas() -> void:
	var ficha := load(RUTA) as FichaTutorial
	var k := ficha.indice_de("bordes_primero")
	assert_gt(k, -1, "el paso está en el tutorial")
	var p := ficha.pasos[k] as PasoTutorialBordes
	assert_not_null(p)
	assert_eq(p.validar(), PackedStringArray())
	assert_true(p.guia_ritmo, "con la bola de ritmo")
	assert_eq(p.linea_guia, PasoTutorial.LINEA_SIGUIENTE)
	var texto := FileAccess.get_file_as_string(RUTA)
	for campo in ["anchura_franja_bordes_m", "longitud_tramo_m", "fraccion_contorno_minima", "segundos_plano_para_empezar"]:
		var linea := texto.find("\n%s = " % campo)
		assert_gt(linea, 0, campo)
		assert_string_contains(texto.substr(maxi(linea - 220, 0), 220), "PENDIENTE VALIDAR (Fede)", campo)
	assert_false(PantallasTutorial.texto_objetivo(p).is_empty(), "texto del objetivo")


func test_la_validacion_encuentra_los_errores() -> void:
	var p := paso()
	p.anchura_franja_bordes_m = 0.0
	p.fraccion_contorno_minima = 1.5
	var errores := "\n".join(p.validar())
	assert_string_contains(errores, "anchura_franja_bordes_m")
	assert_string_contains(errores, "fraccion_contorno_minima")


func test_tramos_del_contorno() -> void:
	var c := _comprobador()
	assert_eq(c.tramos.size(), ceili(2.0 * (ANCHO + ALTO) / 0.05), "un tramo cada 5 cm")
	assert_eq(c.tramo_de(Vector2(-0.5, 0.25)), 0, "empieza arriba a la izquierda")
	assert_eq(c.tramo_de(Vector2(0.5, 0.0)), c.tramo_de(Vector2(0.49, 0.0)), "lado derecho")
	assert_gt(c.tramo_de(Vector2(0.0, -0.25)), c.tramo_de(Vector2(0.5, 0.0)), "abajo va después de la derecha")
	assert_almost_eq(c.altura_borde(1), 0.23, 1e-5, "la línea de arriba por el centro de la franja")
	assert_almost_eq(c.altura_borde(-1), -0.23, 1e-5)


func test_bordes_primero_y_despues_el_plano_se_supera() -> void:
	var c := _comprobador()
	assert_eq(c.fase(), ComprobadorTutorialBordes.FASE_BORDES)
	var t := _contorno(c, 0.0)
	assert_almost_eq(c.contorno_repasado(), 1.0, 1e-6, "todo el contorno")
	assert_true(c.toca_plano())
	assert_eq(c.tono_aviso, ComprobadorPasoTutorial.TONO_BIEN)
	_plano(c, t, 2.0)
	assert_eq(c.fase(), ComprobadorTutorialBordes.FASE_PLANO)
	assert_almost_eq(c.contorno_al_empezar_plano, 1.0, 1e-6)
	assert_false(c.superado(), "se decide con la evaluación")
	c.registrar_resultado(_resultado(7.0, 2.0, 0.0))
	assert_true(c.superado(), "\n".join(c.lineas_resultado()))
	assert_string_contains("\n".join(c.lineas_resultado()), "Cumple: Contorno repasado antes de la superficie plana: 100 %")


func test_empezar_por_el_plano_no_se_supera_aunque_la_nota_sea_buena() -> void:
	var c := _comprobador()
	var t := _plano(c, 0.0, 2.0)
	assert_eq(c.fase(), ComprobadorTutorialBordes.FASE_PLANO)
	assert_eq(c.tono_aviso, ComprobadorPasoTutorial.TONO_MAL, "avisa en el momento")
	_contorno(c, t)
	assert_almost_eq(c.contorno_al_empezar_plano, 0.0, 0.05, "el contorno se hizo después")
	c.registrar_resultado(_resultado(8.5, 0.0, 0.0))
	assert_false(c.superado())
	var lineas := "\n".join(c.lineas_resultado())
	assert_string_contains(lineas, "No cumple: Contorno repasado antes de la superficie plana")
	assert_string_contains(lineas, "Empieza por los cantos y las esquinas")


func test_un_paso_corto_por_el_plano_no_cuenta_como_empezarlo() -> void:
	var c := _comprobador()
	var t := _contorno(c, 0.0, 0.5)
	t = _plano(c, t, 0.5)
	assert_eq(c.fase(), ComprobadorTutorialBordes.FASE_BORDES, "0,5 s de 1 s: aún son los bordes")
	_contorno(c, t)
	assert_true(c.toca_plano())


func test_bordes_sin_cubrir_o_contorno_incompleto_no_se_supera() -> void:
	var c := _comprobador()
	var t := _contorno(c, 0.0, 0.6)
	_plano(c, t, 2.0)
	assert_almost_eq(c.contorno_al_empezar_plano, 0.6, 0.06)
	c.registrar_resultado(_resultado(7.0, 2.0, 12.0))
	assert_false(c.superado())
	var lineas := "\n".join(c.lineas_resultado())
	assert_string_contains(lineas, "No cumple: Falta de cubrición en los bordes: 12 % (máximo 5 %)")


func test_gatillo_suelto_o_fuera_de_la_pieza_no_cuenta() -> void:
	var c := _comprobador()
	c.registrar_telemetria(_muestra(0.0, -0.49, 0.24, false))
	c.registrar_telemetria(_muestra(0.1, 0.9, 0.9))
	assert_almost_eq(c.contorno_repasado(), 0.0, 1e-6)


# --- En la escena principal --------------------------------------------------------------

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_tutorial_bordes.json"
const RUTA_PROGRESO := "user://tests/progreso_tutorial_bordes.json"


func test_en_la_escena_el_contorno_y_la_linea_guia_con_la_bola_a_la_velocidad_correcta() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.segundos_cuenta_atras = 0.0
	GestorSesion.inicializar(config)
	GestorSesion.restablecer()
	var ficha := load(ControladorTutorial.RUTA_FICHA) as FichaTutorial
	var ruta_progreso := ficha.ruta_progreso
	ficha.ruta_progreso = RUTA_PROGRESO
	var ajustes := AjustesPintura.por_defecto()
	var resolucion := ajustes.resolucion_maxima_cpu
	ajustes.resolucion_maxima_cpu = 64
	var vista := SubViewport.new()
	vista.size = Vector2i(1280, 720)
	vista.own_world_3d = true
	add_child_autofree(vista)
	var principal: Node3D = ESCENA.instantiate()
	vista.add_child(principal)
	await wait_physics_frames(2)
	var tutorial := principal.get_node("Tutorial") as ControladorTutorial
	GestorSesion.establecer_alumno("Prueba Bordes")
	assert_true(tutorial.entrar())
	var k := tutorial.ficha.indice_de("bordes_primero")
	for anterior in range(k):
		tutorial.progreso.registrar_intento("Prueba Bordes", tutorial.ficha.pasos[anterior].id, true, {})
	tutorial.seleccionar_paso(k)
	assert_true(tutorial.empezar_paso(k))
	await wait_physics_frames(4)
	assert_eq(GestorSesion.estado, GestorSesion.ESTADO_PINTANDO)
	var bordes := tutorial.comprobador as ComprobadorTutorialBordes
	assert_not_null(bordes)
	assert_true(tutorial.guias.contorno.visible, "se ve el contorno sobre la pieza")
	assert_eq(tutorial.guias.contorno.tramos.size(), bordes.tramos.size())
	assert_true(tutorial.guias.linea.visible, "la línea guía…")
	assert_almost_eq(tutorial.linea_guia()["y_m"], bordes.altura_borde(1), 1e-5, "…por el borde de arriba")
	assert_gt(GestorSesion.velocidad_correcta_m_s(), 0.0)
	assert_almost_eq(tutorial.guias.ritmo.velocidad_m_s, GestorSesion.velocidad_correcta_m_s(), 1e-6,
		"la bola va a la velocidad correcta calculada con la física")
	# Sin transformación de prueba: la del puesto (la pieza montada).
	var puesto := principal.get("puesto") as PuestoPieza
	assert_eq(bordes.transformacion_inversa, puesto.obtener_pieza().global_transform.affine_inverse())
	GestorSesion.terminar_sesion(GestorSesion.MOTIVO_CANCELADA)
	tutorial.salir()
	ficha.ruta_progreso = ruta_progreso
	ajustes.resolucion_maxima_cpu = resolucion
	TareaSegundoPlano.esperar_todas()
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(RUTA_PROGRESO)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()
