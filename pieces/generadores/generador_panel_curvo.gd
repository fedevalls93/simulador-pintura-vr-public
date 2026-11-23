extends RefCounted
## Generador "panel_curvo": chapa de doble curvatura suave, convexa hacia el
## alumno (tipo carenado).
##
## La superficie es un trozo de toro: curvatura horizontal 1/radio_horizontal_m
## en la fila central y vertical 1/radio_vertical_m. La rejilla se reparte por
## longitud de arco (cada fila mide exactamente ancho_m y la columna central
## alto_m), así que las UV casi no se deforman: la densidad de texel es uniforme.
##
## Parámetros (FichaPieza.parametros_generador):
##   ancho_m, alto_m          medidas desarrolladas (sobre la superficie) (m)
##   radio_horizontal_m       radio de curvatura en horizontal (m)
##   radio_vertical_m         radio de curvatura en vertical (m)
##   espesor_chapa_m          grosor de la chapa (m)
##   radio_canto_m            radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   lado_uv_m      (opcional) metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional) separación máxima entre vértices (m), 0,01 por defecto


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var ancho := float(ConstructorRejilla.parametro(ficha, "ancho_m"))
	var alto := float(ConstructorRejilla.parametro(ficha, "alto_m"))
	var radio_h := float(ConstructorRejilla.parametro(ficha, "radio_horizontal_m"))
	var radio_v := float(ConstructorRejilla.parametro(ficha, "radio_vertical_m"))
	var espesor := float(ConstructorRejilla.parametro(ficha, "espesor_chapa_m"))
	var radio_canto := float(ConstructorRejilla.parametro(ficha, "radio_canto_m"))
	var paso := float(ConstructorRejilla.parametro(ficha, "paso_malla_m", 0.01))
	var desarrollo := Vector2(ancho, alto)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	# Radio del círculo que recorre el centro del tubo del toro.
	var radio_centro := radio_h - radio_v

	var valores_s := ConstructorRejilla.repartir(0.0, ancho, paso)
	var valores_t := ConstructorRejilla.repartir(0.0, alto, paso)
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	for t in valores_t:
		var phi := (alto * 0.5 - t) / radio_v
		var rho := radio_centro + radio_v * cos(phi)
		if rho <= 0.0:
			push_error("Pieza '%s': radios incompatibles con el alto (la superficie se cierra)." % ficha.id)
			rho = 0.001
		for s in valores_s:
			var theta := (s - ancho * 0.5) / rho
			posiciones.append(Vector3(rho * sin(theta), radio_v * sin(phi), rho * cos(theta) - radio_h))
			normales.append(Vector3(cos(phi) * sin(theta), sin(phi), cos(phi) * cos(theta)).normalized())
			uvs.append(ConstructorRejilla.uv_desarrollo(s, t, desarrollo, lado))
	# Centrar en la caja envolvente para que el origen quede en el centro de la pieza.
	var caja := AABB(posiciones[0], Vector3.ZERO)
	for p in posiciones:
		caja = caja.expand(p)
	var desplazamiento := Vector3(0.0, 0.0, -(caja.position.z + caja.end.z) * 0.5)
	for k in posiciones.size():
		posiciones[k] += desplazamiento
	var constructor := ConstructorRejilla.new(posiciones, normales, uvs, valores_s.size(), valores_t.size(), espesor, radio_canto)
	return constructor.construir(lado)
