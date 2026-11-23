extends RefCounted
## Generador "puerta_inspeccion": puerta de registro plana con las esquinas
## redondeadas, dos bisagras en el borde izquierdo (hoja remachada + nudillo), una
## fila de remaches del refuerzo interior todo alrededor y cierres rápidos de cuarto
## de vuelta en el borde derecho. Todo lo que se ve por fuera se pinta (también las
## bisagras y las cabezas de los cierres).
##
## Se monta en el caballete en vertical, con la cara exterior hacia el alumno (+Z).
##
##   ╭──────────────────────╮
##   ▐▌ • • • • • • • • • ◎ │   ▐▌ bisagra   • remaches   ◎ cierre
##   │  •                 • │
##   ▐▌ • • • • • • • • • ◎ │
##   ╰──────────────────────╯
##
## La chapa es una rejilla en el centro unida con anillos al contorno redondeado
## (AnilloContorno): al ser plana, las UV son exactas.
##
## Parámetros (FichaPieza.parametros_generador), en metros:
##   ancho_m, alto_m            medidas de la puerta
##   radio_esquina_m            radio de las esquinas
##   espesor_chapa_m            grosor de la chapa
##   radio_canto_m              radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   remaches_margen_m          distancia de la fila de remaches al borde
##   remache_paso_m, remache_diametro_m, remache_altura_m
##   bisagras_t_m               centro de cada bisagra medido desde el borde superior, lista
##   bisagra_largo_m            largo de hoja y nudillo (en vertical)
##   bisagra_hoja_ancho_m       ancho de la hoja (en horizontal)
##   bisagra_hoja_alto_m        grosor de la hoja
##   bisagra_nudillo_diametro_m diámetro del nudillo (eje de giro)
##   cierres_t_m                centro de cada cierre medido desde el borde superior, lista
##   cierres_margen_m           distancia de los cierres al borde derecho
##   cierre_diametro_m, cierre_altura_m
##   lado_uv_m      (opcional)  metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional)  separación máxima entre vértices, 0,01 por defecto

## Vueltas de vértices entre la rejilla y el contorno redondeado.
const ANILLOS := 3
## Holgura entre el nudillo y el borde de la chapa (m).
const HOLGURA_NUDILLO_M := 0.001
## Distancia mínima entre un remache del refuerzo y una bisagra o un cierre (m).
const SEPARACION_REMACHES_M := 0.004


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var p := func(clave: String, defecto: Variant = null) -> float:
		return float(ConstructorRejilla.parametro(ficha, clave, defecto))
	var ancho: float = p.call("ancho_m")
	var alto: float = p.call("alto_m")
	var radio_esquina: float = p.call("radio_esquina_m")
	var espesor: float = p.call("espesor_chapa_m")
	var radio_canto: float = p.call("radio_canto_m")
	var margen_remaches: float = p.call("remaches_margen_m")
	var paso_remache: float = p.call("remache_paso_m")
	var diametro: float = p.call("remache_diametro_m")
	var altura: float = p.call("remache_altura_m")
	var largo_bisagra: float = p.call("bisagra_largo_m")
	var ancho_hoja: float = p.call("bisagra_hoja_ancho_m")
	var alto_hoja: float = p.call("bisagra_hoja_alto_m")
	var diametro_nudillo: float = p.call("bisagra_nudillo_diametro_m")
	var margen_cierres: float = p.call("cierres_margen_m")
	var diametro_cierre: float = p.call("cierre_diametro_m")
	var altura_cierre: float = p.call("cierre_altura_m")
	var paso: float = p.call("paso_malla_m", 0.01)
	var bisagras: Array = ConstructorRejilla.parametro(ficha, "bisagras_t_m", [])
	var cierres: Array = ConstructorRejilla.parametro(ficha, "cierres_t_m", [])

	var desarrollo := Vector2(ancho, alto)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	var uv_de := func(s: float, t: float) -> Vector2:
		return ConstructorRejilla.uv_desarrollo(s, t, desarrollo, lado)
	var punto_de := func(s: float, t: float) -> Array:
		return [Vector3(s - ancho * 0.5, alto * 0.5 - t, 0.0), Vector3.BACK]

	# Rejilla central (a radio_esquina + un poco del borde) y anillos hasta el contorno.
	var margen := radio_esquina + paso
	var lamina := ConstructorLamina.new(espesor, radio_canto)
	var valores_s := ConstructorRejilla.repartir(margen, ancho - margen, paso)
	var valores_t := ConstructorRejilla.repartir(margen, alto - margen, paso)
	for t in valores_t:
		for s in valores_s:
			var datos: Array = punto_de.call(s, t)
			lamina.anadir_vertice(datos[0], datos[1], uv_de.call(s, t))
	lamina.anadir_rejilla(0, valores_s.size(), valores_t.size())
	var lazo := AnilloContorno.lazo_rejilla(0, valores_s.size(), valores_s, valores_t,
		0, valores_s.size() - 1, 0, valores_t.size() - 1)
	AnilloContorno.unir(lamina, lazo["indices"], lazo["st"], desarrollo * 0.5, desarrollo * 0.5,
		radio_esquina, ANILLOS, punto_de, uv_de)

	# Nudillos y hojas: alargados en vertical (a lo largo del eje de la bisagra).
	var cabeza := func(s: float, t: float, largo: float, ancho_cabeza: float, alto_cabeza: float,
			perfil: StringName) -> void:
		var datos: Array = punto_de.call(s, t)
		lamina.anadir_cabeza(datos[0], Vector3.BACK, Vector3.RIGHT, Vector3.DOWN,
			uv_de.call(s, t), lado, largo, ancho_cabeza, alto_cabeza, perfil, true, Vector3.DOWN)
	var obstaculos: Array[Rect2] = []
	# Bisagras: nudillo junto al borde izquierdo y hoja remachada a su derecha.
	for t_bisagra in bisagras:
		var t := float(t_bisagra)
		var s_nudillo := HOLGURA_NUDILLO_M + diametro_nudillo * 0.5
		cabeza.call(s_nudillo, t, largo_bisagra - diametro_nudillo, diametro_nudillo, diametro_nudillo,
			ConstructorLamina.PERFIL_CUPULA)
		var s_hoja := s_nudillo + diametro_nudillo * 0.5 + ancho_hoja * 0.5
		cabeza.call(s_hoja, t, largo_bisagra - ancho_hoja, ancho_hoja, alto_hoja, ConstructorLamina.PERFIL_PLACA)
		for desplazamiento in [-0.3, 0.3]:
			var datos: Array = punto_de.call(s_hoja, t + largo_bisagra * desplazamiento)
			lamina.anadir_remache(datos[0] + Vector3.BACK * alto_hoja, Vector3.BACK, Vector3.RIGHT, Vector3.DOWN,
				uv_de.call(s_hoja, t + largo_bisagra * desplazamiento), lado, diametro * 0.8, altura * 0.8)
		obstaculos.append(Rect2(0.0, t - largo_bisagra * 0.5, s_hoja + ancho_hoja * 0.5, largo_bisagra))
	# Cierres de cuarto de vuelta en el borde derecho.
	for t_cierre in cierres:
		var s := ancho - margen_cierres
		var t := float(t_cierre)
		var datos: Array = punto_de.call(s, t)
		lamina.anadir_remache(datos[0], Vector3.BACK, Vector3.RIGHT, Vector3.DOWN, uv_de.call(s, t), lado,
			diametro_cierre, altura_cierre)
		obstaculos.append(Rect2(s - diametro_cierre * 0.5, t - diametro_cierre * 0.5, diametro_cierre, diametro_cierre))
	# Fila de remaches del refuerzo, en un rectángulo a remaches_margen_m del borde.
	for punto in _puntos_rectangulo(Rect2(margen_remaches, margen_remaches,
			ancho - 2.0 * margen_remaches, alto - 2.0 * margen_remaches), paso_remache):
		var libre := true
		for obstaculo in obstaculos:
			libre = libre and not obstaculo.grow(diametro * 0.5 + SEPARACION_REMACHES_M).has_point(punto)
		if libre:
			var datos: Array = punto_de.call(punto.x, punto.y)
			lamina.anadir_remache(datos[0], Vector3.BACK, Vector3.RIGHT, Vector3.DOWN, uv_de.call(punto.x, punto.y),
				lado, diametro, altura)
	return lamina.construir(lado, true)


## Puntos repartidos por el perímetro de un rectángulo (s, t) con un paso máximo,
## sin repetir las esquinas.
static func _puntos_rectangulo(rect: Rect2, paso: float) -> PackedVector2Array:
	var esquinas := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var puntos := PackedVector2Array()
	for k in 4:
		var desde: Vector2 = esquinas[k]
		var hasta: Vector2 = esquinas[(k + 1) % 4]
		var fracciones := ConstructorRejilla.repartir(0.0, 1.0, paso / desde.distance_to(hasta))
		for f in fracciones.slice(0, fracciones.size() - 1):
			puntos.append(desde.lerp(hasta, f))
	return puntos
