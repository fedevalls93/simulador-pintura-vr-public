extends RefCounted
## Generador "superficie_mando": alerón (o timón) con su morro redondo, las dos
## chapas en cuña y el borde de salida, colgado de sus herrajes de bisagra como se
## pinta en el taller: envergadura en horizontal (eje X), morro arriba y borde de
## salida abajo. Se pinta la cara que mira al alumno (+Z), con el morro hasta su
## cresta y el borde de salida entero; la otra cara se pinta en otra práctica
## (aquí es aluminio desnudo, superficie 1).
##
## Sección (vista desde la derecha; el alumno a la derecha del dibujo):
##
##        ╭─╮   ← cresta del morro (línea de bisagra), herrajes encima
##       │   │
##        \ /   ← chapas en cuña
##         V    ← borde de salida (redondeado, de espesor_borde_salida_m)
##
## La sección es un lazo cerrado: morro (semicírculo) + rectas tangentes + borde de
## salida (semicírculo pequeño). Se recorre desde la cresta por la cara del alumno.
## Las tapas de los extremos (costillas de cierre) no se pintan.
##
## Parámetros (FichaPieza.parametros_generador), en metros:
##   envergadura_m              largo de la superficie
##   cuerda_m                   de la cresta del morro al borde de salida
##   espesor_morro_m            diámetro del morro
##   espesor_borde_salida_m     espesor del borde de salida
##   espesor_chapa_m            grosor de la chapa
##   radio_canto_m              radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   herrajes_x_m               posiciones de los herrajes de bisagra (0 = centro), lista
##   larguero_distancia_m       de la cresta (sobre la chapa) a la fila de remaches del larguero
##   costillas_x_m              posiciones de las costillas (filas de remaches de cuerda), lista
##   remache_paso_m, remache_diametro_m, remache_altura_m
##   lado_uv_m      (opcional)  metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional)  separación máxima entre vértices, 0,01 por defecto

## Medidas de los herrajes de bisagra (acero, enmascarados: no se pintan) (m).
const HERRAJE_GROSOR_M := 0.005
const HERRAJE_ANCHO_M := 0.03
const HERRAJE_ALTO_M := 0.045
const HERRAJE_RADIO_BUJE_M := 0.008
## Altura del eje de bisagra sobre la cresta del morro (m).
const ALTURA_EJE_BISAGRA_M := 0.025
## Distancia mínima de un remache a los extremos y al borde de salida (m).
const MARGEN_REMACHES_M := 0.02


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var p := func(clave: String, defecto: Variant = null) -> float:
		return float(ConstructorRejilla.parametro(ficha, clave, defecto))
	var envergadura: float = p.call("envergadura_m")
	var cuerda: float = p.call("cuerda_m")
	var espesor_morro: float = p.call("espesor_morro_m")
	var espesor_salida: float = p.call("espesor_borde_salida_m")
	var espesor: float = p.call("espesor_chapa_m")
	var radio_canto: float = p.call("radio_canto_m")
	var distancia_larguero: float = p.call("larguero_distancia_m")
	var paso_remache: float = p.call("remache_paso_m")
	var diametro: float = p.call("remache_diametro_m")
	var altura: float = p.call("remache_altura_m")
	var paso: float = p.call("paso_malla_m", 0.01)
	var herrajes: Array = ConstructorRejilla.parametro(ficha, "herrajes_x_m", [])
	var costillas: Array = ConstructorRejilla.parametro(ficha, "costillas_x_m", [])
	if espesor_salida >= espesor_morro or espesor_morro >= cuerda:
		push_error("Pieza '%s': debe cumplirse espesor de borde de salida < espesor del morro < cuerda." % ficha.id)
		return null

	var datos := seccion_superficie_mando(cuerda, espesor_morro, espesor_salida, paso)
	var seccion: PerfilSeccion = datos["seccion"]
	var fila_fin: int = datos["fila_fin_pintable"]
	var t_pintable := seccion.arcos[fila_fin]
	var desarrollo := Vector2(envergadura, t_pintable)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	var uv_de := func(s: float, t: float) -> Vector2:
		return ConstructorRejilla.uv_desarrollo(s, minf(t, t_pintable), desarrollo, lado)

	var lamina := ConstructorLamina.new(espesor, radio_canto)
	var xs := ConstructorRejilla.repartir(-envergadura * 0.5, envergadura * 0.5, paso)
	var primero := seccion.extruir(lamina, xs, uv_de)
	var tipo := func(_i: int, j: int) -> int:
		return ConstructorLamina.PINTABLE if j < fila_fin else ConstructorLamina.NO_PINTABLE
	lamina.anadir_rejilla(primero, xs.size(), seccion.numero(), tipo, true)
	_anadir_tapas(lamina, seccion, envergadura)

	# Remaches: larguero (a lo largo) y costillas (de la fila del larguero al borde de salida).
	var t_salida := float(datos["t_borde_salida"])
	var desde_x := -envergadura * 0.5 + MARGEN_REMACHES_M
	var hasta_x := envergadura * 0.5 - MARGEN_REMACHES_M
	for x in ConstructorRejilla.repartir(desde_x, hasta_x, paso_remache):
		_remache(lamina, seccion, x, distancia_larguero, envergadura, uv_de, lado, diametro, altura)
	for x_costilla in costillas:
		var tramo := t_salida - MARGEN_REMACHES_M - distancia_larguero
		var numero := maxi(1, roundi(tramo / paso_remache))
		for k in range(1, numero + 1):
			_remache(lamina, seccion, float(x_costilla), distancia_larguero + tramo * k / numero,
				envergadura, uv_de, lado, diametro, altura)

	# Herrajes de bisagra sobre la cresta (acero, enmascarados) y puntos de los que cuelga.
	var cresta := seccion.puntos[0]
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	for x_herraje in herrajes:
		var x := float(x_herraje)
		var eje := Vector3(x, cresta.y + ALTURA_EJE_BISAGRA_M, cresta.x)
		PrimitivasAuxiliares.caja(posiciones, normales,
			Vector3(x, cresta.y + HERRAJE_ALTO_M * 0.5 - 0.012, cresta.x),
			Vector3(HERRAJE_GROSOR_M, HERRAJE_ALTO_M, HERRAJE_ANCHO_M))
		PrimitivasAuxiliares.cilindro(posiciones, normales, eje, Vector3.RIGHT,
			HERRAJE_RADIO_BUJE_M, HERRAJE_GROSOR_M * 2.0)
		lamina.puntos_sujecion.append(eje)
	if not posiciones.is_empty():
		lamina.anadir_auxiliar("herrajes", posiciones, normales, PrimitivasAuxiliares.MATERIAL_ACERO, false)
	lamina.soporte = PiezaGenerada.SOPORTE_COLGADOR
	# El puesto coloca la parte más adelantada del morro en su plano z = 0, a media cuerda.
	lamina.anclaje_m = Vector3(0.0, seccion.caja().get_center().y, seccion.caja().end.x)
	return lamina.construir(lado, true)


## Sección cerrada en el plano (z, y). Devuelve {"seccion", "fila_fin_pintable",
## "t_borde_salida"}: la cara pintable va de la fila 0 (cresta) a fila_fin_pintable
## (esquina trasera del borde de salida); t_borde_salida es el arco del punto más bajo.
static func seccion_superficie_mando(cuerda: float, espesor_morro: float, espesor_salida: float,
		paso: float) -> Dictionary:
	var r1 := espesor_morro * 0.5
	var r2 := espesor_salida * 0.5
	var c1 := Vector2(0.0, cuerda * 0.5 - r1)
	var c2 := Vector2(0.0, -cuerda * 0.5 + r2)
	# Recta tangente exterior a los dos círculos: normal (cos α, sin α) con sen α = (r2 − r1) / d.
	var alfa := asin((r2 - r1) / (c1.y - c2.y))
	var seccion := PerfilSeccion.new()
	seccion.anadir_arco(c1, r1, PI * 0.5, alfa, paso)
	seccion.anadir_recta(c2 + Vector2(cos(alfa), sin(alfa)) * r2, paso)
	var antes_salida := seccion.numero()
	seccion.anadir_arco(c2, r2, alfa, -PI - alfa, paso, PI / 12.0)
	var fila_fin := seccion.numero() - 1
	seccion.anadir_recta(c1 + Vector2(-cos(alfa), sin(alfa)) * r1, paso)
	seccion.anadir_arco(c1, r1, PI - alfa, PI * 0.5, paso)
	seccion.preparar(true)
	# Punto más bajo del borde de salida.
	var mas_bajo := antes_salida
	for k in range(antes_salida, fila_fin + 1):
		if seccion.puntos[k].y < seccion.puntos[mas_bajo].y:
			mas_bajo = k
	return {"seccion": seccion, "fila_fin_pintable": fila_fin, "t_borde_salida": seccion.arcos[mas_bajo]}


## Tapas de los extremos (costillas de cierre): abanico no pintable con normal ±X.
static func _anadir_tapas(lamina: ConstructorLamina, seccion: PerfilSeccion, envergadura: float) -> void:
	var centro := seccion.caja().get_center()
	for lado: float in [-1.0, 1.0]:
		var x := envergadura * 0.5 * lado
		var normal := Vector3.RIGHT * lado
		var indice_centro := lamina.anadir_vertice(PerfilSeccion.punto_3d(x, centro), normal, Vector2.ZERO)
		var primero := lamina.num_vertices()
		for punto in seccion.puntos:
			lamina.anadir_vertice(PerfilSeccion.punto_3d(x, punto), normal, Vector2.ZERO)
		var n := seccion.numero()
		for k in n:
			lamina.anadir_triangulo(indice_centro, primero + k, primero + (k + 1) % n, false)


static func _remache(lamina: ConstructorLamina, seccion: PerfilSeccion, x: float, t: float,
		envergadura: float, uv_de: Callable, lado: float, diametro: float, altura: float) -> void:
	var marco := seccion.marco_en(t)
	lamina.anadir_remache(
		PerfilSeccion.punto_3d(x, marco["punto"]), PerfilSeccion.vector_3d(marco["normal"]),
		Vector3.RIGHT, PerfilSeccion.vector_3d(marco["tangente"]),
		uv_de.call(x + envergadura * 0.5, t), lado, diametro, altura)
