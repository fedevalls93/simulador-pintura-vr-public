extends RefCounted
## Generador "panel_perfilado": chapa aeronáutica con pestañas plegadas en los
## laterales, un nervio de rigidez (pliegue) en vertical y una hilera vertical de
## remaches de cabeza abombada.
##
## Sección horizontal (vista desde arriba, el alumno está abajo):
##
##              nervio         remaches
##   ┌──────────╱‾╲──────────────•────────┐
##   │ pestaña                            │ pestaña
##
## La sección se recorre por longitud de arco (pestaña, radio de plegado, alma con
## nervio, radio, pestaña) y se extruye en vertical. Como es una superficie
## desarrollable, las UV son exactas: densidad de texel uniforme.
##
## Parámetros (FichaPieza.parametros_generador), en metros salvo remaches_numero:
##   ancho_alma_m             anchura de la parte frontal entre plegados
##   alto_m                   altura de la pieza
##   radio_plegado_m          radio exterior de los plegados de las pestañas
##   altura_pestana_m         lo que la pestaña se mete hacia atrás (tramo recto)
##   nervio_x_m               posición horizontal del centro del nervio (0 = centro)
##   nervio_ancho_m           anchura del nervio
##   nervio_altura_m          cuánto sobresale el nervio hacia el alumno
##   remaches_x_m             posición horizontal de la hilera de remaches
##   remaches_numero          número de remaches de la hilera
##   remaches_margen_m        distancia del primer y último remache al borde
##   remache_diametro_m       diámetro de la cabeza del remache
##   remache_altura_m         altura de la cabeza del remache
##   espesor_chapa_m          grosor de la chapa
##   radio_canto_m            radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   lado_uv_m      (opcional) metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional) separación máxima entre vértices en tramos rectos, 0,01 por defecto

## Paso angular al discretizar los plegados (radianes).
const PASO_ANGULAR := PI / 30.0
## Puntos por anchura de nervio.
const PUNTOS_NERVIO := 24


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var p := func(clave: String, defecto: Variant = null) -> float:
		return float(ConstructorRejilla.parametro(ficha, clave, defecto))
	var ancho_alma: float = p.call("ancho_alma_m")
	var alto: float = p.call("alto_m")
	var radio: float = p.call("radio_plegado_m")
	var pestana: float = p.call("altura_pestana_m")
	var nervio_x: float = p.call("nervio_x_m")
	var nervio_ancho: float = p.call("nervio_ancho_m")
	var nervio_altura: float = p.call("nervio_altura_m")
	var remaches_x: float = p.call("remaches_x_m")
	var remaches_numero := int(ConstructorRejilla.parametro(ficha, "remaches_numero"))
	var remaches_margen: float = p.call("remaches_margen_m")
	var remache_diametro: float = p.call("remache_diametro_m")
	var remache_altura: float = p.call("remache_altura_m")
	var espesor: float = p.call("espesor_chapa_m")
	var radio_canto: float = p.call("radio_canto_m")
	var paso: float = p.call("paso_malla_m", 0.01)

	if espesor >= radio:
		push_error("Pieza '%s': el radio de plegado debe ser mayor que el espesor de chapa." % ficha.id)
	if absf(remaches_x - nervio_x) < (nervio_ancho + remache_diametro) * 0.5:
		push_error("Pieza '%s': la hilera de remaches pisa el nervio." % ficha.id)

	# 1. Sección (x, z) como polilínea densa.
	var seccion := PackedVector2Array()
	var medio := ancho_alma * 0.5
	# Pestaña izquierda, de atrás hacia delante.
	for z in ConstructorRejilla.repartir(-radio - pestana, -radio, paso):
		_anadir_punto(seccion, Vector2(-medio - radio, z))
	# Plegado izquierdo: de 180° a 90° alrededor de (-medio, -radio).
	for a in ConstructorRejilla.repartir(PI, PI * 0.5, PASO_ANGULAR):
		_anadir_punto(seccion, Vector2(-medio, -radio) + Vector2(cos(a), sin(a)) * radio)
	# Alma con nervio (más densa en el nervio).
	var nervio_desde := nervio_x - nervio_ancho * 0.5
	var nervio_hasta := nervio_x + nervio_ancho * 0.5
	var xs := ConstructorRejilla.repartir(-medio, nervio_desde, paso)
	xs.append_array(ConstructorRejilla.repartir(nervio_desde, nervio_hasta, nervio_ancho / PUNTOS_NERVIO))
	xs.append_array(ConstructorRejilla.repartir(nervio_hasta, medio, paso))
	for x in xs:
		var z := 0.0
		if x > nervio_desde and x < nervio_hasta:
			z = nervio_altura * 0.5 * (1.0 + cos(TAU * (x - nervio_x) / nervio_ancho))
		_anadir_punto(seccion, Vector2(x, z))
	# Plegado derecho: de 90° a 0° alrededor de (medio, -radio).
	for a in ConstructorRejilla.repartir(PI * 0.5, 0.0, PASO_ANGULAR):
		_anadir_punto(seccion, Vector2(medio, -radio) + Vector2(cos(a), sin(a)) * radio)
	# Pestaña derecha, de delante hacia atrás.
	for z in ConstructorRejilla.repartir(-radio, -radio - pestana, paso):
		_anadir_punto(seccion, Vector2(medio + radio, z))

	# 2. Longitud de arco y normales (tangente girada 90°: hacia fuera de la pieza).
	var arcos := PackedFloat64Array([0.0])
	for k in range(1, seccion.size()):
		arcos.append(arcos[k - 1] + seccion[k].distance_to(seccion[k - 1]))
	var desarrollo_s := arcos[arcos.size() - 1]
	var normales_seccion := PackedVector2Array()
	for k in seccion.size():
		var tangente := seccion[mini(k + 1, seccion.size() - 1)] - seccion[maxi(k - 1, 0)]
		normales_seccion.append(Vector2(-tangente.y, tangente.x).normalized())

	# 3. Extrusión vertical.
	var desarrollo := Vector2(desarrollo_s, alto)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	var valores_t := ConstructorRejilla.repartir(0.0, alto, paso)
	# Centro de la caja envolvente en z (el origen queda en el centro de la pieza).
	var centro_z := (nervio_altura + (-radio - pestana)) * 0.5
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	for t in valores_t:
		for k in seccion.size():
			posiciones.append(Vector3(seccion[k].x, alto * 0.5 - t, seccion[k].y - centro_z))
			normales.append(Vector3(normales_seccion[k].x, 0.0, normales_seccion[k].y))
			uvs.append(ConstructorRejilla.uv_desarrollo(arcos[k], t, desarrollo, lado))
	var constructor := ConstructorRejilla.new(posiciones, normales, uvs, seccion.size(), valores_t.size(), espesor, radio_canto)

	# 4. Remaches sobre el alma plana.
	var s_remaches := _arco_en_x(seccion, arcos, remaches_x)
	var t_remaches := ConstructorRejilla.repartir(remaches_margen, alto - remaches_margen,
		(alto - 2.0 * remaches_margen) / maxi(1, remaches_numero - 1))
	if remaches_numero == 1:
		t_remaches = PackedFloat64Array([alto * 0.5])
	for t in t_remaches:
		constructor.anadir_remache(
			Vector3(remaches_x, alto * 0.5 - t, -centro_z), Vector3.BACK, Vector3.RIGHT, Vector3.DOWN,
			ConstructorRejilla.uv_desarrollo(s_remaches, t, desarrollo, lado), lado,
			remache_diametro, remache_altura)
	return constructor.construir(lado)


static func _anadir_punto(lista: PackedVector2Array, punto: Vector2) -> void:
	if lista.is_empty() or not lista[lista.size() - 1].is_equal_approx(punto):
		lista.append(punto)


## Longitud de arco de la sección en el punto del alma con esa x.
static func _arco_en_x(seccion: PackedVector2Array, arcos: PackedFloat64Array, x: float) -> float:
	for k in range(1, seccion.size()):
		var a := seccion[k - 1]
		var b := seccion[k]
		if b.x > a.x and x >= a.x and x <= b.x:
			return lerpf(arcos[k - 1], arcos[k], (x - a.x) / (b.x - a.x))
	push_error("panel_perfilado: x = %.3f no está en el alma." % x)
	return 0.0
