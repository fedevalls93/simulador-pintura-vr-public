extends GutTest
## EstadoFeria (feria/estado_feria.gd): lo único que el modo feria guarda. Contador y mejor nota
## del día (se reinician cada día), y si el modo está activo (se recuerda al reiniciar).

const RUTA := "user://tests/estado_feria_prueba.cfg"

var _dia := "2026-11-14"


func before_each() -> void:
	DirAccess.remove_absolute(RUTA)
	_dia = "2026-11-14"


func after_all() -> void:
	DirAccess.remove_absolute(RUTA)


func _nuevo(ruta: String = RUTA) -> EstadoFeria:
	var estado := EstadoFeria.cargar(ruta)
	estado.fecha_hoy = func() -> String: return _dia
	return estado


func test_empieza_vacio_e_inactivo() -> void:
	var estado := _nuevo()
	assert_false(estado.activo)
	assert_eq(estado.visitantes_hoy(), 0)
	assert_eq(estado.mejor_nota_hoy(), EstadoFeria.SIN_NOTA)


func test_cuenta_visitantes_y_guarda_la_mejor_nota() -> void:
	var estado := _nuevo()
	estado.registrar_visitante()
	estado.registrar_visitante()
	assert_eq(estado.visitantes_hoy(), 2)
	assert_true(estado.registrar_nota(55), "la primera nota del día es la mejor")
	assert_false(estado.registrar_nota(40), "una nota menor no la supera")
	assert_false(estado.registrar_nota(55), "una igual tampoco: hace falta superarla")
	assert_true(estado.registrar_nota(80))
	assert_eq(estado.mejor_nota_hoy(), 80)


func test_las_notas_se_limitan_a_0_100() -> void:
	var estado := _nuevo()
	estado.registrar_nota(250)
	assert_eq(estado.mejor_nota_hoy(), 100)


func test_se_reinicia_cada_dia() -> void:
	var estado := _nuevo()
	estado.registrar_visitante()
	estado.registrar_nota(70)
	_dia = "2026-11-15"
	assert_eq(estado.visitantes_hoy(), 0, "otro día, contador a cero")
	assert_eq(estado.mejor_nota_hoy(), EstadoFeria.SIN_NOTA, "y sin mejor nota")
	estado.registrar_visitante()
	assert_eq(estado.visitantes_hoy(), 1)


func test_el_modo_activo_se_recuerda_aunque_cambie_el_dia() -> void:
	var estado := _nuevo()
	estado.establecer_activo(true)
	_dia = "2026-11-20"
	var recargado := _nuevo()
	assert_true(recargado.activo, "tras reiniciar la app sigue en modo feria")
	assert_eq(recargado.visitantes_hoy(), 0, "pero el contador es de otro día")


func test_lo_del_dia_se_recuerda_al_reiniciar() -> void:
	var estado := _nuevo()
	estado.registrar_visitante()
	estado.registrar_nota(66)
	var recargado := _nuevo()
	assert_eq(recargado.visitantes_hoy(), 1)
	assert_eq(recargado.mejor_nota_hoy(), 66)


func test_solo_guarda_activo_dia_visitantes_y_mejor_nota() -> void:
	var estado := _nuevo()
	estado.establecer_activo(true)
	estado.registrar_visitante()
	estado.registrar_nota(61)
	var fichero := ConfigFile.new()
	assert_eq(fichero.load(RUTA), OK)
	var claves := PackedStringArray()
	for seccion in fichero.get_sections():
		for clave in fichero.get_section_keys(seccion):
			claves.append("%s/%s" % [seccion, clave])
	claves.sort()
	assert_eq(claves, PackedStringArray(["feria/activo", "feria/dia", "feria/mejor_nota", "feria/visitantes"]),
			"nada personal: ni nombres ni informes")


func test_un_fichero_roto_no_rompe_el_arranque() -> void:
	DirAccess.make_dir_recursive_absolute(RUTA.get_base_dir())
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	f.store_string("esto no es un fichero de configuración [[[")
	f.close()
	var estado := _nuevo()
	assert_false(estado.activo)
	assert_eq(estado.visitantes_hoy(), 0)


func test_sin_ruta_no_guarda_nada() -> void:
	var estado := _nuevo("")
	estado.establecer_activo(true)
	estado.registrar_visitante()
	assert_false(FileAccess.file_exists(RUTA))
