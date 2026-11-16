extends GutTest
## El depósito de la pistola con la rutina de preparación (fase 3d, decisión 4): lo que mezcla el alumno pasa al depósito; si se acaba,
## la pistola echa solo aire (la telemetría lo dice y el caudal es 0); se rellena con el reloj en marcha; colgada de su gancho no
## sale pintura; sin la rutina el depósito no tiene límite.

const ESCENA := preload("res://gun/pistola.tscn")
const DT := 1.0 / 90.0


class FuenteFalsa:
	extends RefCounted
	var apertura: float = 1.0

	func obtener_apertura_gatillo() -> float:
		return apertura


var _pistola: Pistola
var _fuente := FuenteFalsa.new()


func before_each() -> void:
	_pistola = ESCENA.instantiate() as Pistola
	_pistola.ficha_pistola = Fichas.pistola("hvlp_gravedad_1_3")
	add_child_autofree(_pistola)
	_pistola.set_physics_process(false)
	_pistola.establecer_fuente_entrada(_fuente)


func _disparar(segundos: float) -> Dictionary:
	var emitido := 0.0
	var sin_pintura_s := 0.0
	for k in roundi(segundos / DT):
		var m := _pistola.procesar_muestra(DT)
		emitido += m.caudal_ml_min / 60.0 * DT
		if m.sin_pintura:
			sin_pintura_s += DT
	return {"emitido": emitido, "sin_pintura_s": sin_pintura_s}


func test_sin_la_rutina_el_deposito_no_tiene_limite() -> void:
	assert_lt(_pistola.deposito_ml(), 0.0)
	var r := _disparar(10.0)
	assert_gt(r["emitido"], 1.0)
	assert_eq(r["sin_pintura_s"], 0.0)
	assert_false(_pistola.deposito_vacio())


func test_el_deposito_se_gasta_con_lo_que_sale_y_al_acabarse_sale_solo_aire() -> void:
	_pistola.establecer_deposito_ml(5.0)
	watch_signals(_pistola)
	var r := _disparar(20.0)
	assert_almost_eq(r["emitido"], 5.0, 0.2, "sale como mucho lo que había en el depósito")
	assert_true(_pistola.deposito_vacio())
	assert_signal_emitted(_pistola, "deposito_vaciado")
	assert_gt(r["sin_pintura_s"], 5.0, "con el gatillo apretado y el depósito vacío, la telemetría dice que sale solo aire")
	var m := _pistola.procesar_muestra(DT)
	assert_true(m.gatillo_pulsado, "el alumno sigue apretando el gatillo")
	assert_eq(m.caudal_ml_min, 0.0)
	assert_true(m.sin_pintura)


func test_con_el_gatillo_suelto_no_se_gasta() -> void:
	_pistola.establecer_deposito_ml(5.0)
	_fuente.apertura = 0.0
	_disparar(5.0)
	assert_almost_eq(_pistola.deposito_ml(), 5.0, 0.0001)
	_fuente.apertura = 1.0


func test_rellenar_con_el_reloj_en_marcha_vuelve_a_dar_pintura() -> void:
	_pistola.establecer_deposito_ml(1.0)
	_disparar(10.0)
	assert_true(_pistola.deposito_vacio())
	EventBus.deposito_rellenado.emit(8.0, 14.0)
	assert_false(_pistola.deposito_vacio())
	var r := _disparar(20.0)
	assert_almost_eq(r["emitido"], 8.0, 0.2)


func test_rellenar_un_deposito_sin_limite_no_hace_nada() -> void:
	_pistola.rellenar_deposito(10.0)
	assert_lt(_pistola.deposito_ml(), 0.0)


func test_la_rutina_aplicada_pone_el_deposito_y_sin_rutina_lo_quita() -> void:
	var estado := EstadoRutina.new()
	estado.pedida = true
	estado.deposito_ml = 12.0
	EventBus.rutina_aplicada.emit(estado)
	assert_eq(_pistola.deposito_ml(), 12.0)
	EventBus.rutina_aplicada.emit(EstadoRutina.new())
	assert_lt(_pistola.deposito_ml(), 0.0, "una rutina no pedida deja el depósito sin límite")


func test_colgada_de_su_gancho_no_sale_pintura_aunque_se_apriete_el_gatillo() -> void:
	_pistola.establecer_colgada(true)
	var r := _disparar(2.0)
	assert_eq(r["emitido"], 0.0)
	_pistola.establecer_colgada(false)
	_fuente.apertura = 0.0
	_disparar(0.2)
	_fuente.apertura = 1.0
	assert_gt(_disparar(1.0)["emitido"], 0.0, "descolgada vuelve a pintar")
