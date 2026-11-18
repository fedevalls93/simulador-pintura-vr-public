class_name CapasPintura
extends RefCounted
## Capas de la aplicación que acompañan al mapa de espesor cuando sale de paint/.
##
## El MapaEspesor de core/ solo tiene el espesor húmedo. Lo demás que sale de la
## misma pintura depositada (pulverizado seco, manos, película fluida previa,
## descuelgues) viaja con él como metadato, sin cambiar core/:
##
##     mapa.get_meta(CapasPintura.META)  ->  Dictionary
##
## con una entrada por capa (PackedFloat32Array del mismo tamaño que el mapa,
## agrupada igual que el espesor: media ponderada por área de cada bloque) y unos
## datos de la práctica:
##   "pulverizado_seco_um"   espesor húmedo (µm) que llegó en seco (pintado de lejos o con mucho aire)
##   "fluido_previo_um"      mayor película fluida (µm) que quedaba de una mano anterior al empezar otra
##   "manos"                 manos recibidas
##   "exceso_fluido_max_um"  mayor exceso de película fluida sobre el umbral de descuelgue (µm)
##   "descuelgue_m"          lo que habrá caído el descuelgue cuando la película oree (m)
##   "motas"                 motas que han salido (rutina de preparación, fase 3d). Es un CONTEO: al agrupar en bloques se SUMA (no se
##                           hace la media), así que cada bloque trae cuántas motas tiene
##   "pendiente"             pendiente de la superficie (0–1; 0 = no puede descolgar)
##   "umbral_fluido_descuelgue_um"  película fluida a partir de la cual descuelga en vertical (µm)
##   "exponente_pendiente_descuelgue"  umbral en pendiente p = umbral / p^exponente
##   "espera_entre_manos_s"  espera mínima entre manos del producto (s)
##   "separacion_manos_s"    tiempo sin pintar un sitio a partir del cual empieza otra mano (s)
##   "presion_aire_bar"      presión media mientras salía pintura (bar)
##   "presion_aire_maxima_bar", "presion_recomendada_bar"
##   "oclusion"              true si se calculó la oclusión
## evaluation/ lo lee con CapasMapa (evaluation/capas_mapa.gd).

const META := &"capas_pintura"
const VERSION := 3
## Capas que son un conteo por texel: al agrupar se suman en vez de hacer la media ponderada por área.
const CAPAS_CONTADAS := ["motas"]


## Pendiente (0–1) de cada texel de la geometría horneada; 0 fuera de la pieza y donde no
## llega a la pendiente mínima de descuelgue. Se calcula al sacar el mapa, no al pintar.
static func pendientes(geometria: MapaGeometria, gravedad: Vector3, pendiente_minima: float) -> PackedFloat32Array:
	var valores := PackedFloat32Array()
	valores.resize(geometria.ancho * geometria.alto)
	for i in valores.size():
		if geometria.tiene_geometria(i):
			valores[i] = PeliculaHumeda.pendiente(geometria.normal(i), gravedad, pendiente_minima)
	return valores


## Capas por texel (MotorPintura.leer_capas) agrupadas en bloques como
## MapaEspesor.desde_texels (lado_maximo 0 = sin agrupar): media ponderada por área.
static func agrupar(capas: Dictionary, posicion_area: PackedFloat32Array, ancho: int, alto: int,
		lado_maximo: int) -> Dictionary:
	var bloque := 1
	if lado_maximo > 0:
		bloque = maxi(ceili(float(maxi(ancho, alto)) / lado_maximo), 1)
	var ancho_mapa := ceili(float(ancho) / bloque)
	var n := ancho_mapa * ceili(float(alto) / bloque)
	# Celda y área de cada texel con área (una vez para todas las capas).
	var texels := PackedInt32Array()
	var celdas := PackedInt32Array()
	var areas := PackedFloat64Array()
	var area_celda := PackedFloat64Array()
	area_celda.resize(n)
	for y in alto:
		@warning_ignore("integer_division")
		var fila := (y / bloque) * ancho_mapa
		for x in ancho:
			var i := y * ancho + x
			var a := posicion_area[i * 4 + 3]
			if a > 0.0:
				@warning_ignore("integer_division")
				var celda := fila + x / bloque
				texels.append(i)
				celdas.append(celda)
				areas.append(a)
				area_celda[celda] += a
	var resultado := {}
	for clave: String in capas:
		var valores: PackedFloat32Array = capas[clave]
		var suma := PackedFloat64Array()
		suma.resize(n)
		var agrupados := PackedFloat32Array()
		agrupados.resize(n)
		if CAPAS_CONTADAS.has(clave):
			for k in texels.size():
				suma[celdas[k]] += valores[texels[k]]
			for c in n:
				agrupados[c] = suma[c]
			resultado[clave] = agrupados
			continue
		for k in texels.size():
			suma[celdas[k]] += valores[texels[k]] * areas[k]
		for c in n:
			agrupados[c] = suma[c] / area_celda[c] if area_celda[c] > 0.0 else 0.0
		resultado[clave] = agrupados
	return resultado
