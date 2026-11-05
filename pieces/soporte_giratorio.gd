class_name SoporteGiratorio
extends SoportePieza
## Soporte giratorio para secciones de fuselaje: dos torres, una a cada lado, con
## un eje que entra por los extremos del tramo y una cruceta que lo sujeta por
## dentro del revestimiento. En el taller se gira con el volante para pintar la
## otra mitad (aquí la sección no gira durante la práctica).
##
## Usa de la pieza: puntos_sujecion_m (los dos extremos del eje) y radio_sujecion_m.

## Distancia de cada torre al extremo del tramo (m).
const SEPARACION_TORRE_M := 0.18
## Lo que entra la cruceta dentro del tramo (m).
const ENTRADA_CRUCETA_M := 0.03


func tipo() -> StringName:
	return PiezaGenerada.SOPORTE_GIRATORIO


func _construir(pieza: PiezaMontada) -> void:
	if pieza.puntos_sujecion_m.size() < 2:
		push_error("SoporteGiratorio: la pieza '%s' no tiene los dos extremos del eje." % pieza.ficha.id)
		return
	var radio := maxf(pieza.radio_sujecion_m - 0.005, 0.05)
	for k in 2:
		var extremo := punto_en_puesto(pieza, k)
		var lado := -1.0 if k == 0 else 1.0
		var x_torre := extremo.x + lado * SEPARACION_TORRE_M
		var y_eje := extremo.y
		var z := extremo.z
		# Base en H y columna.
		_caja(Vector3(0.08, 0.04, 0.9), Vector3(x_torre, 0.02, z), _acero)
		_caja(Vector3(0.36, 0.04, 0.08), Vector3(x_torre, 0.02, z), _acero)
		for extremo_pie in [-1.0, 1.0]:
			_caja(Vector3(0.1, 0.012, 0.1), Vector3(x_torre, 0.006, z + extremo_pie * 0.4), _goma)
		_caja(Vector3(0.08, y_eje + 0.06, 0.08), Vector3(x_torre, (y_eje + 0.06) * 0.5, z), _acero)
		# Cojinete, eje y cruceta dentro del tramo.
		_cilindro_entre(Vector3(x_torre - 0.06, y_eje, z), Vector3(x_torre + 0.06, y_eje, z), 0.06, _acero)
		var x_cruceta := extremo.x - lado * ENTRADA_CRUCETA_M
		_cilindro_entre(Vector3(x_torre, y_eje, z), Vector3(x_cruceta, y_eje, z), 0.025, _acero)
		for brazo in 4:
			var angulo := PI * 0.25 + PI * 0.5 * brazo
			var direccion := Vector3(0.0, sin(angulo), cos(angulo))
			var centro := Vector3(x_cruceta, y_eje, z)
			_cilindro_entre(centro, centro + direccion * (radio - 0.01), 0.018, _acero)
			_caja(Vector3(0.05, 0.01, 0.05), centro + direccion * (radio - 0.005), _goma,
				Basis(Vector3.RIGHT, direccion, Vector3.RIGHT.cross(direccion)))
		# Volante para girar la sección (solo en la torre derecha).
		if lado > 0.0:
			var centro_volante := Vector3(x_torre + 0.1, y_eje, z)
			_cilindro_entre(Vector3(x_torre, y_eje, z), centro_volante, 0.015, _acero)
			_anillo(centro_volante, Vector3.RIGHT, 0.16, 0.012, _mando)
			for radio_volante in 3:
				var angulo := TAU * radio_volante / 3.0
				_cilindro_entre(centro_volante,
					centro_volante + Vector3(0.0, sin(angulo), cos(angulo)) * 0.16, 0.008, _mando)
