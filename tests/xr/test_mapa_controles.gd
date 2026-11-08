extends GutTest
## Mapeo de los mandos y del teclado (data/controles/por_defecto.tres, MapaControles):
## que el de por defecto sea el pedido, que se espeje con la mano izquierda y que
## ningún botón haga dos cosas. Y el paso a paso del joystick (PasosEje).

const M := preload("res://xr/controles/mapa_controles.gd")

var _mapa: MapaControles


func before_each() -> void:
	_mapa = MapaControles.new()


func test_el_de_por_defecto_es_correcto() -> void:
	assert_eq(_mapa.validar(), PackedStringArray(), "data/controles/por_defecto.tres")


func test_mapeo_por_defecto_con_la_pistola_en_la_derecha() -> void:
	var d := M.MANO_DERECHA
	assert_eq(_mapa.entrada_de(M.ACCION_PINTAR, d), {"mano": &"derecha", "entrada": &"trigger"})
	assert_eq(_mapa.accion_de_boton(&"izquierda", &"menu_button", d), M.ACCION_PAUSA, "menú del mando izquierdo")
	assert_eq(_mapa.accion_de_boton(&"izquierda", &"ax_button", d), M.ACCION_MENU_MANO, "X")
	assert_eq(_mapa.accion_de_boton(&"izquierda", &"by_button", d), M.ACCION_AYUDAS, "Y")
	assert_eq(_mapa.accion_de_boton(&"izquierda", &"grip_click", d), M.ACCION_COGER_PANEL, "grip libre")
	assert_eq(_mapa.accion_de_boton(&"derecha", &"ax_button", d), M.ACCION_CAUDAL_MENOS, "A")
	assert_eq(_mapa.accion_de_boton(&"derecha", &"by_button", d), M.ACCION_CAUDAL_MAS, "B")
	assert_eq(_mapa.entrada_de(M.ACCION_DESPLAZAR, d), {"mano": &"izquierda", "entrada": &"primary"})
	assert_eq(_mapa.entrada_de(M.ACCION_GIRAR_PIEZA, d), {"mano": &"derecha", "entrada": &"primary"})
	assert_eq(_mapa.accion_de_boton(&"derecha", &"grip_click", d), &"", "el grip de la pistola no hace nada")


func test_zurdo_se_espeja_salvo_la_pausa() -> void:
	var i := M.MANO_IZQUIERDA
	assert_eq(_mapa.entrada_de(M.ACCION_PINTAR, i), {"mano": &"izquierda", "entrada": &"trigger"})
	assert_eq(_mapa.accion_de_boton(&"derecha", &"ax_button", i), M.ACCION_MENU_MANO, "A en la mano libre")
	assert_eq(_mapa.accion_de_boton(&"derecha", &"by_button", i), M.ACCION_AYUDAS)
	assert_eq(_mapa.accion_de_boton(&"derecha", &"grip_click", i), M.ACCION_COGER_PANEL)
	assert_eq(_mapa.accion_de_boton(&"izquierda", &"ax_button", i), M.ACCION_CAUDAL_MENOS, "X en la mano de la pistola")
	assert_eq(_mapa.entrada_de(M.ACCION_DESPLAZAR, i)["mano"], &"derecha")
	assert_eq(_mapa.entrada_de(M.ACCION_GIRAR_PIEZA, i)["mano"], &"izquierda")
	assert_eq(_mapa.accion_de_boton(&"izquierda", &"menu_button", i), M.ACCION_PAUSA,
			"la Pico 4 solo tiene botón de menú en el mando izquierdo")


func test_teclas_de_escritorio() -> void:
	assert_eq(_mapa.accion_de_tecla(KEY_ESCAPE), M.ACCION_PAUSA)
	assert_eq(_mapa.accion_de_tecla(KEY_TAB), M.ACCION_MENU_MANO)
	assert_eq(_mapa.accion_de_tecla(KEY_C), M.ACCION_AYUDAS)
	assert_eq(_mapa.accion_de_tecla(KEY_1), M.ACCION_CAUDAL_MENOS)
	assert_eq(_mapa.accion_de_tecla(KEY_2), M.ACCION_CAUDAL_MAS)
	assert_eq(_mapa.accion_de_tecla(KEY_5), M.ACCION_PRESION_MENOS)
	assert_true(_mapa.usa_raton_central(M.ACCION_COGER_PANEL))
	assert_eq(_mapa.teclas_eje(M.ACCION_DESPLAZAR), [KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_UP] as Array[Key])
	assert_eq(_mapa.teclas_eje(M.ACCION_GIRAR_PIEZA)[0], KEY_Z)
	assert_eq(_mapa.accion_de_tecla(KEY_LEFT), &"", "las flechas son un joystick, no un botón")
	assert_string_contains(_mapa.texto_teclas(), "Escape: Menú de pausa")


func test_detecta_botones_repetidos_y_errores() -> void:
	var config := (ConfiguracionControles.por_defecto()).duplicate(true) as ConfiguracionControles
	var mala := AsignacionControl.new()
	mala.accion = &"otra"
	mala.mano = &"libre"
	mala.entrada_xr = &"ax_button"
	mala.teclas = PackedStringArray(["Tab", "TeclaQueNoExiste"])
	config.asignaciones.append(mala)
	var errores := MapaControles.new(config).validar()
	assert_true(Array(errores).any(func(e: String) -> bool: return e.contains("mismo botón")), str(errores))
	assert_true(Array(errores).any(func(e: String) -> bool: return e.contains("TeclaQueNoExiste")), str(errores))
	assert_true(Array(errores).any(func(e: String) -> bool: return e.contains("'Tab'")), str(errores))


func test_falta_una_accion_obligatoria() -> void:
	var config := (ConfiguracionControles.por_defecto()).duplicate(true) as ConfiguracionControles
	config.asignaciones = config.asignaciones.filter(
			func(a: AsignacionControl) -> bool: return a.accion != M.ACCION_PAUSA)
	assert_true(Array(MapaControles.new(config).validar()).any(
			func(e: String) -> bool: return e.contains("'pausa'")))


func test_zona_muerta() -> void:
	var zona := _mapa.configuracion.zona_muerta_joystick
	assert_eq(_mapa.aplicar_zona_muerta(Vector2(zona * 0.9, -zona * 0.5)), Vector2.ZERO)
	assert_almost_eq(_mapa.aplicar_zona_muerta(Vector2(1.0, 0.0)).x, 1.0, 0.0001)


func test_pasos_del_joystick_con_repeticion() -> void:
	var pasos := PasosEje.new(0.6, 0.4, 0.1)
	assert_eq(pasos.actualizar(0.3, 0.016), 0, "poco inclinado: nada")
	assert_eq(pasos.actualizar(0.9, 0.016), 1, "al inclinarlo: un paso")
	assert_eq(pasos.actualizar(0.9, 0.2), 0, "mantenido: espera")
	assert_eq(pasos.actualizar(0.9, 0.25), 1, "tras la espera, repite")
	assert_eq(pasos.actualizar(0.9, 0.05), 0)
	assert_eq(pasos.actualizar(0.9, 0.06), 1, "y sigue repitiendo")
	assert_eq(pasos.actualizar(0.0, 0.016), 0)
	assert_eq(pasos.actualizar(-1.0, 0.016), -1, "al otro lado")
