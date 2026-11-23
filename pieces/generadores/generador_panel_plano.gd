extends RefCounted
## Generador "panel_plano": chapa plana rectangular (panel de calibración).
##
## Parámetros (FichaPieza.parametros_generador):
##   ancho_m, alto_m          medidas de la chapa (m)
##   espesor_chapa_m          grosor de la chapa (m)
##   radio_canto_m            radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   lado_uv_m      (opcional) metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional) separación máxima entre vértices (m), 0,01 por defecto


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var ancho := float(ConstructorRejilla.parametro(ficha, "ancho_m"))
	var alto := float(ConstructorRejilla.parametro(ficha, "alto_m"))
	var espesor := float(ConstructorRejilla.parametro(ficha, "espesor_chapa_m"))
	var radio_canto := float(ConstructorRejilla.parametro(ficha, "radio_canto_m"))
	var paso := float(ConstructorRejilla.parametro(ficha, "paso_malla_m", 0.01))
	var desarrollo := Vector2(ancho, alto)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)

	var valores_s := ConstructorRejilla.repartir(0.0, ancho, paso)
	var valores_t := ConstructorRejilla.repartir(0.0, alto, paso)
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	for t in valores_t:
		for s in valores_s:
			posiciones.append(Vector3(s - ancho * 0.5, alto * 0.5 - t, 0.0))
			normales.append(Vector3.BACK)
			uvs.append(ConstructorRejilla.uv_desarrollo(s, t, desarrollo, lado))
	var constructor := ConstructorRejilla.new(posiciones, normales, uvs, valores_s.size(), valores_t.size(), espesor, radio_canto)
	return constructor.construir(lado)
