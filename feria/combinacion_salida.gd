class_name CombinacionSalida
extends RefCounted
## Combinación de botones que hay que MANTENER unos segundos (con gafas: los tres botones
## de data/feria/; en el PC: una tecla). Sirve para salir del modo feria y, en la portada,
## para entrar. Un botón suelto, o la combinación un instante, no hace nada: un visitante
## no sale sin querer.
##
## Sin nodos: quien la usa pregunta cada frame qué botones hay apretados y llama a
## actualizar(). Se prueba en headless (tests/feria/test_combinacion_salida.gd).

## Se ha mantenido la combinación el tiempo pedido (una vez por pulsación: hay que soltar
## algún botón para que pueda volver a saltar).
signal completada

## Segundos que hay que mantenerla.
var segundos: float = 5.0
## Los botones: «mano:entrada» (VR) o «tecla:F9» (PC).
var botones: PackedStringArray = PackedStringArray()

var _mantenida_s: float = 0.0
var _disparada: bool = false


func _init(lista: PackedStringArray = PackedStringArray(), segundos_necesarios: float = 5.0) -> void:
	botones = lista
	segundos = segundos_necesarios


## Combinación del modo feria para gafas (data/feria/).
static func para_gafas(config: ConfiguracionFeria) -> CombinacionSalida:
	return CombinacionSalida.new(config.combinacion_salida_vr, config.segundos_salida)


## Combinación del modo feria para el PC (una tecla).
static func para_escritorio(config: ConfiguracionFeria) -> CombinacionSalida:
	return CombinacionSalida.new(PackedStringArray(["tecla:%s" % config.tecla_salida_escritorio]), config.segundos_salida)


## Avanza el tiempo. `apretados`: botón -> bool (los que falten cuentan como sueltos).
## Devuelve true en el frame en que se completa.
func actualizar(apretados: Dictionary, delta: float) -> bool:
	if botones.is_empty() or not todos_apretados(apretados):
		_mantenida_s = 0.0
		_disparada = false
		return false
	_mantenida_s += delta
	if _mantenida_s >= segundos and not _disparada:
		_disparada = true
		completada.emit()
		return true
	return false


func todos_apretados(apretados: Dictionary) -> bool:
	for boton in botones:
		if not bool(apretados.get(boton, false)):
			return false
	return true


## Segundos que lleva mantenida (0 si no está completa a la vez).
func mantenida_s() -> float:
	return _mantenida_s


## Fracción 0-1 de lo que falta para completarla (para una barra de progreso).
func progreso() -> float:
	return clampf(_mantenida_s / maxf(segundos, 0.001), 0.0, 1.0)


func reiniciar() -> void:
	_mantenida_s = 0.0
	_disparada = false
