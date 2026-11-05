class_name ColgadorPieza
extends SoportePieza
## Colgador para superficies de mando: dos postes con una barra alta de la que
## cuelga la pieza por sus herrajes de bisagra (un tirante y un gancho por herraje),
## como se cuelgan alerones y timones en la cabina para pintarlos por las dos caras.
##
## Usa de la pieza: puntos_sujecion_m (los ejes de los herrajes).

## Altura de la barra sobre el punto de sujeción más alto (m).
const ALTURA_BARRA_M := 0.35
## Distancia de cada poste a los extremos de la pieza (m).
const SEPARACION_POSTE_M := 0.22
## Radio del gancho (m).
const RADIO_GANCHO_M := 0.014


func tipo() -> StringName:
	return PiezaGenerada.SOPORTE_COLGADOR


func _construir(pieza: PiezaMontada) -> void:
	if pieza.puntos_sujecion_m.is_empty():
		push_error("ColgadorPieza: la pieza '%s' no tiene puntos de los que colgar." % pieza.ficha.id)
		return
	var caja := caja_en_puesto(pieza)
	var puntos: Array[Vector3] = []
	var y_barra := 0.0
	var z := 0.0
	for k in pieza.puntos_sujecion_m.size():
		var punto := punto_en_puesto(pieza, k)
		puntos.append(punto)
		y_barra = maxf(y_barra, punto.y + ALTURA_BARRA_M)
		z += punto.z / pieza.puntos_sujecion_m.size()
	var x_izquierda := caja.position.x - SEPARACION_POSTE_M
	var x_derecha := caja.end.x + SEPARACION_POSTE_M
	# Postes con pie en T y barra.
	for x in [x_izquierda, x_derecha]:
		_caja(Vector3(0.06, 0.04, 0.8), Vector3(x, 0.02, z), _acero)
		for extremo_pie in [-1.0, 1.0]:
			_caja(Vector3(0.09, 0.012, 0.09), Vector3(x, 0.006, z + extremo_pie * 0.36), _goma)
		_caja(Vector3(0.05, y_barra + 0.03, 0.05), Vector3(x, (y_barra + 0.03) * 0.5, z), _acero)
	_cilindro_entre(Vector3(x_izquierda, y_barra, z), Vector3(x_derecha, y_barra, z), 0.02, _acero)
	# Tirante y gancho por cada herraje.
	for punto in puntos:
		var arriba_gancho := punto + Vector3.UP * RADIO_GANCHO_M
		_cilindro_entre(Vector3(punto.x, y_barra, punto.z), arriba_gancho, 0.003, _acero)
		_anillo(punto, Vector3.BACK, RADIO_GANCHO_M, 0.0025, _mando)
