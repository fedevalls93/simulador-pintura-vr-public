class_name CicloCompresor
extends RefCounted
## Cálculo puro (sin nodos) del compresor de calderín que da aire a la cabina.
##
## El calderín (0 = presión de arranque, 1 = presión de parada) se vacía con el
## aire que gasta la pistola y se llena mientras el compresor está en marcha:
##   - arranca cuando el calderín llega a 0;
##   - se para cuando llega a 1.
## Con el aire a tope sin parar, el calderín se vacía en segundos_aire_hasta_arranque;
## el compresor solo, sin gastar aire, lo llena en segundos_llenado.
##
## El motor no arranca ni para en seco: su velocidad (0–1) sube en
## segundos_arranque_motor y baja en segundos_parada_motor. El volumen y el tono
## del sonido siguen a la velocidad del motor.
##
## Con compresor_ciclico = false el compresor está siempre en marcha.

var ajustes: AjustesAudio

## Llenado del calderín (0–1).
var calderin: float = 0.0
## true mientras el motor tiene orden de marcha (aunque aún esté cogiendo velocidad).
var en_marcha: bool = false
## Velocidad del motor (0 = parado, 1 = a régimen).
var velocidad_motor: float = 0.0


func _init(p_ajustes: AjustesAudio) -> void:
	ajustes = p_ajustes
	calderin = clampf(ajustes.calderin_inicial, 0.0, 1.0)
	en_marcha = not ajustes.compresor_ciclico or calderin <= 0.0


## Avanza delta segundos. consumo_aire: apertura de la válvula de aire de la
## pistola (0–1; 1 = aire a tope).
func actualizar(consumo_aire: float, delta: float) -> void:
	if delta <= 0.0:
		return
	if ajustes.compresor_ciclico:
		calderin -= clampf(consumo_aire, 0.0, 1.0) * delta / ajustes.segundos_aire_hasta_arranque
		if en_marcha:
			calderin += delta / ajustes.segundos_llenado
		calderin = clampf(calderin, 0.0, 1.0)
		if en_marcha and calderin >= 1.0:
			en_marcha = false
		elif not en_marcha and calderin <= 0.0:
			en_marcha = true
	else:
		en_marcha = true
	if en_marcha:
		velocidad_motor = _acercar(velocidad_motor, 1.0, delta, ajustes.segundos_arranque_motor)
	else:
		velocidad_motor = _acercar(velocidad_motor, 0.0, delta, ajustes.segundos_parada_motor)


## Volumen del compresor (lineal; 1 = a régimen).
func volumen() -> float:
	return velocidad_motor


## Tono del compresor: el del motor parado al arrancar, 1 a régimen.
func tono() -> float:
	return lerpf(ajustes.tono_motor_parado, 1.0, velocidad_motor)


## Mueve valor hacia objetivo a velocidad constante: recorre 0–1 en segundos.
static func _acercar(valor: float, objetivo: float, delta: float, segundos: float) -> float:
	if segundos <= 0.0:
		return objetivo
	return move_toward(valor, objetivo, delta / segundos)
