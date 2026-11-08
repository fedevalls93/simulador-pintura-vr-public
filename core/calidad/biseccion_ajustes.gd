class_name BiseccionAjustes
extends RefCounted
## Busca qué ajuste provoca un error que sale en cada frame quitando los
## sospechosos de uno en uno y mirando si el error deja de salir.
##
## No toca nodos ni el motor por su cuenta: cada sospechoso trae sus funciones
## para quitarlo y volver a ponerlo, y el recuento de errores llega con otra
## función. Así se puede probar en headless (tests/test_diagnostico_multivista.gd).
##
## Pasos (uno por frame con paso()):
##   1. Base: con todo como está, cuenta errores durante frames_medida frames. Si no
##      sale ninguno, el error es intermitente y no se puede aislar así.
##   2. Por cada sospechoso: lo quita, espera frames_asentar frames (lo que cambia
##      tarda un frame o dos en llegar al render), cuenta durante frames_medida.
##      - Sin errores: es el culpable. Se queda quitado y se termina.
##      - Con errores: se vuelve a poner y se pasa al siguiente.
##   3. Si con ninguno deja de salir: "ninguno" (no es de estos ajustes).

const ESTADO_BUSCANDO := &"buscando"
const ESTADO_ENCONTRADO := &"encontrado"
const ESTADO_NINGUNO := &"ninguno"
const ESTADO_INTERMITENTE := &"intermitente"

## Sospechosos: {"nombre": String, "quitar": Callable, "poner": Callable}.
var sospechosos: Array[Dictionary] = []
## Frames que se esperan tras quitar un sospechoso antes de contar.
var frames_asentar: int = 10
## Frames durante los que se cuentan errores.
var frames_medida: int = 30

var estado: StringName = ESTADO_BUSCANDO
## Nombre del culpable (vacío si no se ha encontrado).
var culpable: String = ""
## Una línea por prueba: "base: 30 errores en 30 frames", "foveado: sigue (…)".
var informe := PackedStringArray()

var _contar: Callable
## -1 = midiendo la base; 0..n-1 = probando ese sospechoso.
var _indice: int = -1
var _frame: int = 0
var _contador_inicio: int = 0


## contar: función sin argumentos que devuelve cuántas veces ha salido el error hasta ahora.
func _init(p_sospechosos: Array[Dictionary], contar: Callable, p_frames_asentar: int = 10,
		p_frames_medida: int = 30) -> void:
	sospechosos = p_sospechosos
	_contar = contar
	frames_asentar = maxi(p_frames_asentar, 0)
	frames_medida = maxi(p_frames_medida, 1)


func terminado() -> bool:
	return estado != ESTADO_BUSCANDO


## Avanza un frame. Devuelve true cuando ha terminado.
func paso() -> bool:
	if terminado():
		return true
	var espera := 0 if _indice < 0 else frames_asentar
	if _frame == espera:
		_contador_inicio = int(_contar.call())
	_frame += 1
	if _frame < espera + frames_medida:
		return false
	var errores := int(_contar.call()) - _contador_inicio
	if _indice < 0:
		informe.append("base (sin quitar nada): %d errores en %d frames" % [errores, frames_medida])
		if errores == 0:
			estado = ESTADO_INTERMITENTE
			return true
	else:
		var nombre: String = sospechosos[_indice]["nombre"]
		if errores == 0:
			informe.append("sin %s: no sale (es el culpable; se deja quitado)" % nombre)
			culpable = nombre
			estado = ESTADO_ENCONTRADO
			return true
		informe.append("sin %s: sigue (%d errores en %d frames)" % [nombre, errores, frames_medida])
		(sospechosos[_indice]["poner"] as Callable).call()
	_siguiente()
	return terminado()


func _siguiente() -> void:
	_indice += 1
	_frame = 0
	if _indice >= sospechosos.size():
		estado = ESTADO_NINGUNO
		return
	(sospechosos[_indice]["quitar"] as Callable).call()
