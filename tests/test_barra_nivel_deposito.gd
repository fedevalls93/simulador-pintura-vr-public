extends GutTest
## La barra de nivel del depósito de la pistola (gun/): pegada a la taza y paralela a su eje, se vacía según se gasta la pintura y es verde,
## amarilla o roja según lo que queda (umbrales de data/ajustes_pistola/). Sustituye al anillo de nivel que la mesa dibujaba en la boca de la
## taza. Solo se ve con el depósito limitado (con la preparación).

const ESCENA_PISTOLA := preload("res://gun/pistola.tscn")

var _ajustes: AjustesPistola
var _pistola: Pistola


func before_each() -> void:
	_ajustes = AjustesPistola.por_defecto()
	_pistola = ESCENA_PISTOLA.instantiate() as Pistola
	add_child_autofree(_pistola)


func _estado(ml: float, capacidad: float) -> EstadoRutina:
	var e := EstadoRutina.new()
	e.pedida = true
	e.deposito_ml = ml
	e.capacidad_deposito_ml = capacidad
	return e


func test_colores_por_umbral() -> void:
	assert_eq(_ajustes.validar(), PackedStringArray())
	assert_eq(BarraNivelDeposito.color_para(1.0, _ajustes), _ajustes.barra_nivel_color_verde, "lleno: verde")
	assert_eq(BarraNivelDeposito.color_para(_ajustes.barra_nivel_umbral_amarillo + 0.01, _ajustes), _ajustes.barra_nivel_color_verde)
	assert_eq(BarraNivelDeposito.color_para(_ajustes.barra_nivel_umbral_amarillo, _ajustes), _ajustes.barra_nivel_color_amarillo, "en el umbral: amarilla")
	assert_eq(BarraNivelDeposito.color_para(_ajustes.barra_nivel_umbral_rojo + 0.01, _ajustes), _ajustes.barra_nivel_color_amarillo)
	assert_eq(BarraNivelDeposito.color_para(_ajustes.barra_nivel_umbral_rojo, _ajustes), _ajustes.barra_nivel_color_rojo, "casi vacío: roja")
	assert_eq(BarraNivelDeposito.color_para(0.0, _ajustes), _ajustes.barra_nivel_color_rojo)


func test_sin_limite_no_se_ve_y_con_la_preparacion_se_ve_llena_y_verde() -> void:
	var barra := _pistola.barra_nivel()
	assert_not_null(barra)
	assert_false(barra.visible, "sin preparación (feria, tutorial): depósito sin límite, sin barra")
	EventBus.rutina_aplicada.emit(_estado(600.0, 600.0))
	assert_true(barra.visible)
	assert_almost_eq(barra.fraccion_dibujada(), 1.0, 0.001)
	assert_eq(barra.color_dibujado(), _ajustes.barra_nivel_color_verde)
	EventBus.rutina_aplicada.emit(EstadoRutina.new())
	assert_false(barra.visible, "otra vez sin límite: se oculta")


func test_se_vacia_al_gastar_y_cambia_de_color() -> void:
	EventBus.rutina_aplicada.emit(_estado(600.0, 600.0))
	var barra := _pistola.barra_nivel()
	_pistola.establecer_deposito_ml(240.0)
	assert_almost_eq(barra.fraccion_dibujada(), 0.4, 0.011)
	assert_eq(barra.color_dibujado(), _ajustes.barra_nivel_color_amarillo, "al 40 %: amarilla")
	_pistola.establecer_deposito_ml(60.0)
	assert_eq(barra.color_dibujado(), _ajustes.barra_nivel_color_rojo, "al 10 %: roja")
	_pistola.rellenar_deposito(1000.0)
	assert_almost_eq(_pistola.deposito_ml(), 600.0, 0.001, "rellenar no pasa de lleno")
	assert_eq(barra.color_dibujado(), _ajustes.barra_nivel_color_verde)


func test_paralela_al_eje_de_la_taza_y_pegada_a_ella() -> void:
	var barra := _pistola.barra_nivel()
	assert_eq(barra.get_parent().name, "PuntaBoquilla", "va con la pistola (en el sistema de la punta: y = eje de la taza)")
	assert_eq(barra.position, _ajustes.barra_nivel_centro_m)
	assert_true(barra.transform.basis.is_equal_approx(Basis.IDENTITY), "su largo va a lo largo de la y: paralela al eje de la taza")


func test_con_la_mesa_abierta_ensena_lo_que_se_vierte() -> void:
	var barra := _pistola.barra_nivel()
	_pistola.mostrar_nivel_mesa(300.0, 600.0)
	assert_true(barra.visible, "en la mesa se ve lo que se lleva vertido")
	assert_almost_eq(barra.fraccion_dibujada(), 0.5, 0.011)
	_pistola.mostrar_nivel_mesa(-1.0, 0.0)
	assert_false(barra.visible, "al cerrar la mesa vuelve a lo de la pistola (sin límite aquí)")
