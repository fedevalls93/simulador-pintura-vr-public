extends GutTest
## Informe exportable (JSON + CSV + PNG), histórico de intentos por alumno y
## mapa de calor.

const Fabrica := preload("res://tests/evaluacion/fabrica_sesiones.gd")

var _carpeta := ""


func before_each() -> void:
	_carpeta = "user://pruebas_informes_%d" % Time.get_ticks_usec()


func after_each() -> void:
	_borrar(ProjectSettings.globalize_path(_carpeta))


func _resultado() -> ResultadoEvaluacionCompleto:
	var mapa := Fabrica.mapa_uniforme(20.0)
	Fabrica.rellenar(mapa, Rect2i(40, 20, 5, 5), 50.0)
	var sesion := Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas()))
	sesion.alumno = "María José Núñez"
	sesion.intento = 0
	return Evaluador.evaluar(sesion, mapa)


func test_exporta_json_csv_png_e_historial() -> void:
	var r := _resultado()
	var rutas := ExportadorInforme.exportar(r, _carpeta)
	assert_eq(rutas["error"], OK)
	for clave: String in ["json", "csv", "png", "historial"]:
		assert_true(FileAccess.file_exists(rutas[clave]), "debe existir el %s" % clave)
	assert_string_contains(String(rutas["json"]), "/maria_jose_nunez/")
	assert_string_contains(String(rutas["json"]), "intento_001_panel_prueba_20261104_102030")

	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(rutas["json"]))
	assert_true(datos is Dictionary, "el JSON debe leerse")
	if not datos is Dictionary:
		return
	assert_eq(datos["alumno"], "María José Núñez")
	assert_eq(int(datos["intento"]), 1)
	assert_eq(datos["pieza_id"], "panel_prueba")
	assert_eq(datos["producto_id"], "producto_prueba")
	assert_eq(datos["fecha_iso"], "2026-11-04T10:20:30")
	assert_almost_eq(float(datos["nota"]), r.nota, 0.001)
	assert_eq(datos["nivel"], r.nivel)
	assert_gt(datos["defectos"].size(), 0)
	assert_gt(datos["recomendaciones"].size(), 0)

	var csv := FileAccess.get_file_as_string(rutas["csv"])
	var bytes := FileAccess.get_file_as_bytes(rutas["csv"])
	assert_eq(Array(bytes.slice(0, 3)), [0xEF, 0xBB, 0xBF], "BOM para que Excel lea las tildes")
	assert_string_contains(csv, "nota;nota;%s;sobre 10" % FormatoEs.num(r.nota, 2))
	assert_string_contains(csv, "defecto 1;descuelgue;")
	assert_string_contains(csv, "recomendación 1;;")

	var imagen := Image.load_from_file(ProjectSettings.globalize_path(rutas["png"]))
	assert_not_null(imagen)
	if imagen != null:
		assert_gt(imagen.get_width(), MapaCalor.LADO_MAXIMO_MAPA, "mapa + leyenda")


func test_historial_cuenta_los_intentos() -> void:
	assert_eq(ExportadorInforme.siguiente_intento(_carpeta, "María José Núñez"), 1)
	ExportadorInforme.exportar(_resultado(), _carpeta)
	var segundo := _resultado()
	segundo.fecha_iso = "2026-11-04T11:00:00"
	ExportadorInforme.exportar(segundo, _carpeta)
	assert_eq(segundo.intento, 2, "el segundo informe es el intento 2")
	var historial := ExportadorInforme.leer_historial(_carpeta, "María José Núñez")
	assert_eq(historial.size(), 2)
	assert_eq(historial[0]["intento"], "1")
	assert_eq(historial[1]["intento"], "2")
	assert_eq(historial[1]["nivel"], segundo.nivel)
	assert_eq(historial[1]["informe"], "intento_002_panel_prueba_20261104_110000.json")
	assert_eq(ExportadorInforme.siguiente_intento(_carpeta, "maría josé núñez"), 3, "mismo alumno aunque cambien mayúsculas")
	# Otro alumno empieza de cero.
	assert_eq(ExportadorInforme.siguiente_intento(_carpeta, "Otro Alumno"), 1)


func test_el_informe_dice_si_era_aprendizaje_o_examen() -> void:
	var sesion := Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas()))
	sesion.alumno = "Alumno Examen"
	sesion.modo = "examen"
	var r := Evaluador.evaluar(sesion, Fabrica.mapa_uniforme(20.0))
	assert_eq(r.modo, "examen")
	var rutas := ExportadorInforme.exportar(r, _carpeta)
	assert_eq(rutas["error"], OK)
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(rutas["json"]))
	assert_eq((datos as Dictionary).get("modo"), "examen", "el JSON lleva el modo")
	assert_string_contains(FileAccess.get_file_as_string(rutas["csv"]), "identificación;modo;examen (sin ayudas)")
	var historial := ExportadorInforme.leer_historial(_carpeta, "Alumno Examen")
	assert_eq(historial.size(), 1)
	assert_eq(historial[0].get("modo"), "examen", "el histórico del alumno lleva el modo")


func test_un_historial_antiguo_gana_la_columna_del_modo() -> void:
	var carpeta := ExportadorInforme.carpeta_alumno(_carpeta, "Alumno Antiguo")
	DirAccess.make_dir_recursive_absolute(carpeta)
	var antiguas := ExportadorInforme.COLUMNAS_HISTORIAL.slice(0, ExportadorInforme.COLUMNAS_HISTORIAL.size() - 1)
	var fichero := FileAccess.open(carpeta.path_join(ExportadorInforme.NOMBRE_HISTORIAL), FileAccess.WRITE)
	fichero.store_string(ExportadorInforme.BOM + ";".join(PackedStringArray(antiguas)) + "\n")
	fichero.store_string("1;2026-11-01T09:00:00;panel_prueba;producto_prueba;5;10;apto;20;80;0;0;17;0,4;3;50;60;10;0;viejo.json\n")
	fichero.close()
	var sesion := Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas()))
	sesion.alumno = "Alumno Antiguo"
	sesion.intento = 0
	sesion.modo = "aprendizaje"
	ExportadorInforme.exportar(Evaluador.evaluar(sesion, Fabrica.mapa_uniforme(20.0)), _carpeta)
	var historial := ExportadorInforme.leer_historial(_carpeta, "Alumno Antiguo")
	assert_eq(historial.size(), 2)
	assert_eq(historial[0].get("informe"), "viejo.json", "las filas antiguas se conservan")
	assert_eq(historial[1].get("intento"), "2")
	assert_eq(historial[1].get("modo"), "aprendizaje")


func test_nombre_seguro() -> void:
	assert_eq(ExportadorInforme.nombre_seguro("María José Núñez"), "maria_jose_nunez")
	assert_eq(ExportadorInforme.nombre_seguro("  ../../etc  "), "etc")
	assert_eq(ExportadorInforme.nombre_seguro(""), "sin_nombre")


func test_csv_con_separador_dentro_de_un_texto() -> void:
	var linea := ExportadorInforme._linea_csv(["a;b", "dice \"hola\"", "c"])
	assert_eq(linea, "\"a;b\";\"dice \"\"hola\"\"\";c")
	var campos := ExportadorInforme._partir_csv(linea)
	assert_eq(Array(campos), ["a;b", "dice \"hola\"", "c"])


func test_colores_del_mapa_de_calor() -> void:
	var u := {"objetivo": 20.0, "minimo": 15.0, "maximo": 25.0, "sin_cubrir": 2.0, "descuelgue": 40.0}
	var sin_cubrir := MapaCalor.color_de(0.0, u)
	var bien := MapaCalor.color_de(20.0, u)
	var descuelgue := MapaCalor.color_de(50.0, u)
	assert_gt(sin_cubrir.b, sin_cubrir.r, "sin cubrir: azul")
	assert_almost_eq(bien.r, bien.b, 0.05, "en el objetivo: gris neutro")
	assert_gt(bien.v, 0.8, "en el objetivo: claro")
	assert_gt(descuelgue.r, descuelgue.b, "descuelgue: rojo")


func test_mapa_de_calor_sobre_la_pieza_en_uv() -> void:
	var r := _resultado()
	assert_not_null(r.mapa_calor)
	var uv := r.mapa_calor
	assert_eq(uv.get_size(), Vector2i(100, 50), "un píxel por texel del mapa, en el espacio UV de la pieza")
	var mancha := uv.get_pixel(42, 22)
	var bien := uv.get_pixel(80, 40)
	assert_gt(mancha.r, mancha.b + 0.2, "la mancha de 50 µm se ve roja")
	assert_almost_eq(bien.r, bien.b, 0.05, "lo que está a 20 µm se ve neutro")
	assert_almost_eq(bien.a, 1.0, 0.001, "opaco sobre la pieza")


func test_mapa_de_calor_transparente_fuera_de_la_pieza() -> void:
	var mapa := Fabrica.mapa_uniforme(20.0)
	for i in 100:
		mapa.area_m2[i] = 0.0  # primeras dos filas: hueco del atlas UV
	var r := Evaluador.evaluar(Fabrica.sesion(Fabrica.zigzag(Fabrica.alturas_buenas())), mapa)
	assert_almost_eq(r.mapa_calor.get_pixel(10, 0).a, 0.0, 0.001)
	assert_almost_eq(r.mapa_calor.get_pixel(10, 10).a, 1.0, 0.001)


func test_imagen_del_informe_pinta_cada_zona_con_su_color() -> void:
	var r := _resultado()
	assert_not_null(r.imagen_informe)
	var imagen := r.imagen_informe
	# El mapa empieza en (MARGEN, MARGEN + alto del título) y mide 512 × 256 (panel de 1 × 0,5 m).
	var origen := Vector2i(MapaCalor.MARGEN, MapaCalor.MARGEN + 7 * MapaCalor.ESCALA_TEXTO + MapaCalor.MARGEN)
	var en_descuelgue := imagen.get_pixelv(origen + Vector2i(roundi(41.5 * 5.12), roundi(22.5 * 5.12)))
	var en_tolerancia := imagen.get_pixelv(origen + Vector2i(roundi(80.0 * 5.12), roundi(40.0 * 5.12)))
	assert_gt(en_descuelgue.r, en_descuelgue.b + 0.2, "la mancha de 50 µm se ve roja")
	assert_almost_eq(en_tolerancia.r, en_tolerancia.b, 0.05, "lo que está a 20 µm se ve neutro")


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for fichero in dir.get_files():
		dir.remove(fichero)
	DirAccess.remove_absolute(ruta)
