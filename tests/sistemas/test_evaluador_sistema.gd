extends GutTest
## Nota de un sistema de pintado (EvaluadorSistema): cada capa contra su espesor, el conjunto
## (suma del espesor seco de las capas) contra el total del sistema, los errores de orden y
## tiempos según el nivel (Fácil solo avisa, Difícil resta) y el informe JSON + CSV + PNG.

const CARPETA := "user://tests/informes_sistemas"
const Practica := preload("res://tests/sistemas/test_practica_sistema.gd")


func after_each() -> void:
	_borrar(CARPETA)


func _borrar(ruta: String) -> void:
	var dir := DirAccess.open(ruta)
	if dir == null:
		return
	for sub in dir.get_directories():
		_borrar(ruta.path_join(sub))
	for f in dir.get_files():
		dir.remove(f)
	DirAccess.remove_absolute(ruta)


## Resultado de capa con un mapa de 20 × 10 texels (1 × 0,5 m) y el espesor seco uniforme.
static func _resultado_capa(seco_um: float, nota: float) -> ResultadoEvaluacionCompleto:
	var r := ResultadoEvaluacionCompleto.new()
	r.nota = nota
	r.nota_maxima = 10.0
	r.espesor_medio_um = seco_um
	r.porcentaje_en_tolerancia = 100.0
	r.mapa = MapaEspesor.crear(20, 10, Vector2(1.0, 0.5), 1.0)
	r.espesor_seco_um.resize(r.mapa.num_texels())
	r.espesor_seco_um.fill(seco_um)
	r.mapa.humedo_um = r.espesor_seco_um.duplicate()
	r.mapa_calor = Image.create(20, 10, false, Image.FORMAT_RGBA8)
	return r


func _contexto(dificultad: String) -> Dictionary:
	var pieza := Fichas.pieza("panel_plano")
	var criterios := Fichas.criterios_con_dificultad(pieza.criterios_evaluacion_id, dificultad)
	return {"id_sesion": "prueba_sistema", "alumno": "Luis Gómez", "modo": "examen", "fecha_iso": "2026-11-11T10:00:00",
		"pieza": pieza, "criterios": criterios, "criterios_sistema": Fichas.criterios_sistema(),
		"perfil_dificultad": Fichas.dificultad(dificultad)}


## Las tres capas del sistema de prueba (20 µm cada una) aplicadas con su espesor y nota 8.
func _practica_completa(con_errores: bool) -> PracticaSistema:
	var p := PracticaSistema.new(Practica.sistema_prueba(), Fichas.criterios_sistema())
	var orden := [0, 2, 1] if con_errores else [0, 1, 2]
	for k: int in orden:
		p.empezar_capa(k)
		p.registrar_pulverizado()
		p.avanzar(10.0)
		p.registrar_pulverizado()
		p.terminar_mano()
		p.avanzar(10.0 if con_errores else 400.0)
		p.registrar_pulverizado()
		p.terminar_capa()
		p.guardar_resultado(k, _resultado_capa(20.0, 8.0))
		p.avanzar(10.0 if con_errores else 1000.0)
	return p


func test_criterios_de_data_validos() -> void:
	assert_eq(Fichas.criterios_sistema().validar(), PackedStringArray())
	for perfil in Fichas.dificultades():
		assert_eq(perfil.validar(), PackedStringArray(), perfil.id)
	assert_almost_eq(Fichas.dificultad("facil").factor_penalizacion_orden_tiempos, 0.0, 1e-6, "Fácil solo avisa")
	assert_gt(Fichas.dificultad("dificil").factor_penalizacion_orden_tiempos, 0.0, "Difícil resta")


func test_sistema_bien_hecho() -> void:
	var r := EvaluadorSistema.evaluar(_practica_completa(false), _contexto("medio"))
	assert_not_null(r)
	assert_eq(r.capas.size(), 3)
	assert_almost_eq(r.nota_capas, 8.0, 1e-4, "media de las capas")
	assert_almost_eq(float(r.conjunto["medio_um"]), 60.0, 1e-3, "espesor total = suma de las capas")
	assert_almost_eq(float(r.conjunto["en_tolerancia_pct"]), 100.0, 1e-3)
	assert_almost_eq(r.nota_conjunto, 10.0, 1e-3, "total en tolerancia y uniforme")
	assert_eq(r.errores.size(), 0)
	var cs := Fichas.criterios_sistema()
	var pesos := cs.pesos_normalizados()
	assert_almost_eq(r.nota, float(pesos["capas"]) * 8.0 + float(pesos["conjunto"]) * 10.0, 1e-3)
	assert_not_null(r.mapa_calor, "mapa de calor del conjunto sobre la pieza")
	assert_not_null(r.mapa_calor_de(0), "y el de cada capa")
	assert_not_null(r.resultado_conjunto)
	assert_almost_eq(r.resultado_conjunto.nota, r.nota, 1e-6)
	var suma := 0.0
	for d in r.descuentos:
		suma += float(d["puntos"])
	assert_almost_eq(suma, cs.nota_maxima - r.nota, 1e-3, "los descuentos explican la nota")


func test_capa_fuera_de_tolerancia_baja_el_conjunto() -> void:
	var p := _practica_completa(false)
	# La capa 2 casi sin pintura: el total queda corto (42 µm; en Difícil, la tolerancia es 45–75).
	p.guardar_resultado(1, _resultado_capa(2.0, 1.0))
	var r := EvaluadorSistema.evaluar(p, _contexto("dificil"))
	assert_almost_eq(float(r.conjunto["medio_um"]), 42.0, 1e-3)
	assert_lt(float(r.conjunto["en_tolerancia_pct"]), 1.0)
	assert_lt(r.nota_conjunto, 5.0)
	assert_almost_eq(r.nota_capas, (8.0 + 1.0 + 8.0) / 3.0, 1e-3)


func test_errores_de_orden_y_tiempos_solo_avisan_en_facil_y_restan_en_dificil() -> void:
	var facil := EvaluadorSistema.evaluar(_practica_completa(true), _contexto("facil"))
	var dificil := EvaluadorSistema.evaluar(_practica_completa(true), _contexto("dificil"))
	var bien := EvaluadorSistema.evaluar(_practica_completa(false), _contexto("dificil"))
	var tipos := {}
	for e in dificil.errores:
		tipos[e["tipo"]] = true
	assert_true(tipos.has(CriteriosSistema.ERROR_ORDEN), "orden")
	assert_true(tipos.has(CriteriosSistema.ERROR_ESPERA), "espera")
	assert_true(tipos.has(CriteriosSistema.ERROR_OREO_MANOS), "oreo")
	assert_eq(facil.errores.size(), dificil.errores.size(), "en Fácil también salen en el informe…")
	assert_almost_eq(facil.puntos_errores, 0.0, 1e-6, "…pero no restan")
	for e in facil.errores:
		assert_true(bool(e["solo_aviso"]))
	assert_gt(dificil.puntos_errores, 0.0, "en Difícil restan")
	assert_almost_eq(dificil.nota, bien.nota - dificil.puntos_errores, 1e-3)
	var motivos := PackedStringArray()
	for d in dificil.descuentos:
		motivos.append(str(d["motivo"]))
	assert_string_contains(" | ".join(motivos), "riesgo de levantado", "la causa sale en los descuentos")


func test_informe_json_csv_y_png_por_capa_y_global() -> void:
	var r := EvaluadorSistema.evaluar(_practica_completa(true), _contexto("dificil"))
	var rutas := ExportadorInformeSistema.exportar(r, CARPETA)
	assert_eq(int(rutas["error"]), OK)
	for clave in ["json", "csv", "png"]:
		assert_true(FileAccess.file_exists(rutas[clave]), clave)
	assert_eq((rutas["png_capas"] as Array).size(), 3, "un PNG por capa")
	for ruta in rutas["png_capas"]:
		assert_true(FileAccess.file_exists(ruta), ruta)
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(rutas["json"]))
	assert_eq(str(datos["tipo"]), "sistema")
	assert_eq((datos["capas"] as Array).size(), 3)
	assert_eq((datos["errores"] as Array).size(), r.errores.size())
	assert_true(datos["conjunto"].has("medio_um"))
	var csv := FileAccess.get_file_as_string(rutas["csv"])
	assert_string_contains(csv, "capa 1: Base bicapa (color)")
	assert_string_contains(csv, ": orden de capas;qué pasó;Aplicaste «Barniz 2K» antes que")
	assert_string_contains(csv, ": oreo entre manos;")
	assert_string_contains(csv, "riesgo de levantado")
	assert_string_contains(csv, "conjunto;espesor total medio")
