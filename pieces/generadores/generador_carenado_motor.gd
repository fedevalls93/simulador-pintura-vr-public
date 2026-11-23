extends RefCounted
## Generador "carenado_motor": capó de motor, una superficie de revolución alrededor
## del eje del motor (eje X), con el labio de la toma de aire enrollado hacia dentro
## en el extremo delantero (izquierda) y los bordes de acceso: arriba la bisagra de
## piano (nudillos) por la que se abre el capó y abajo los cierres rápidos.
##
## Se monta en el caballete como va en el avión: eje del motor en horizontal,
## delante a la izquierda, y la cara exterior del lado del alumno (+Z). El caballete
## lo sujeta por dentro con un útil de montaje (costilla con la forma interior del
## capó), como los soportes de capós de los talleres.
##
## Meridiano (vista desde arriba; el alumno está abajo):
##
##     labio ╭──────────── cuerpo (radio_delantero → radio_maximo → radio_trasero) ──┐
##    (dentro)╰─ (labio interior hacia el motor)
##
## UV: U = longitud de arco del meridiano (labio interior, labio, cuerpo); V = arco
## de circunferencia medido desde el borde superior. Cada fila (V constante) es una
## circunferencia recorrida por su longitud real, así que la densidad de texel es
## exactamente uniforme (texels por m²). Como el radio cambia a lo largo del eje,
## los bordes de acceso están a la misma distancia (sobre la chapa) de la línea
## central del capó y el texel se inclina un poco en el labio (sin cambiar de área).
##
## Parámetros (FichaPieza.parametros_generador), en metros salvo donde se indica:
##   longitud_m                 largo del cuerpo a lo largo del eje (sin el labio)
##   radio_delantero_m          radio exterior junto al labio
##   radio_maximo_m             radio máximo
##   posicion_radio_maximo      dónde está el radio máximo (fracción de longitud_m)
##   radio_trasero_m            radio en el borde trasero (junta con el cortafuegos)
##   radio_labio_m              radio del labio de la toma de aire
##   labio_interior_m           lo que entra el labio por dentro (tramo recto)
##   alto_m                     anchura del capó medida sobre la chapa, de la bisagra a los cierres
##   espesor_chapa_m            grosor de la chapa
##   radio_canto_m              radio del redondeo del canto de la chapa (ver ConstructorLamina)
##   bisagra_margen_m           del borde superior al eje de los nudillos
##   bisagra_nudillo_largo_m, bisagra_hueco_m, bisagra_nudillo_diametro_m
##   cierres_numero             número de cierres en el borde inferior
##   cierres_margen_m           del borde inferior a los cierres
##   cierres_margen_extremos_m  del primer y último cierre a los extremos del cuerpo
##   cierre_diametro_m, cierre_altura_m
##   lado_uv_m      (opcional)  metros que ocupa el cuadrado UV completo
##   paso_malla_m   (opcional)  separación máxima entre vértices, 0,01 por defecto

## Distancia mínima de los nudillos a los extremos del cuerpo (m).
const MARGEN_NUDILLOS_M := 0.02
## Útil de montaje: grosor de la costilla, holgura con la chapa y puntos del arco.
const UTIL_GROSOR_M := 0.012
const UTIL_HOLGURA_M := 0.002
const UTIL_PUNTOS := 32


func generar(ficha: FichaPieza) -> PiezaGenerada:
	var p := func(clave: String, defecto: Variant = null) -> float:
		return float(ConstructorRejilla.parametro(ficha, clave, defecto))
	var alto: float = p.call("alto_m")
	var espesor: float = p.call("espesor_chapa_m")
	var radio_canto: float = p.call("radio_canto_m")
	var paso: float = p.call("paso_malla_m", 0.01)
	var datos_meridiano := meridiano(p.call("longitud_m"), p.call("radio_delantero_m"),
		p.call("radio_maximo_m"), p.call("posicion_radio_maximo"), p.call("radio_trasero_m"),
		p.call("radio_labio_m"), p.call("labio_interior_m"), paso)
	var perfil: PerfilSeccion = datos_meridiano["perfil"]
	var s_cuerpo: float = datos_meridiano["s_cuerpo"]
	for radio in perfil.puntos:
		if alto * 0.5 / radio.y >= PI * 0.5:
			push_error("Pieza '%s': alto_m es demasiado grande para el radio del labio (pasaría de 180°)." % ficha.id)
			return null

	var desarrollo := Vector2(perfil.longitud, alto)
	var lado := ConstructorRejilla.lado_uv(ficha, desarrollo)
	var uv_de := func(s: float, t: float) -> Vector2:
		return ConstructorRejilla.uv_desarrollo(s, t, desarrollo, lado)

	var lamina := ConstructorLamina.new(espesor, radio_canto)
	var valores_t := ConstructorRejilla.repartir(0.0, alto, paso)
	for t in valores_t:
		for k in perfil.numero():
			var datos := punto_revolucion(perfil.puntos[k], perfil.normales[k], t, alto)
			lamina.anadir_vertice(datos[0], datos[1], uv_de.call(perfil.arcos[k], t))
	lamina.anadir_rejilla(0, perfil.numero(), valores_t.size())

	var en := func(s: float, t: float) -> Dictionary:
		return marco_revolucion(perfil, s, t, alto)
	# Bisagra de piano en el borde superior (solo en el cuerpo).
	var largo_nudillo: float = p.call("bisagra_nudillo_largo_m")
	var hueco: float = p.call("bisagra_hueco_m")
	var diametro_nudillo: float = p.call("bisagra_nudillo_diametro_m")
	var t_bisagra: float = p.call("bisagra_margen_m")
	var s := s_cuerpo + MARGEN_NUDILLOS_M + largo_nudillo * 0.5
	while s + largo_nudillo * 0.5 <= perfil.longitud - MARGEN_NUDILLOS_M:
		var marco: Dictionary = en.call(s, t_bisagra)
		lamina.anadir_cabeza(marco["punto"], marco["normal"], marco["eje_u"], marco["eje_v"],
			uv_de.call(s, t_bisagra), lado, largo_nudillo - diametro_nudillo, diametro_nudillo,
			diametro_nudillo * 0.8)
		s += largo_nudillo + hueco
	# Cierres rápidos en el borde inferior.
	var numero_cierres := int(ConstructorRejilla.parametro(ficha, "cierres_numero"))
	var t_cierres := alto - float(p.call("cierres_margen_m"))
	var margen_extremos: float = p.call("cierres_margen_extremos_m")
	var s_cierres := ConstructorRejilla.repartir(s_cuerpo + margen_extremos, perfil.longitud - margen_extremos,
		(perfil.longitud - s_cuerpo - 2.0 * margen_extremos) / maxi(1, numero_cierres - 1))
	for s_cierre in s_cierres:
		var marco: Dictionary = en.call(s_cierre, t_cierres)
		lamina.anadir_remache(marco["punto"], marco["normal"], marco["eje_u"], marco["eje_v"],
			uv_de.call(s_cierre, t_cierres), lado, p.call("cierre_diametro_m"), p.call("cierre_altura_m"))

	# Útil de montaje: costilla en el centro del cuerpo con la forma interior del capó,
	# cerrada por la cuerda entre la bisagra y los cierres.
	var centro_cuerpo: Vector2 = perfil.marco_en(s_cuerpo + (perfil.longitud - s_cuerpo) * 0.5)["punto"]
	var x_util := centro_cuerpo.x
	var radio_util := centro_cuerpo.y
	var angulo_borde := alto * 0.5 / radio_util
	var radio_costilla := radio_util - espesor - UTIL_HOLGURA_M
	var costilla := PackedVector2Array()
	for k in UTIL_PUNTOS + 1:
		var angulo := lerpf(angulo_borde, -angulo_borde, float(k) / UTIL_PUNTOS)
		costilla.append(Vector2(cos(angulo), sin(angulo)) * radio_costilla)
	var posiciones := PackedVector3Array()
	var normales := PackedVector3Array()
	PrimitivasAuxiliares.placa_seccion(posiciones, normales, costilla, x_util, UTIL_GROSOR_M)
	lamina.anadir_auxiliar("util_montaje", posiciones, normales, PrimitivasAuxiliares.MATERIAL_ACERO, false)
	lamina.sujecion_m = Vector3(x_util, 0.0, radio_costilla * cos(angulo_borde))
	lamina.anclaje_frontal = true
	return lamina.construir(lado, true)


## Meridiano en el plano (x, r) — Vector2.x = posición en el eje, Vector2.y = radio —
## recorrido de izquierda a derecha en U: labio interior, labio y cuerpo.
## Devuelve {"perfil": PerfilSeccion, "s_cuerpo": arco donde empieza el cuerpo}.
static func meridiano(longitud: float, radio_delantero: float, radio_maximo: float,
		posicion_maximo: float, radio_trasero: float, radio_labio: float, labio_interior: float,
		paso: float) -> Dictionary:
	var x_labio := -longitud * 0.5
	var radio_interior := radio_delantero - 2.0 * radio_labio
	var perfil := PerfilSeccion.new()
	perfil.anadir(Vector2(x_labio + labio_interior, radio_interior))
	perfil.anadir_recta(Vector2(x_labio, radio_interior), paso)
	# Labio: semicírculo hacia delante, de dentro (abajo en el dibujo) a fuera.
	perfil.anadir_arco(Vector2(x_labio, radio_delantero - radio_labio), radio_labio,
		-PI * 0.5, -PI * 1.5, paso, PI / 30.0)
	var indice_cuerpo := perfil.numero() - 1
	# Cuerpo: curva en S suave (pendiente 0 al principio, en el máximo y al final).
	for x in ConstructorRejilla.repartir(0.0, 1.0, paso / longitud).slice(1):
		perfil.anadir(Vector2(x_labio + x * longitud,
			radio_cuerpo(x, radio_delantero, radio_maximo, posicion_maximo, radio_trasero)))
	perfil.preparar(false)
	return {"perfil": perfil, "s_cuerpo": perfil.arcos[indice_cuerpo]}


## Radio del cuerpo a la fracción x (0–1) de su longitud.
static func radio_cuerpo(x: float, radio_delantero: float, radio_maximo: float,
		posicion_maximo: float, radio_trasero: float) -> float:
	if x <= posicion_maximo:
		return lerpf(radio_delantero, radio_maximo, (1.0 - cos(PI * x / posicion_maximo)) * 0.5)
	return lerpf(radio_maximo, radio_trasero, (1.0 - cos(PI * (x - posicion_maximo) / (1.0 - posicion_maximo))) * 0.5)


## Punto y normal de la superficie de revolución para un punto del meridiano y un
## arco t medido desde el borde superior (el centro del capó, t = alto / 2, mira a +Z).
static func punto_revolucion(punto_meridiano: Vector2, normal_meridiano: Vector2, t: float, alto: float) -> Array:
	var radio := punto_meridiano.y
	var angulo := (alto * 0.5 - t) / radio
	var posicion := Vector3(punto_meridiano.x, radio * sin(angulo), radio * cos(angulo))
	var normal := Vector3(normal_meridiano.x, normal_meridiano.y * sin(angulo), normal_meridiano.y * cos(angulo))
	return [posicion, normal.normalized()]


## Punto, normal y derivadas de la posición por metro de U y de V en (s, t). Las
## dos derivadas no son perpendiculares donde el radio cambia (cizalla).
static func marco_revolucion(perfil: PerfilSeccion, s: float, t: float, alto: float) -> Dictionary:
	var marco := perfil.marco_en(s)
	var datos := punto_revolucion(marco["punto"], marco["normal"], t, alto)
	var delta := 0.0005
	var antes_u := punto_revolucion(perfil.marco_en(s - delta)["punto"], marco["normal"], t, alto)[0] as Vector3
	var despues_u := punto_revolucion(perfil.marco_en(s + delta)["punto"], marco["normal"], t, alto)[0] as Vector3
	var antes_v := punto_revolucion(marco["punto"], marco["normal"], t - delta, alto)[0] as Vector3
	var despues_v := punto_revolucion(marco["punto"], marco["normal"], t + delta, alto)[0] as Vector3
	return {"punto": datos[0], "normal": datos[1],
		"eje_u": (despues_u - antes_u) / (2.0 * delta), "eje_v": (despues_v - antes_v) / (2.0 * delta)}
