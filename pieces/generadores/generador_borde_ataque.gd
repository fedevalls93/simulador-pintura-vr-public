extends RefCounted
## Generador "borde_ataque": tramo de borde de ataque de ala con su perfil real
## (NACA de 4 cifras, p. ej. 2412), con la fila de remaches del larguero en cada
## borde trasero y las filas de las costillas de morro.
##
## Se monta como en el taller: envergadura en horizontal (eje X) y el morro hacia
## el alumno (+Z), con el extradós arriba, encajado en un útil de montaje (costilla
## de acero con la forma interior del perfil) que sujeta el caballete por la abertura
## de atrás. Sección vista desde la derecha
## (el alumno está a la derecha del dibujo):
##
##       extradós ─────────────╮
##   larguero                   )  morro (borde de ataque)
##       intradós ─────────────╯
##
## La sección se recorre por longitud de arco desde el borde trasero del extradós,
## por el morro, hasta el borde trasero del intradós, y se extruye a lo largo de la
## envergadura: superficie desarrollable, densidad de texel exacta.
##
## Parámetros (FichaPieza.parametros_generador), en metros salvo donde se indica:
##   perfil                     código NACA de 4 cifras (texto), p. ej. "2412"
##   cuerda_m                   cuerda del ala en esta estación
##   envergadura_m              largo del tramo
##   extrados_hasta             hasta dónde llega la chapa por arriba (fracción de cuerda)
##   intrados_hasta             hasta dónde llega por abajo (fracción de cuerda)
##   espesor_chapa_m            grosor de la chapa
##   radio_canto_m              radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   larguero_distancia_m       distancia (sobre la chapa) de los bordes traseros a la
##                              fila de remaches del larguero
##   costillas_x_m              posiciones de las costillas de morro (0 = centro), lista
##   remache_paso_m             separación entre remaches de una fila
##   remache_diametro_m, remache_altura_m   cabeza del remache
##   lado_uv_m      (opcional)  metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional)  separación máxima entre vértices, 0,01 por defecto

## Ángulo máximo entre dos puntos seguidos de la sección (morro bien redondo).
const ANGULO_MAXIMO := PI / 45.0
## Puntos con los que se muestrea el perfil antes de repartirlo.
const MUESTRAS_PERFIL := 1200
## Distancia mínima de un remache a los extremos del tramo (m).
const MARGEN_EXTREMOS_M := 0.02
## Útil de montaje: grosor de la costilla, holgura con la chapa y cuánto se queda
## dentro de la abertura trasera (m).
const UTIL_GROSOR_M := 0.012
const UTIL_HOLGURA_M := 0.002
const UTIL_ENTRADA_M := 0.005


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var p := func(clave: String, defecto: Variant = null) -> float:
		return float(ConstructorRejilla.parametro(ficha, clave, defecto))
	var naca := PerfilNaca.desde_codigo(str(ConstructorRejilla.parametro(ficha, "perfil")))
	if naca == null:
		return null
	var cuerda: float = p.call("cuerda_m")
	var envergadura: float = p.call("envergadura_m")
	var extrados_hasta: float = p.call("extrados_hasta")
	var intrados_hasta: float = p.call("intrados_hasta")
	var espesor: float = p.call("espesor_chapa_m")
	var radio_canto: float = p.call("radio_canto_m")
	var distancia_larguero: float = p.call("larguero_distancia_m")
	var paso_remache: float = p.call("remache_paso_m")
	var diametro: float = p.call("remache_diametro_m")
	var altura: float = p.call("remache_altura_m")
	var paso: float = p.call("paso_malla_m", 0.01)
	var costillas: Array = ConstructorRejilla.parametro(ficha, "costillas_x_m", [])

	var seccion := seccion_borde_ataque(naca, cuerda, extrados_hasta, intrados_hasta, paso)
	var desarrollo := Vector2(envergadura, seccion.longitud)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	var uv_de := func(s: float, t: float) -> Vector2:
		return ConstructorRejilla.uv_desarrollo(s, t, desarrollo, lado)

	var lamina := ConstructorLamina.new(espesor, radio_canto)
	var xs := ConstructorRejilla.repartir(-envergadura * 0.5, envergadura * 0.5, paso)
	var primero := seccion.extruir(lamina, xs, uv_de)
	lamina.anadir_rejilla(primero, xs.size(), seccion.numero())

	# Remaches del larguero (a lo largo de la envergadura, junto a cada borde trasero).
	var desde_x := -envergadura * 0.5 + MARGEN_EXTREMOS_M
	var hasta_x := envergadura * 0.5 - MARGEN_EXTREMOS_M
	for t in [distancia_larguero, seccion.longitud - distancia_larguero]:
		for x in ConstructorRejilla.repartir(desde_x, hasta_x, paso_remache):
			_remache(lamina, seccion, x, t, envergadura, uv_de, lado, diametro, altura)
	# Remaches de las costillas de morro (rodeando la sección), entre las dos filas del larguero.
	for x_costilla in costillas:
		var tramo := seccion.longitud - 2.0 * distancia_larguero
		var numero := maxi(1, roundi(tramo / paso_remache))
		for k in range(1, numero):
			var t := distancia_larguero + tramo * k / numero
			_remache(lamina, seccion, float(x_costilla), t, envergadura, uv_de, lado, diametro, altura)

	# Útil de montaje: costilla con la forma interior, cortada recta en la abertura.
	var z_corte := maxf(seccion.puntos[0].x, seccion.puntos[seccion.numero() - 1].x) + UTIL_ENTRADA_M
	var costilla := seccion.contorno_interior(espesor + UTIL_HOLGURA_M, z_corte)
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	PrimitivasAuxiliares.placa_seccion(posiciones, normales, costilla, 0.0, UTIL_GROSOR_M)
	lamina.anadir_auxiliar("util_montaje", posiciones, normales, PrimitivasAuxiliares.MATERIAL_ACERO, false)
	var corte_medio := (costilla[0] + costilla[costilla.size() - 1]) * 0.5
	lamina.sujecion_m = PerfilSeccion.punto_3d(0.0, corte_medio)
	lamina.anclaje_frontal = true
	return lamina.construir(lado, true)


## Sección del borde de ataque en el plano (z, y): morro en z = 0 mirando a +Z,
## de detrás del extradós a detrás del intradós.
static func seccion_borde_ataque(naca: PerfilNaca, cuerda: float, extrados_hasta: float,
		intrados_hasta: float, paso: float) -> PerfilSeccion:
	# Muestreo denso con reparto coseno (más puntos en el morro).
	var densos := PackedVector2Array()
	var beta_extrados := acos(1.0 - 2.0 * extrados_hasta)
	var beta_intrados := acos(1.0 - 2.0 * intrados_hasta)
	for k in MUESTRAS_PERFIL + 1:
		var beta := beta_extrados * (1.0 - float(k) / MUESTRAS_PERFIL)
		densos.append(_a_seccion(naca.punto((1.0 - cos(beta)) * 0.5, true), cuerda))
	for k in range(1, MUESTRAS_PERFIL + 1):
		var beta := beta_intrados * float(k) / MUESTRAS_PERFIL
		densos.append(_a_seccion(naca.punto((1.0 - cos(beta)) * 0.5, false), cuerda))
	# Se queda con los puntos necesarios: como mucho `paso` de arco y ANGULO_MAXIMO de giro.
	# El morro (x = 0) se conserva siempre.
	var seccion := PerfilSeccion.new()
	seccion.anadir(densos[0])
	var arco := 0.0
	var direccion := (densos[1] - densos[0]).normalized()
	for k in range(1, densos.size()):
		arco += densos[k].distance_to(densos[k - 1])
		var es_ultimo := k == densos.size() - 1
		var siguiente := Vector2.ZERO if es_ultimo else densos[k + 1] - densos[k]
		var giro := 0.0 if es_ultimo else absf(direccion.angle_to(siguiente))
		if es_ultimo or k == MUESTRAS_PERFIL or arco + siguiente.length() > paso or giro >= ANGULO_MAXIMO:
			seccion.anadir(densos[k])
			arco = 0.0
			if not es_ultimo:
				direccion = siguiente.normalized()
	seccion.preparar(false)
	return seccion


static func _a_seccion(punto_perfil: Vector2, cuerda: float) -> Vector2:
	# Perfil (x hacia atrás, y arriba) -> sección (z hacia el alumno, y arriba).
	return Vector2(-punto_perfil.x * cuerda, punto_perfil.y * cuerda)


static func _remache(lamina: ConstructorLamina, seccion: PerfilSeccion, x: float, t: float,
		envergadura: float, uv_de: Callable, lado: float, diametro: float, altura: float) -> void:
	var marco := seccion.marco_en(t)
	lamina.anadir_remache(
		PerfilSeccion.punto_3d(x, marco["punto"]), PerfilSeccion.vector_3d(marco["normal"]),
		Vector3.RIGHT, PerfilSeccion.vector_3d(marco["tangente"]),
		uv_de.call(x + envergadura * 0.5, t), lado, diametro, altura)
