class_name VasoMezcla
extends RefCounted
## El vaso de mezcla graduado: cuántos ml de cada componente han llegado, cuántos se han derramado y hasta dónde
## sube el líquido. Solo cuentas (sin nodos). La forma y la capacidad salen de data/rutina/.

var base_ml: float = 0.0
var endurecedor_ml: float = 0.0
var diluyente_ml: float = 0.0
## Lo que se ha vertido fuera del vaso (o de más, con el vaso lleno).
var derramado_ml: float = 0.0

var _cfg: ConfiguracionRutina = null


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg


func vaciar() -> void:
	base_ml = 0.0
	endurecedor_ml = 0.0
	diluyente_ml = 0.0
	derramado_ml = 0.0


func total_ml() -> float:
	return base_ml + endurecedor_ml + diluyente_ml


## Echa ml de un componente (ModeloMezcla.BASE, ENDURECEDOR o DILUYENTE). Lo que no cabe se derrama. Devuelve lo que ha entrado.
func anadir(componente: StringName, ml: float) -> float:
	if ml <= 0.0:
		return 0.0
	var cabe := maxf(_cfg.capacidad_vaso_ml - total_ml(), 0.0)
	var entra := minf(ml, cabe)
	derramado_ml += ml - entra
	match componente:
		ModeloMezcla.BASE:
			base_ml += entra
		ModeloMezcla.ENDURECEDOR:
			endurecedor_ml += entra
		ModeloMezcla.DILUYENTE:
			diluyente_ml += entra
	return entra


## Lo que se vierte fuera del vaso.
func derramar(ml: float) -> void:
	derramado_ml += maxf(ml, 0.0)


## Altura (m) del líquido desde el fondo del vaso.
func altura_liquido_m() -> float:
	return total_ml() * 1.0e-6 / (PI * _cfg.radio_vaso_m * _cfg.radio_vaso_m)


## Altura (m) a la que llega una marca de ml.
func altura_de_ml(ml: float) -> float:
	return ml * 1.0e-6 / (PI * _cfg.radio_vaso_m * _cfg.radio_vaso_m)


## true si un punto (global) cae dentro de la boca del vaso, mirado desde arriba, con la tolerancia de la puntería y
## por encima del líquido. centro_base: el centro del fondo del vaso (global).
func recibe(punto: Vector3, centro_base: Vector3) -> bool:
	var horizontal := Vector2(punto.x - centro_base.x, punto.z - centro_base.z).length()
	return horizontal <= _cfg.tolerancia_vertido_m and punto.y >= centro_base.y + altura_liquido_m()
