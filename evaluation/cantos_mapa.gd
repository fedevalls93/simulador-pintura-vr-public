class_name CantosMapa
extends RefCounted
## Dónde están los cantos de la pieza en el mapa de espesor, para evaluarlos bien.
##
## El canto (el grosor de la chapa, ver pieces/ConstructorLamina) está en el mapa de
## espesor como una franja estrecha pegada al contorno de la cara. Se pinta con la
## pistola en la bisectriz, a unos 45° de la cara y del canto (es la técnica buena),
## así que en el canto el ángulo con la normal no se puede juzgar como en una cara
## plana. Aquí se calcula, por texel, la distancia (m) al borde libre del mapa, y con
## ella qué muestras de la telemetría apuntaban a un canto.

## Distancia (m) de cada texel con área al borde libre más cercano: el de un texel con
## área que tiene algún vecino (de los 4) sin área o fuera del mapa. INF en los texels
## sin área o si el mapa no tiene medidas (tamano_m). Distancia de chaflán (pasos
## rectos de 1 texel y diagonales de √2), medida desde el lado del texel de borde.
static func distancia_al_borde_m(mapa: MapaEspesor) -> PackedFloat32Array:
	var n := mapa.num_texels()
	var distancia := PackedFloat32Array()
	distancia.resize(n)
	distancia.fill(INF)
	if mapa.ancho <= 0 or mapa.alto <= 0 or mapa.tamano_m.x <= 0.0 or mapa.tamano_m.y <= 0.0:
		return distancia
	var lado_m := 0.5 * (mapa.tamano_m.x / mapa.ancho + mapa.tamano_m.y / mapa.alto)
	for y in mapa.alto:
		for x in mapa.ancho:
			var i := mapa.indice(x, y)
			if mapa.area_m2[i] > 0.0 and _es_borde(mapa, x, y):
				distancia[i] = 0.5
	# Dos pasadas (ida y vuelta) en unidades de texel.
	var diagonal := sqrt(2.0)
	for pasada in 2:
		var paso := 1 if pasada == 0 else -1
		var ys := range(mapa.alto) if pasada == 0 else range(mapa.alto - 1, -1, -1)
		var xs := range(mapa.ancho) if pasada == 0 else range(mapa.ancho - 1, -1, -1)
		for y: int in ys:
			for x: int in xs:
				var i := mapa.indice(x, y)
				if mapa.area_m2[i] <= 0.0:
					continue
				var mejor := distancia[i]
				for vecino: Array in [[-paso, 0, 1.0], [0, -paso, 1.0], [-paso, -paso, diagonal], [paso, -paso, diagonal]]:
					var vx: int = x + vecino[0]
					var vy: int = y + vecino[1]
					if vx < 0 or vy < 0 or vx >= mapa.ancho or vy >= mapa.alto:
						continue
					var j := mapa.indice(vx, vy)
					if mapa.area_m2[j] > 0.0:
						mejor = minf(mejor, distancia[j] + float(vecino[2]))
				distancia[i] = mejor
	for i in n:
		if distancia[i] != INF:
			distancia[i] *= lado_m
	return distancia


## 1 para cada muestra que pinta (gatillo pulsado) apuntando a un punto de la pieza a
## menos de `distancia_m` de un canto (borde libre del mapa); 0 para las demás o si el
## mapa no sabe proyectar el punto de impacto (MapaEspesor.proyectar).
static func muestras_en_canto(mapa: MapaEspesor, muestras: Array[TelemetriaPistola], distancia_m: float) -> PackedByteArray:
	var resultado := PackedByteArray()
	resultado.resize(muestras.size())
	if mapa == null or distancia_m <= 0.0 or not mapa.tiene_proyeccion():
		return resultado
	var distancia := distancia_al_borde_m(mapa)
	for k in muestras.size():
		var m := muestras[k]
		if not m.gatillo_pulsado or not m.apunta_a_pieza:
			continue
		var uv := mapa.proyectar(m.punto_impacto_m)
		if uv == MapaEspesor.UV_INVALIDA:
			continue
		var x := clampi(floori(uv.x * mapa.ancho), 0, mapa.ancho - 1)
		var y := clampi(floori(uv.y * mapa.alto), 0, mapa.alto - 1)
		if distancia[mapa.indice(x, y)] <= distancia_m:
			resultado[k] = 1
	return resultado


static func _es_borde(mapa: MapaEspesor, x: int, y: int) -> bool:
	for vecino: Vector2i in [Vector2i(x + 1, y), Vector2i(x - 1, y), Vector2i(x, y + 1), Vector2i(x, y - 1)]:
		if vecino.x < 0 or vecino.y < 0 or vecino.x >= mapa.ancho or vecino.y >= mapa.alto:
			return true
		if mapa.area_m2[mapa.indice(vecino.x, vecino.y)] <= 0.0:
			return true
	return false
