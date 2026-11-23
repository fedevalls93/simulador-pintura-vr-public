extends RefCounted
## Generador "seccion_fuselaje": tramo cilíndrico de fuselaje (barril) con las
## cuadernas marcadas por sus filas de remaches y una ventanilla enmascarada.
##
## Se monta en un soporte giratorio (dos torres con un eje que entra por los
## extremos), con el eje del fuselaje en horizontal (eje X). Se pinta la mitad que
## mira al alumno, de la cumbrera (arriba) a la quilla (abajo): `arco_pintable_grados`.
## La otra mitad se pinta girando la sección (otra práctica): aquí es aluminio
## desnudo (superficie 1). Las líneas de la cumbrera y la quilla son líneas de
## empalme con la otra mitad.
##
## Vista desde la derecha:            Vista de frente (cara pintable):
##          cumbrera                  ┌────┬──────────┬────┐  cumbrera
##        ╭────────╮                  │    •          •    │
##       │    eje   │  ← alumno       │    •  ╭───╮   •    │  • remaches de cuaderna
##        ╰────────╯                  │    •  ╰───╯   •    │  ventanilla
##           quilla                   └────┴──────────┴────┘  quilla
##
## UV: U = posición a lo largo del eje, V = arco desde la cumbrera. El cilindro es
## desarrollable: densidad de texel exacta. La ventanilla es un hueco de esquinas
## redondeadas (AnilloContorno) tapado con papel de enmascarar (malla auxiliar con
## colisión, para que el rayo de medida no se cuele por el hueco).
##
## Parámetros (FichaPieza.parametros_generador), en metros salvo donde se indica:
##   diametro_m                 diámetro exterior del fuselaje
##   largo_m                    largo del tramo
##   arco_pintable_grados       arco que se pinta, centrado en el alumno (180 = media sección)
##   espesor_chapa_m            grosor del revestimiento
##   radio_canto_m              radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   cuadernas_x_m              posición de cada cuaderna a lo largo del eje (0 = centro), lista
##   remache_paso_m, remache_diametro_m, remache_altura_m   remaches de las cuadernas
##   ventanilla_x_m             centro de la ventanilla a lo largo del eje (0 = centro)
##   ventanilla_angulo_grados   altura del centro de la ventanilla (0 = a la altura del eje)
##   ventanilla_ancho_m         ancho (a lo largo del eje)
##   ventanilla_alto_m          alto medido sobre el revestimiento
##   ventanilla_radio_esquina_m radio de las esquinas
##   ventanilla_marco_m         franja alrededor de la ventanilla en la que la malla se
##                              adapta a su contorno (no cambia el aspecto)
##   lado_uv_m      (opcional)  metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional)  separación entre vértices, 0,025 por defecto (la curva
##                              es suave: con 2,5 cm la cuerda se separa 0,1 mm del cilindro)
##   paso_fino_m    (opcional)  separación cerca de la ventanilla, 0,01 por defecto

## Vueltas de vértices entre el hueco rectangular de la rejilla y la ventanilla.
const ANILLOS_VENTANILLA := 4
## Lo que queda hundido el papel de la ventanilla bajo el revestimiento (m).
const HUNDIMIENTO_PAPEL_M := 0.003
## Distancia mínima de un remache al límite de la cara pintable (m).
const MARGEN_REMACHES_M := 0.012


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var p := func(clave: String, defecto: Variant = null) -> float:
		return float(ConstructorRejilla.parametro(ficha, clave, defecto))
	var radio: float = p.call("diametro_m") * 0.5
	var largo: float = p.call("largo_m")
	var espesor: float = p.call("espesor_chapa_m")
	var radio_canto: float = p.call("radio_canto_m")
	var paso: float = p.call("paso_malla_m", 0.025)
	var paso_fino: float = p.call("paso_fino_m", 0.01)
	var paso_remache: float = p.call("remache_paso_m")
	var diametro: float = p.call("remache_diametro_m")
	var altura: float = p.call("remache_altura_m")
	var cuadernas: Array = ConstructorRejilla.parametro(ficha, "cuadernas_x_m", [])
	var vuelta := TAU * radio
	var t_pintable := deg_to_rad(p.call("arco_pintable_grados")) * radio
	# Arco t medido desde el borde superior de la cara pintable.
	var angulo_superior := t_pintable * 0.5 / radio

	# Ventanilla en coordenadas desarrolladas (s a lo largo, t desde arriba).
	var centro_ventanilla := Vector2(largo * 0.5 + float(p.call("ventanilla_x_m")),
		(angulo_superior - deg_to_rad(p.call("ventanilla_angulo_grados"))) * radio)
	var semiejes := Vector2(p.call("ventanilla_ancho_m"), p.call("ventanilla_alto_m")) * 0.5
	var radio_esquina: float = p.call("ventanilla_radio_esquina_m")
	var marco: float = p.call("ventanilla_marco_m")
	var hueco := Rect2(centro_ventanilla - semiejes - Vector2.ONE * marco, (semiejes + Vector2.ONE * marco) * 2.0)
	if not Rect2(0.0, 0.0, largo, t_pintable).grow(-0.01).encloses(hueco):
		push_error("Pieza '%s': la ventanilla (con su marco) se sale de la cara pintable." % ficha.id)
		return null

	var desarrollo := Vector2(largo, t_pintable)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	var uv_de := func(s: float, t: float) -> Vector2:
		return ConstructorRejilla.uv_desarrollo(s, clampf(t, 0.0, t_pintable), desarrollo, lado)
	var punto_de := func(s: float, t: float) -> Array:
		var angulo := angulo_superior - t / radio
		var normal := Vector3(0.0, sin(angulo), cos(angulo))
		return [Vector3(s - largo * 0.5, 0.0, 0.0) + normal * radio, normal]

	# Columnas (s) y filas (t) con líneas justo en los bordes del hueco y más finas en él.
	var valores_s := _tramos([0.0, hueco.position.x, hueco.end.x, largo], [paso, paso_fino, paso])
	var valores_t := _tramos([0.0, hueco.position.y, hueco.end.y, t_pintable, vuelta], [paso, paso_fino, paso, paso])
	valores_t.remove_at(valores_t.size() - 1)  # la última fila es la primera: sección cerrada
	var i0 := valores_s.find(hueco.position.x)
	var i1 := valores_s.find(hueco.end.x)
	var j0 := valores_t.find(hueco.position.y)
	var j1 := valores_t.find(hueco.end.y)
	var j_pintable := valores_t.find(t_pintable)

	var lamina := ConstructorLamina.new(espesor, radio_canto)
	for t in valores_t:
		for s in valores_s:
			var datos: Array = punto_de.call(s, t)
			lamina.anadir_vertice(datos[0], datos[1], uv_de.call(s, t))
	var tipo := func(i: int, j: int) -> int:
		if i >= i0 and i < i1 and j >= j0 and j < j1:
			return ConstructorLamina.HUECO
		return ConstructorLamina.PINTABLE if j < j_pintable else ConstructorLamina.NO_PINTABLE
	lamina.anadir_rejilla(0, valores_s.size(), valores_t.size(), tipo, true)
	var lazo := AnilloContorno.lazo_rejilla(0, valores_s.size(), valores_s, valores_t, i0, i1, j0, j1)
	AnilloContorno.unir(lamina, lazo["indices"], lazo["st"], centro_ventanilla, semiejes, radio_esquina,
		ANILLOS_VENTANILLA, punto_de, uv_de)
	_anadir_papel_ventanilla(lamina, centro_ventanilla, semiejes, radio_esquina, paso_fino, punto_de,
		radio - espesor - HUNDIMIENTO_PAPEL_M, radio)

	# Remaches de las cuadernas: en la cara pintable y, sin pintar, en la otra mitad.
	for x_cuaderna in cuadernas:
		var s := largo * 0.5 + float(x_cuaderna)
		for tramo in [Vector2(0.0, t_pintable), Vector2(t_pintable, vuelta)]:
			var numero := maxi(1, roundi((tramo.y - tramo.x) / paso_remache))
			for k in numero:
				var t: float = tramo.x + (tramo.y - tramo.x) * (k + 0.5) / numero
				var pintable: bool = tramo.x == 0.0
				if pintable and (t < MARGEN_REMACHES_M or t > t_pintable - MARGEN_REMACHES_M):
					continue
				if hueco.grow(diametro).has_point(Vector2(s, t)):
					continue
				var datos: Array = punto_de.call(s, t)
				var angulo := angulo_superior - t / radio
				lamina.anadir_remache(datos[0], datos[1], Vector3.RIGHT, Vector3(0.0, -cos(angulo), sin(angulo)),
					uv_de.call(s, t), lado, diametro, altura, pintable)

	lamina.soporte = PiezaGenerada.SOPORTE_GIRATORIO
	lamina.puntos_sujecion = PackedVector3Array([Vector3(-largo * 0.5, 0.0, 0.0), Vector3(largo * 0.5, 0.0, 0.0)])
	lamina.radio_sujecion_m = radio - espesor
	# El puesto pone el revestimiento (a la altura del eje) en su plano z = 0.
	lamina.anclaje_m = Vector3(0.0, 0.0, radio)
	return lamina.construir(lado, true)


## Valores entre cada par de cortes con el paso de su tramo, sin repetir los cortes.
static func _tramos(cortes: Array, pasos: Array) -> PackedFloat64Array:
	var valores := PackedFloat64Array([cortes[0]])
	for k in pasos.size():
		var tramo := ConstructorRejilla.repartir(cortes[k], cortes[k + 1], pasos[k])
		for v in tramo.slice(1):
			valores.append(v)
		valores[valores.size() - 1] = cortes[k + 1]
	return valores


## Papel de enmascarar que tapa la ventanilla, un poco hundido bajo el revestimiento.
static func _anadir_papel_ventanilla(lamina: ConstructorLamina, centro: Vector2, semiejes: Vector2,
		radio_esquina: float, paso: float, punto_de: Callable, radio_papel: float, radio: float) -> void:
	var escala := radio_papel / radio
	var contorno := PackedVector3Array()
	var normales := PackedVector3Array()
	for punto in AnilloContorno.contorno(centro, semiejes, radio_esquina, paso):
		var datos: Array = punto_de.call(punto.x, punto.y)
		var posicion: Vector3 = datos[0]
		contorno.append(Vector3(posicion.x, posicion.y * escala, posicion.z * escala))
		normales.append(datos[1])
	var datos_centro: Array = punto_de.call(centro.x, centro.y)
	var posicion_centro: Vector3 = datos_centro[0]
	var posiciones := PackedVector3Array()
	var normales_triangulos := PackedVector3Array()
	PrimitivasAuxiliares.abanico(posiciones, normales_triangulos,
		Vector3(posicion_centro.x, posicion_centro.y * escala, posicion_centro.z * escala), datos_centro[1],
		contorno, normales)
	lamina.anadir_auxiliar("ventanilla_enmascarada", posiciones, normales_triangulos,
		PrimitivasAuxiliares.MATERIAL_PAPEL, true)
