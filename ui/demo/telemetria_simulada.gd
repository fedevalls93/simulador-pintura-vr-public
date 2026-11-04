extends Node
## SOLO PARA LA ESCENA DE PRUEBA ui/demo/prueba_flujo.tscn.
##
## Mientras no existan gun/ y paint/, simula una pistola que barre la pieza en
## zigzag para que se puedan ver en escritorio las ayudas en directo y el panel
## del profesor. Emite en el EventBus lo mismo que emitirá gun/ (telemetría y
## gatillo) y paint/ (pintura aplicada). La escena principal no lo usa.

## Los valores de pintura salen de las fichas: distancia y velocidad en el centro
## de los rangos óptimos de los criterios (la distancia oscila hasta los límites
## aceptables), caudal y eficiencia de la ficha de la pistola.
## Separación entre pasadas del zigzag (m); solo mueve la pistola simulada.
@export var separacion_pasadas_m: float = 0.1

var _tiempo_s: float = 0.0
var _gatillo: bool = false
var _anterior: Vector3 = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if GestorSesion.estado != GestorSesion.ESTADO_PINTANDO or GestorSesion.pieza == null:
		_tiempo_s = 0.0
		_gatillo = false
		return
	var puesto := get_tree().get_first_node_in_group(PuestoPieza.GRUPO) as Node3D
	if puesto == null:
		return
	var criterios := Fichas.criterios(GestorSesion.pieza.criterios_evaluacion_id)
	var pistola: FichaPistola = GestorSesion.pistola
	if criterios == null or pistola == null:
		return
	var distancia_m := (criterios.distancia_optima_min_m + criterios.distancia_optima_max_m) * 0.5
	var oscilacion_distancia_m := (criterios.distancia_aceptable_max_m - criterios.distancia_aceptable_min_m) * 0.4
	var velocidad_pasada_m_s := (criterios.velocidad_optima_min_m_s + criterios.velocidad_optima_max_m_s) * 0.5
	var caudal_ml_min := pistola.caudal_maximo_ml_min
	_tiempo_s += delta
	var medidas := GestorSesion.pieza.dimensiones_m
	var recorrido := medidas.x + 0.2
	var tramo := floori(_tiempo_s * velocidad_pasada_m_s / recorrido)
	var fase := fmod(_tiempo_s * velocidad_pasada_m_s, recorrido) / recorrido
	var x := lerpf(-recorrido * 0.5, recorrido * 0.5, fase if tramo % 2 == 0 else 1.0 - fase)
	var filas := maxi(1, floori(medidas.y / separacion_pasadas_m))
	var y := medidas.y * 0.5 - separacion_pasadas_m * (0.5 + tramo % filas)
	var distancia := distancia_m + oscilacion_distancia_m * sin(_tiempo_s * 1.7)
	var altura := float(puesto.get("altura_m"))
	var centro := puesto.global_transform * Vector3(0.0, altura, 0.0)
	var boquilla := centro + puesto.global_basis * Vector3(x, y, medidas.z * 0.5 + distancia)
	var sobre_pieza := absf(x) <= medidas.x * 0.5

	var muestra := TelemetriaPistola.new()
	muestra.tiempo_s = GestorSesion.tiempo_pintando_s
	muestra.posicion_boquilla_m = boquilla
	muestra.direccion = -puesto.global_basis.z
	muestra.velocidad_m_s = (boquilla - _anterior) / delta if _anterior != Vector3.ZERO else Vector3.ZERO
	_anterior = boquilla
	var pulsado := absf(x) <= medidas.x * 0.5 + 0.06
	muestra.gatillo_pulsado = pulsado
	muestra.apertura_gatillo = 1.0 if pulsado else 0.0
	muestra.caudal_ml_min = caudal_ml_min if pulsado else 0.0
	muestra.apunta_a_pieza = sobre_pieza
	muestra.distancia_superficie_m = distancia
	muestra.angulo_normal_grados = criterios.angulo_maximo_grados * (0.5 + 0.4 * sin(_tiempo_s * 0.9))
	if pulsado != _gatillo:
		_gatillo = pulsado
		EventBus.gatillo_cambiado.emit(pulsado, muestra)
	EventBus.telemetria_pistola_actualizada.emit(muestra)
	if pulsado:
		var emitido := caudal_ml_min * delta / 60.0
		EventBus.pintura_aplicada.emit(muestra, emitido, emitido * pistola.eficiencia_transferencia_base if sobre_pieza else 0.0)
