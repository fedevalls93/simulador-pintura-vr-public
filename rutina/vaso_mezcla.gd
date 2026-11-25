class_name VasoMezcla
extends RefCounted
## Un recipiente con mezcla: cuántos ml de cada componente lleva, cuántos se han derramado y hasta dónde sube el líquido. Solo
## cuentas (sin nodos). Lo usan el vaso medidor (data/rutina/vasos/), la copa Ford 4, el vaso de recogida y el depósito de la pistola: cada
## uno con su forma, un «perfil» de tramos de tronco de cono (altura y radio interior de cada punto, de abajo arriba), con el que se calcula
## la altura del líquido a partir del volumen (y al revés), no a ojo.

var base_ml: float = 0.0
var endurecedor_ml: float = 0.0
var diluyente_ml: float = 0.0
## Lo que se ha vertido fuera (o de más, con el recipiente lleno).
var derramado_ml: float = 0.0
## Hasta dónde cabe (ml): lo que pasa de aquí se derrama.
var capacidad_ml: float = 0.0
## Forma: puntos (altura m, radio m) de abajo arriba. Entre dos puntos, tronco de cono.
var perfil: PackedVector2Array = PackedVector2Array()

var _cfg: ConfiguracionRutina = null


## Un recipiente con esa forma (puntos (altura, radio) de abajo arriba) y esa capacidad (sin ella, hasta el borde).
func _init(cfg: ConfiguracionRutina, perfil_: PackedVector2Array, capacidad: float = -1.0) -> void:
	_cfg = cfg
	perfil = perfil_
	if perfil.is_empty():
		push_error("VasoMezcla: un recipiente necesita su forma (perfil).")
	capacidad_ml = capacidad if capacidad >= 0.0 else (volumen_hasta_ml(perfil[perfil.size() - 1].x) if not perfil.is_empty() else 0.0)


## El vaso medidor de una ficha de data/rutina/vasos/ (tronco de cono) con su capacidad.
static func medidor(cfg: ConfiguracionRutina, vaso: FichaVasoMedidor) -> VasoMezcla:
	return VasoMezcla.new(cfg, vaso.perfil(), vaso.capacidad_ml)


## La copa Ford 4: el cono del orificio al cuerpo y el cuerpo cilíndrico (data/rutina/). El origen es el orificio.
static func copa(cfg: ConfiguracionRutina) -> VasoMezcla:
	var alto := cfg.alto_cono_copa_m + cfg.alto_cilindro_copa_m
	return VasoMezcla.new(cfg, PackedVector2Array([Vector2(0.0, cfg.diametro_orificio_copa_m * 0.5),
			Vector2(cfg.alto_cono_copa_m, cfg.radio_copa_m), Vector2(alto, cfg.radio_copa_m)]), cfg.capacidad_copa_ml)


## El vaso de recogida (cilindro, data/rutina/).
static func recogida(cfg: ConfiguracionRutina) -> VasoMezcla:
	return VasoMezcla.new(cfg, PackedVector2Array([Vector2(0.0, cfg.radio_recogida_m), Vector2(cfg.alto_recogida_m, cfg.radio_recogida_m)]),
			cfg.capacidad_recogida_ml)


## El depósito de la pistola (una taza cilíndrica, data/rutina/). El origen es el fondo de la taza; su boca queda a alto_deposito_m.
static func deposito(cfg: ConfiguracionRutina) -> VasoMezcla:
	return VasoMezcla.new(cfg, PackedVector2Array([Vector2(0.0, cfg.radio_deposito_m), Vector2(cfg.alto_deposito_m, cfg.radio_deposito_m)]),
			cfg.capacidad_deposito_ml)


func vaciar() -> void:
	base_ml = 0.0
	endurecedor_ml = 0.0
	diluyente_ml = 0.0
	derramado_ml = 0.0


func total_ml() -> float:
	return base_ml + endurecedor_ml + diluyente_ml


## Lo que lleva, como {"base", "endurecedor", "diluyente"} (ml).
func componentes() -> Dictionary:
	return {ModeloMezcla.BASE: base_ml, ModeloMezcla.ENDURECEDOR: endurecedor_ml, ModeloMezcla.DILUYENTE: diluyente_ml}


## Pone lo que lleva (ml de cada componente, como lo da componentes()).
func poner(componentes_: Dictionary) -> void:
	base_ml = float(componentes_.get(ModeloMezcla.BASE, 0.0))
	endurecedor_ml = float(componentes_.get(ModeloMezcla.ENDURECEDOR, 0.0))
	diluyente_ml = float(componentes_.get(ModeloMezcla.DILUYENTE, 0.0))


## Echa ml de un componente (ModeloMezcla.BASE, ENDURECEDOR o DILUYENTE). Lo que no cabe se derrama. Devuelve lo que ha entrado.
func anadir(componente: StringName, ml: float) -> float:
	if ml <= 0.0:
		return 0.0
	return anadir_mezcla({componente: ml})


## Echa una mezcla (ml de cada componente). Si no cabe entera, entra la parte que cabe con la misma proporción y el resto se
## derrama. Devuelve lo que ha entrado (ml).
func anadir_mezcla(mezcla: Dictionary) -> float:
	var total := 0.0
	for c: StringName in mezcla:
		total += maxf(float(mezcla[c]), 0.0)
	if total <= 0.0:
		return 0.0
	var cabe := maxf(capacidad_ml - total_ml(), 0.0)
	var entra := minf(total, cabe)
	derramado_ml += total - entra
	var f := entra / total
	base_ml += maxf(float(mezcla.get(ModeloMezcla.BASE, 0.0)), 0.0) * f
	endurecedor_ml += maxf(float(mezcla.get(ModeloMezcla.ENDURECEDOR, 0.0)), 0.0) * f
	diluyente_ml += maxf(float(mezcla.get(ModeloMezcla.DILUYENTE, 0.0)), 0.0) * f
	return entra


## Saca ml de la mezcla (cada componente en su proporción). Devuelve lo que sale, como componentes().
func sacar(ml: float) -> Dictionary:
	var total := total_ml()
	var sale := clampf(ml, 0.0, total)
	if sale <= 0.0 or total <= 0.0:
		return {ModeloMezcla.BASE: 0.0, ModeloMezcla.ENDURECEDOR: 0.0, ModeloMezcla.DILUYENTE: 0.0}
	var f := sale / total
	var fuera := {ModeloMezcla.BASE: base_ml * f, ModeloMezcla.ENDURECEDOR: endurecedor_ml * f, ModeloMezcla.DILUYENTE: diluyente_ml * f}
	base_ml -= fuera[ModeloMezcla.BASE]
	endurecedor_ml -= fuera[ModeloMezcla.ENDURECEDOR]
	diluyente_ml -= fuera[ModeloMezcla.DILUYENTE]
	if total - sale <= 1.0e-6:
		base_ml = 0.0
		endurecedor_ml = 0.0
		diluyente_ml = 0.0
	return fuera


## Lo que se vierte fuera del recipiente.
func derramar(ml: float) -> void:
	derramado_ml += maxf(ml, 0.0)


## Altura (m) del líquido desde el fondo.
func altura_liquido_m() -> float:
	return altura_de_ml(total_ml())


## Radio interior (m) a esa altura.
func radio_a(altura_m: float) -> float:
	if perfil.is_empty():
		return 0.0
	if altura_m <= perfil[0].x:
		return perfil[0].y
	for k in range(1, perfil.size()):
		if altura_m <= perfil[k].x:
			var a := perfil[k - 1]
			var b := perfil[k]
			return lerpf(a.y, b.y, (altura_m - a.x) / maxf(b.x - a.x, 1.0e-9))
	return perfil[perfil.size() - 1].y


## Volumen (ml) desde el fondo hasta esa altura (m).
func volumen_hasta_ml(altura_m: float) -> float:
	var v := 0.0
	for k in range(1, perfil.size()):
		var a := perfil[k - 1]
		var b := perfil[k]
		if altura_m <= a.x:
			break
		var h := minf(altura_m, b.x) - a.x
		var r1 := lerpf(a.y, b.y, h / maxf(b.x - a.x, 1.0e-9))
		v += ConfiguracionRutina.volumen_tronco_cono_ml(a.y, r1, h)
	return v


## Altura (m) a la que llega una marca de ml (la inversa de volumen_hasta_ml; por encima del perfil, como si siguiera recto).
func altura_de_ml(ml: float) -> float:
	if ml <= 0.0 or perfil.size() < 2:
		return 0.0
	var acumulado := 0.0
	for k in range(1, perfil.size()):
		var a := perfil[k - 1]
		var b := perfil[k]
		var tramo := ConfiguracionRutina.volumen_tronco_cono_ml(a.y, b.y, b.x - a.x)
		if ml <= acumulado + tramo or k == perfil.size() - 1:
			return a.x + _altura_en_tramo(ml - acumulado, a.y, b.y, b.x - a.x)
		acumulado += tramo
	return perfil[perfil.size() - 1].x


## Altura dentro de un tronco de cono (r0 abajo, r1 arriba, alto h) que llena ml. Volumen desde abajo: π (r0² y + r0 s y² + s² y³/3),
## con s = (r1 − r0) ÷ h: con s = 0 es un cilindro; si no, y = ∛(3V ÷ (π s²) + a³) − a, con a = r0 ÷ s.
static func _altura_en_tramo(ml: float, r0: float, r1: float, h: float) -> float:
	var v := ml * 1.0e-6
	var s := (r1 - r0) / h if h > 0.0 else 0.0
	if absf(s) < 1.0e-6:
		return v / (PI * r0 * r0)
	var a := r0 / s
	var cubo := 3.0 * v / (PI * s * s) + a * a * a
	return signf(cubo) * pow(absf(cubo), 1.0 / 3.0) - a


## true si un punto (global) cae dentro de la boca, mirado desde arriba, a menos de `tolerancia_m` del eje y por encima del
## líquido. centro_base: el centro del fondo (global). Sin tolerancia, la del vertido de data/rutina/.
func recibe(punto: Vector3, centro_base: Vector3, tolerancia_m: float = -1.0) -> bool:
	var tolerancia := _cfg.tolerancia_vertido_m if tolerancia_m < 0.0 else tolerancia_m
	var horizontal := Vector2(punto.x - centro_base.x, punto.z - centro_base.z).length()
	return horizontal <= tolerancia and punto.y >= centro_base.y + altura_liquido_m()
