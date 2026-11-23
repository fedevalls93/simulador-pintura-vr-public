extends RefCounted
## Generador "compuerta_tren": compuerta de tren de aterrizaje. Chapa exterior de
## curvatura simple (sigue el contorno del fuselaje), con pestañas de retorno
## plegadas hacia dentro arriba y abajo, filas de remaches de los refuerzos
## interiores y las orejetas de bisagra de acero asomando por el borde superior
## (enmascaradas: no se pintan).
##
## Se monta en el caballete en vertical, con la cara exterior hacia el alumno (+Z)
## y la línea de bisagra arriba, sobre un útil de montaje (costilla con la forma
## interior) para que la sujeción no marque la chapa curva. Sección vista desde la derecha:
##
##     ┌──╮  ← pestaña superior y plegado
##         )  ← chapa curva (radio_curvatura_m), convexa hacia el alumno
##     └──╯  ← pestaña inferior
##
## Extrusión a lo largo de X: superficie desarrollable, densidad de texel exacta.
##
## Parámetros (FichaPieza.parametros_generador), en metros:
##   ancho_m                    largo de la compuerta (horizontal)
##   alto_m                     altura de la chapa curva medida sobre ella (sin pestañas)
##   radio_curvatura_m          radio de la curva de la chapa
##   pestana_m                  largo del tramo recto de cada pestaña
##   radio_plegado_m            radio interior aproximado de los plegados
##   espesor_chapa_m            grosor de la chapa
##   radio_canto_m              radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   filas_remaches_m           posiciones de las filas horizontales de remaches, medidas
##                              sobre la chapa desde el borde superior de la parte curva, lista
##   columnas_remaches_x_m      posiciones de las filas verticales (0 = centro), lista
##   herrajes_x_m               posiciones de las orejetas de bisagra (0 = centro), lista
##   remache_paso_m, remache_diametro_m, remache_altura_m
##   lado_uv_m      (opcional)  metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional)  separación máxima entre vértices, 0,01 por defecto

## Medidas de las orejetas de bisagra (m).
const OREJETA_GROSOR_M := 0.006
const OREJETA_ALTO_M := 0.05
const OREJETA_FONDO_M := 0.014
const OREJETA_RADIO_BUJE_M := 0.008
## Distancia mínima de un remache a los extremos y a los plegados (m).
const MARGEN_REMACHES_M := 0.02
## Útil de montaje: grosor de la costilla y holgura con la chapa (m).
const UTIL_GROSOR_M := 0.012
const UTIL_HOLGURA_M := 0.002


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var p := func(clave: String, defecto: Variant = null) -> float:
		return float(ConstructorRejilla.parametro(ficha, clave, defecto))
	var ancho: float = p.call("ancho_m")
	var alto: float = p.call("alto_m")
	var radio: float = p.call("radio_curvatura_m")
	var pestana: float = p.call("pestana_m")
	var radio_plegado: float = p.call("radio_plegado_m")
	var espesor: float = p.call("espesor_chapa_m")
	var radio_canto: float = p.call("radio_canto_m")
	var paso_remache: float = p.call("remache_paso_m")
	var diametro: float = p.call("remache_diametro_m")
	var altura: float = p.call("remache_altura_m")
	var paso: float = p.call("paso_malla_m", 0.01)
	var filas: Array = ConstructorRejilla.parametro(ficha, "filas_remaches_m", [])
	var columnas: Array = ConstructorRejilla.parametro(ficha, "columnas_remaches_x_m", [])
	var herrajes: Array = ConstructorRejilla.parametro(ficha, "herrajes_x_m", [])
	if espesor >= radio_plegado:
		push_error("Pieza '%s': el radio de plegado debe ser mayor que el espesor de chapa." % ficha.id)

	var datos := seccion_compuerta(alto, radio, pestana, radio_plegado, paso)
	var seccion: PerfilSeccion = datos["seccion"]
	var t_curva_desde: float = datos["t_curva_desde"]
	var t_curva_hasta: float = datos["t_curva_hasta"]
	var desarrollo := Vector2(ancho, seccion.longitud)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	var uv_de := func(s: float, t: float) -> Vector2:
		return ConstructorRejilla.uv_desarrollo(s, t, desarrollo, lado)

	var lamina := ConstructorLamina.new(espesor, radio_canto)
	var xs := ConstructorRejilla.repartir(-ancho * 0.5, ancho * 0.5, paso)
	var primero := seccion.extruir(lamina, xs, uv_de)
	lamina.anadir_rejilla(primero, xs.size(), seccion.numero())

	var desde_x := -ancho * 0.5 + MARGEN_REMACHES_M
	var hasta_x := ancho * 0.5 - MARGEN_REMACHES_M
	for fila in filas:
		for x in ConstructorRejilla.repartir(desde_x, hasta_x, paso_remache):
			_remache(lamina, seccion, x, t_curva_desde + float(fila), ancho, uv_de, lado, diametro, altura)
	for columna in columnas:
		var desde_t := t_curva_desde + MARGEN_REMACHES_M
		var hasta_t := t_curva_hasta - MARGEN_REMACHES_M
		for t in ConstructorRejilla.repartir(desde_t, hasta_t, paso_remache):
			# Sin repetir los remaches donde se cruza con una fila horizontal.
			var repetido := false
			for fila in filas:
				repetido = repetido or absf(t - (t_curva_desde + float(fila))) < diametro * 1.5
			if not repetido:
				_remache(lamina, seccion, float(columna), t, ancho, uv_de, lado, diametro, altura)

	# Orejetas de bisagra: placas de acero que asoman por encima de la pestaña superior.
	var arriba := seccion.caja()
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	for x_herraje in herrajes:
		var x := float(x_herraje)
		var z := seccion.puntos[0].x + OREJETA_FONDO_M * 0.5
		var y_superior := arriba.end.y
		PrimitivasAuxiliares.caja(posiciones, normales, Vector3(x, y_superior + OREJETA_ALTO_M * 0.5 - 0.02, z),
			Vector3(OREJETA_GROSOR_M, OREJETA_ALTO_M, OREJETA_FONDO_M))
		PrimitivasAuxiliares.cilindro(posiciones, normales,
			Vector3(x, y_superior + OREJETA_ALTO_M - 0.02 - OREJETA_RADIO_BUJE_M, z), Vector3.RIGHT,
			OREJETA_RADIO_BUJE_M, OREJETA_GROSOR_M * 1.6)
	if not posiciones.is_empty():
		lamina.anadir_auxiliar("orejetas", posiciones, normales, PrimitivasAuxiliares.MATERIAL_ACERO, false)

	# Útil de montaje: costilla con la forma interior, cerrada entre las dos pestañas.
	var costilla := seccion.contorno_interior(espesor + UTIL_HOLGURA_M)
	var posiciones_util := PackedVector3Array()
	var normales_util := PackedVector3Array()
	PrimitivasAuxiliares.placa_seccion(posiciones_util, normales_util, costilla, 0.0, UTIL_GROSOR_M)
	lamina.anadir_auxiliar("util_montaje", posiciones_util, normales_util, PrimitivasAuxiliares.MATERIAL_ACERO, false)
	lamina.sujecion_m = PerfilSeccion.punto_3d(0.0, (costilla[0] + costilla[costilla.size() - 1]) * 0.5)
	lamina.anclaje_frontal = true
	return lamina.construir(lado, true)


## Sección abierta en el plano (z, y), de la punta de la pestaña superior a la de la
## inferior. Devuelve {"seccion", "t_curva_desde", "t_curva_hasta"} (arco donde
## empieza y acaba la parte curva).
static func seccion_compuerta(alto: float, radio: float, pestana: float, radio_plegado: float,
		paso: float) -> Dictionary:
	var beta := alto * 0.5 / radio
	var centro_curva := Vector2(-radio, 0.0)
	var seccion := PerfilSeccion.new()
	# Pestaña superior: va hacia atrás desde el plegado (aquí se recorre hacia delante).
	var p_arriba := centro_curva + Vector2(cos(beta), sin(beta)) * radio
	var n_arriba := Vector2(cos(beta), sin(beta))
	var subir := Vector2(-sin(beta), cos(beta))
	var centro_plegado := p_arriba - n_arriba * radio_plegado
	var inicio_pestana := centro_plegado + subir * radio_plegado
	seccion.anadir(inicio_pestana - n_arriba * pestana)
	seccion.anadir_recta(inicio_pestana, paso)
	var giro := atan2(n_arriba.y, n_arriba.x)
	seccion.anadir_arco(centro_plegado, radio_plegado, giro + PI * 0.5, giro, paso)
	var indice_desde := seccion.numero() - 1
	seccion.anadir_arco(centro_curva, radio, beta, -beta, paso)
	var indice_hasta := seccion.numero() - 1
	# Plegado y pestaña inferiores (simétricos).
	var n_abajo := Vector2(cos(beta), -sin(beta))
	var bajar := Vector2(-sin(beta), -cos(beta))
	var centro_plegado_abajo := centro_curva + n_abajo * radio - n_abajo * radio_plegado
	var giro_abajo := atan2(n_abajo.y, n_abajo.x)
	seccion.anadir_arco(centro_plegado_abajo, radio_plegado, giro_abajo, giro_abajo - PI * 0.5, paso)
	seccion.anadir_recta(centro_plegado_abajo + bajar * radio_plegado - n_abajo * pestana, paso)
	seccion.preparar(false)
	return {"seccion": seccion, "t_curva_desde": seccion.arcos[indice_desde],
		"t_curva_hasta": seccion.arcos[indice_hasta]}


static func _remache(lamina: ConstructorLamina, seccion: PerfilSeccion, x: float, t: float,
		ancho: float, uv_de: Callable, lado: float, diametro: float, altura: float) -> void:
	var marco := seccion.marco_en(t)
	lamina.anadir_remache(
		PerfilSeccion.punto_3d(x, marco["punto"]), PerfilSeccion.vector_3d(marco["normal"]),
		Vector3.RIGHT, PerfilSeccion.vector_3d(marco["tangente"]),
		uv_de.call(x + ancho * 0.5, t), lado, diametro, altura)
