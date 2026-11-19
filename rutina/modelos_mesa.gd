class_name ModelosMesa
extends RefCounted
## Las formas de los objetos de la mesa de preparación, hechas con MallasSimples (cajas, cilindros, rectángulos y textos fusionados en
## una malla con el color en los vértices; un solo material sin sombreado). Cada función devuelve las partes de un objeto en su
## sistema propio (origen en el centro del fondo, +Y arriba, +Z de cara al alumno); ControladorRutina las fusiona y las coloca.
## Las medidas salen de data/rutina/ (ConfiguracionRutina) y los textos, de su campo «textos»: aquí no hay ningún valor técnico.
##
## Presupuesto (docs/propuesta-fase-3d.md, apartado 3.7): cilindros de 12–20 lados, sin tapas donde no se ven, y textos como geometría
## solo donde van sobre un bote redondo (las letras, ~18 triángulos cada una).

const METAL := Color(0.72, 0.74, 0.77)
const METAL_OSCURO := Color(0.42, 0.44, 0.47)
const ALUMINIO := Color(0.8, 0.82, 0.85)
const GRABADO := Color(0.36, 0.38, 0.42)
const PAPEL := Color(0.96, 0.96, 0.93)
const TINTA := Color(0.05, 0.05, 0.06)
const AMARILLO := Color(0.98, 0.82, 0.12)
const AZUL_BOTELLA := Color(0.28, 0.42, 0.62)
const VERDE_BOTELLA := Color(0.3, 0.5, 0.38)
const ROJO_SETA := Color(0.85, 0.08, 0.06)
const PLASTICO := Color(0.93, 0.93, 0.9)
## Arco máximo (radianes) que ocupa un texto enrollado en un bote: más ancho, se hace más pequeño (se leería mal por los lados).
const ARCO_MAXIMO_TEXTO := 1.9
const SEGMENTOS := 12


## Texto enrollado sobre un cilindro de radio `radio` a la altura `y`, de cara a +Z, con letras de `alto` (más pequeñas si no cabe en el
## arco máximo). Devuelve la parte.
static func texto_en_cilindro(cadena: String, alto: float, radio: float, y: float, color: Color, angulo: float = 0.0) -> Dictionary:
	var malla := MallasSimples.texto(cadena, alto)
	var ancho := _ancho(malla)
	if ancho > radio * ARCO_MAXIMO_TEXTO:
		malla = MallasSimples.texto(cadena, alto * radio * ARCO_MAXIMO_TEXTO / ancho)
	return MallasSimples.parte(malla, Transform3D(Basis(Vector3.UP, angulo), Vector3(0.0, y, 0.0)), color, radio)


## Texto plano de cara a +Z en esa pose, con letras de `alto` que caben en `ancho_maximo`.
static func texto_plano(cadena: String, alto: float, ancho_maximo: float, pose: Transform3D, color: Color) -> Dictionary:
	var malla := MallasSimples.texto(cadena, alto)
	var ancho := _ancho(malla)
	if ancho > ancho_maximo:
		malla = MallasSimples.texto(cadena, alto * ancho_maximo / ancho)
	return MallasSimples.parte(malla, pose, color)


static func _ancho(malla: TextMesh) -> float:
	var v: PackedVector3Array = malla.get_mesh_arrays()[Mesh.ARRAY_VERTEX]
	var minimo := INF
	var maximo := -INF
	for p in v:
		minimo = minf(minimo, p.x)
		maximo = maxf(maximo, p.x)
	return maximo - minimo if v.size() > 0 else 0.0


## Lata de metal con tapa, asa de alambre y etiqueta de papel con su texto (líneas separadas por «\n»; la primera, grande). franja:
## color de una franja sobre la etiqueta (la muestra del color de la pintura; transparente = sin franja).
static func lata(radio: float, alto: float, texto: String, alto_letra: float, color_etiqueta: Color,
		franja: Color = Color(0, 0, 0, 0)) -> Array:
	var partes: Array = []
	partes.append(MallasSimples.parte(MallasSimples.cilindro(radio, radio, alto, SEGMENTOS, false, true),
			Transform3D(Basis.IDENTITY, Vector3(0.0, alto * 0.5, 0.0)), METAL))
	# Tapa (un poco hundida) y el reborde de arriba y de abajo.
	partes.append(MallasSimples.parte(MallasSimples.cilindro(radio * 0.96, radio * 0.96, 0.002, SEGMENTOS, true, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, alto - 0.003, 0.0)), METAL_OSCURO))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(radio + 0.0015, radio + 0.0015, 0.005, SEGMENTOS, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, alto - 0.002, 0.0)), METAL_OSCURO))
	# Etiqueta de papel alrededor (sin tapas) y su texto, pegado a ella.
	var alto_etiqueta := alto * 0.62
	var y_etiqueta := alto * 0.46
	partes.append(MallasSimples.parte(MallasSimples.cilindro(radio + 0.0006, radio + 0.0006, alto_etiqueta, SEGMENTOS, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_etiqueta, 0.0)), color_etiqueta))
	if franja.a > 0.0:
		partes.append(MallasSimples.parte(MallasSimples.cilindro(radio + 0.0009, radio + 0.0009, alto_etiqueta * 0.14, SEGMENTOS, false, false),
				Transform3D(Basis.IDENTITY, Vector3(0.0, y_etiqueta + alto_etiqueta * 0.36, 0.0)), franja))
	var lineas := texto.split("\n")
	var y := y_etiqueta + (alto_letra * 0.75 if lineas.size() > 1 else 0.0)
	for k in lineas.size():
		var alto_k := alto_letra if k == 0 else alto_letra * 0.62
		partes.append(texto_en_cilindro(lineas[k], alto_k, radio + 0.0012, y, TINTA))
		y -= alto_k * 0.6 + alto_letra * 0.55
	# Asa de alambre: dos orejas a los lados y un arco por encima de la tapa (en el plano X-Y, se agarra de frente).
	for lado: float in [-1.0, 1.0]:
		partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.004, 0.012, 0.01)),
				Transform3D(Basis.IDENTITY, Vector3(lado * (radio + 0.002), alto * 0.85, 0.0)), METAL_OSCURO))
	partes.append_array(_arco_alambre(radio + 0.003, Vector3(0.0, alto * 0.85, 0.0), 3))
	return partes


## Arco de alambre (media circunferencia en el plano X-Y por encima de `centro`) hecho con tramos rectos.
static func _arco_alambre(radio: float, centro: Vector3, tramos: int) -> Array:
	var partes: Array = []
	for k in tramos:
		var a0 := PI * k / tramos
		var a1 := PI * (k + 1) / tramos
		var p0 := centro + Vector3(cos(a0) * radio, sin(a0) * radio, 0.0)
		var p1 := centro + Vector3(cos(a1) * radio, sin(a1) * radio, 0.0)
		partes.append(_varilla(p0, p1, 0.0015, METAL_OSCURO, 4))
	return partes


## Varilla (cilindro fino) de p0 a p1.
static func _varilla(p0: Vector3, p1: Vector3, radio: float, color: Color, segmentos: int = 6) -> Dictionary:
	var eje := p1 - p0
	var largo := eje.length()
	var y := eje / largo if largo > 0.0 else Vector3.UP
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	return MallasSimples.parte(MallasSimples.cilindro(radio, radio, largo, segmentos, false, false),
			Transform3D(Basis(x, y, z), (p0 + p1) * 0.5), color)


## Botella de metal (diluyente, disolvente): cuerpo rectangular, cuello y tapón, y el papel de la etiqueta en la cara de delante (el texto
## va aparte, en un Label3D plano: etiqueta_botella()).
static func botella(cfg: ConfiguracionRutina, color_cuerpo: Color) -> Array:
	var t := cfg.tamano_botella_m
	var partes: Array = [MallasSimples.parte(MallasSimples.caja(t), Transform3D(Basis.IDENTITY, Vector3(0.0, t.y * 0.5, 0.0)), color_cuerpo)]
	# Hombro, cuello y tapón.
	partes.append(MallasSimples.parte(MallasSimples.cilindro(cfg.radio_boca_botella_m * 1.6, t.z * 0.45, 0.02, 10, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, t.y + 0.01, 0.0)), color_cuerpo))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(cfg.radio_boca_botella_m, cfg.radio_boca_botella_m, cfg.alto_cuello_botella_m, 10, true, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, t.y + cfg.alto_cuello_botella_m * 0.5, 0.0)), METAL_OSCURO))
	var alto_etiqueta := t.y * 0.55
	var pose_etiqueta := Transform3D(Basis.IDENTITY, Vector3(0.0, t.y * 0.48, t.z * 0.5 + 0.0006))
	partes.append(MallasSimples.parte(MallasSimples.rectangulo(Vector2(t.x * 0.9, alto_etiqueta)), pose_etiqueta, PAPEL))
	return partes


## El vidrio del vaso de mezcla (tronco de cono abierto por arriba), en su sistema (origen en el centro del fondo).
static func vidrio_vaso(cfg: ConfiguracionRutina) -> Array:
	var grosor := 0.0012
	return [MallasSimples.parte(MallasSimples.cilindro(cfg.radio_boca_vaso_m + grosor, cfg.radio_fondo_vaso_m + grosor, cfg.alto_vaso_m, 18, false, true),
			Transform3D(Basis.IDENTITY, Vector3(0.0, cfg.alto_vaso_m * 0.5, 0.0)), Color.WHITE)]


## Las escalas impresas del vaso de mezcla, sobre tiras de papel claro (así se leen con el líquido oscuro de detrás): la de volumen (una marca
## cada marca_vaso_ml, más larga y con número cada marca_larga_vaso_ml, hasta escala_vaso_max_ml) y las columnas de mezcla de EscalasVaso (la
## base, base + endurecedor, y encima las marcas de diluyente al 5, 10 y 20 % con su porcentaje; la columna 2 : 1 : 1, con su tercera marca), y el
## borde marcado de la boca. Las alturas salen de la forma del vaso (vaso.altura_de_ml), no a ojo. Los números y los porcentajes son rectángulos
## de la fuente de segmentos (FuenteSegmentos): pocos triángulos. resalte: {} (nada) o {"columna": k, "hasta_ml": ml, "color": Color}: la tira
## iluminada de Fácil detrás de las marcas de esa columna, desde la base hasta ese volumen.
static func escalas_vaso(cfg: ConfiguracionRutina, vaso: VasoMezcla, resalte: Dictionary = {}) -> Array:
	var partes: Array = []
	var alfa := _pendiente_vaso(vaso)
	var paso := deg_to_rad(cfg.paso_columnas_grados)
	# --- La escala de ml.
	var angulo_ml := deg_to_rad(cfg.angulo_escala_ml_grados)
	var h_primera := vaso.altura_de_ml(cfg.marca_vaso_ml)
	var h_ultima := vaso.altura_de_ml(cfg.escala_vaso_max_ml)
	partes.append(_tira(vaso, alfa, angulo_ml, h_primera - 0.007, h_ultima + 0.009, paso * 1.1))
	var ml := cfg.marca_vaso_ml
	while ml <= cfg.escala_vaso_max_ml + 0.001:
		var larga := absf(fmod(ml + 0.001, cfg.marca_larga_vaso_ml)) < 0.01
		var h := vaso.altura_de_ml(ml)
		var ancho_marca := 0.012 if larga else 0.007
		# Las marcas a la derecha de la tira y los números, a su izquierda.
		var r := vaso.radio_a(h)
		partes.append(_en_pared(alfa, r, h, angulo_ml, 0.0075, 0.0, ancho_marca, 0.0016, TINTA, CAPA_TINTA))
		if larga:
			partes.append_array(_texto_pared("%d" % roundi(ml), cfg.alto_numeros_vaso_m, alfa, r, h, angulo_ml, -0.0005, ALINEA_DERECHA))
		ml += cfg.marca_vaso_ml
	# --- Las columnas de mezcla.
	var columnas := EscalasVaso.columnas(cfg)
	for c: Dictionary in columnas:
		var k := int(c["indice"])
		var angulo := deg_to_rad(cfg.angulo_primera_columna_grados + cfg.paso_columnas_grados * k)
		var alturas := EscalasVaso.alturas(vaso, c)
		var marcas: Array = c["marcas"]
		var h_base := alturas[0]
		var h_alta := alturas[alturas.size() - 1]
		partes.append(_tira(vaso, alfa, angulo, h_base - 0.008, h_alta + 0.0165, paso))
		if not resalte.is_empty() and int(resalte["columna"]) == k:
			var h_hasta := vaso.altura_de_ml(float(resalte["hasta_ml"]))
			partes.append(_resalte(vaso, alfa, angulo, h_base - 0.006, h_hasta + 0.006, paso, resalte["color"]))
		# Una raya fina que une todas las marcas: se ve de un vistazo qué columna es cuál.
		var h_medio := (h_base + h_alta) * 0.5
		partes.append(_en_pared(alfa, vaso.radio_a(h_medio), h_medio, angulo, 0.0, 0.0, 0.0012, h_alta - h_base, TINTA, CAPA_TINTA))
		var porcentajes := 0
		for i in marcas.size():
			var m: Dictionary = marcas[i]
			var h := alturas[i]
			var r := vaso.radio_a(h)
			var tipo: StringName = m["tipo"]
			if tipo == EscalasVaso.TIPO_DILUYENTE:
				partes.append(_en_pared(alfa, r, h, angulo, 0.0, 0.0, 0.005, 0.0016, TINTA, CAPA_TINTA))
				var etiqueta := "%s%%" % EscalasVaso.texto_numero(roundf(float(m["pct"])))
				# Los porcentajes alternan de lado (izquierda, derecha, izquierda…) para no pisarse: las marcas están a pocos mm.
				var a_la_derecha := (porcentajes % 2 == 1) or float(c["diluyente_pct"]) > 0.0
				var x_inicio := 0.0035 if a_la_derecha else -0.0035
				partes.append_array(_texto_pared(etiqueta, cfg.alto_letra_porcentajes_m, alfa, r, h, angulo, x_inicio,
						ALINEA_IZQUIERDA if a_la_derecha else ALINEA_DERECHA))
				porcentajes += 1
			else:
				partes.append(_en_pared(alfa, r, h, angulo, 0.0, 0.0, 0.014, 0.0022, TINTA, CAPA_TINTA))
		# El título de la columna arriba del todo.
		partes.append_array(_texto_pared(String(c["etiqueta"]), cfg.alto_numeros_vaso_m, alfa, vaso.radio_a(h_alta), h_alta + 0.0095, angulo, 0.0, ALINEA_CENTRO))
	# Borde marcado de la boca.
	partes.append(MallasSimples.parte(MallasSimples.cilindro(cfg.radio_boca_vaso_m + 0.0014, cfg.radio_boca_vaso_m + 0.0014, cfg.grosor_borde_m, 18, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, cfg.alto_vaso_m - cfg.grosor_borde_m * 0.5, 0.0)), cfg.color_borde_recipientes))
	return partes


const PAPEL_ESCALA := Color(0.96, 0.96, 0.92)
const ALINEA_IZQUIERDA := 0
const ALINEA_CENTRO := 1
const ALINEA_DERECHA := 2
## Cuánto sobresalen de la pared del vidrio (m): la tira de papel, la tira iluminada de Fácil y la tinta.
const CAPA_TIRA := 0.0014
const CAPA_RESALTE := 0.0016
const CAPA_TINTA := 0.0019
static var _unidad: QuadMesh = null


## Altura (m) de la marca de la base y de base + endurecedor de la columna k (la primera y la segunda de EscalasVaso).
static func alturas_columna(cfg: ConfiguracionRutina, vaso: VasoMezcla, k: int) -> Array:
	var v := cfg.columnas_mezcla_base_ml[k]
	var n := cfg.columnas_mezcla_razon[k]
	return [vaso.altura_de_ml(v), vaso.altura_de_ml(v * (1.0 + 1.0 / n))]


## Inclinación de la pared del vaso (radianes): lo que se abre hacia arriba. Los rectángulos pegados a la pared se inclinan lo mismo.
static func _pendiente_vaso(vaso: VasoMezcla) -> float:
	var a := vaso.perfil[0]
	var b := vaso.perfil[vaso.perfil.size() - 1]
	return atan2(b.y - a.y, b.x - a.x)


static func _rect_unidad() -> QuadMesh:
	if _unidad == null:
		_unidad = MallasSimples.rectangulo(Vector2.ONE)
	return _unidad


## Un rectángulo pegado a la pared del vaso: en el ángulo `angulo` (0 = de cara a +Z), desplazado `x_arco` (m a lo largo de la pared) y `y_pared`
## (m hacia arriba por la pared) de su punto a la altura h, de `ancho` × `alto`, girado `giro` en su plano, `capa` m por fuera del vidrio.
static func _en_pared(alfa: float, radio: float, h: float, angulo: float, x_arco: float, y_pared: float, ancho: float, alto: float,
		color: Color, capa: float, giro: float = 0.0) -> Dictionary:
	var a := angulo + x_arco / radio
	var b := Basis(Vector3.UP, a)
	var pos := Vector3(0.0, h + y_pared * cos(alfa), radio + 0.0012 + y_pared * sin(alfa) + capa)
	var base := b * Basis(Vector3.RIGHT, alfa) * Basis(Vector3.BACK, giro) * Basis.from_scale(Vector3(ancho, alto, 1.0))
	return MallasSimples.parte(_rect_unidad(), Transform3D(base, b * pos), color)


## La tira de papel claro de una escala: de la altura h0 a la h1, de un ancho angular (radianes) menos un margen del 8 %.
static func _tira(vaso: VasoMezcla, alfa: float, angulo: float, h0: float, h1: float, ancho_angular: float) -> Dictionary:
	var h := (h0 + h1) * 0.5
	var r := vaso.radio_a(h)
	var ancho := 2.0 * (r + 0.0012) * sin(ancho_angular * 0.46)
	return _en_pared(alfa, r, h, angulo, 0.0, 0.0, ancho, (h1 - h0) / cos(alfa), PAPEL_ESCALA, CAPA_TIRA)


## La tira iluminada de Fácil (detrás de las marcas, delante del papel).
static func _resalte(vaso: VasoMezcla, alfa: float, angulo: float, h0: float, h1: float, paso: float, color: Color) -> Dictionary:
	var h := (h0 + h1) * 0.5
	var r := vaso.radio_a(h)
	var ancho := 2.0 * (r + 0.0012) * sin(paso * 0.42)
	return _en_pared(alfa, r, h, angulo, 0.0, 0.0, ancho, (h1 - h0) / cos(alfa), color, CAPA_RESALTE)


## Un texto de segmentos pegado a la pared. x_inicio: dónde está el ancla (m a lo largo de la pared desde el ángulo `angulo`); alineacion: si el
## ancla es el borde izquierdo, el centro o el borde derecho del texto. Devuelve las partes (un rectángulo por trazo).
static func _texto_pared(cadena: String, alto: float, alfa: float, radio: float, h: float, angulo: float, x_inicio: float, alineacion: int) -> Array:
	var texto := FuenteSegmentos.componer(cadena, alto)
	var ancho_texto: float = texto["ancho"]
	var x0 := x_inicio
	if alineacion == ALINEA_CENTRO:
		x0 -= ancho_texto * 0.5
	elif alineacion == ALINEA_DERECHA:
		x0 -= ancho_texto
	var partes: Array = []
	for r: Dictionary in texto["rectangulos"]:
		partes.append(_en_pared(alfa, radio, h, angulo, x0 + float(r["x"]), float(r["y"]), float(r["ancho"]), float(r["alto"]), TINTA, CAPA_TINTA,
				float(r["giro"])))
	return partes


## La copa Ford 4 sobre su trípode, con la bandeja debajo, en el sistema de su sitio (origen en la tapa, bajo el orificio). Cuerpo de
## aluminio (cono hasta el orificio y cilindro), borde ancho con el canal del rebosadero (con sus bordes marcados), rótulo grabado «Ford Cup»
## y tres patas de varilla. Sin asa y sin número de serie (cada letra cuesta ~20 triángulos y el presupuesto de la mesa va justo).
static func copa(cfg: ConfiguracionRutina, texto: String) -> Array:
	var partes: Array = []
	var r := cfg.radio_copa_m
	var pared := 0.0022
	var y0 := cfg.altura_orificio_copa_m
	var y_cuerpo := y0 + cfg.alto_cono_copa_m
	var y_borde := y_cuerpo + cfg.alto_cilindro_copa_m
	# Bandeja (recoge lo que rebosa y lo que gotea).
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.17, 0.006, 0.17)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.003, 0.0)), METAL_OSCURO))
	# Orificio (boquilla), cono y cuerpo (por dentro se ve la cara de dentro del mismo cilindro).
	partes.append(MallasSimples.parte(MallasSimples.cilindro(0.0045, 0.0035, 0.005, 10, false, true),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y0 + 0.0015, 0.0)), ALUMINIO))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(r + pared, 0.0045, cfg.alto_cono_copa_m, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y0 + cfg.alto_cono_copa_m * 0.5, 0.0)), ALUMINIO))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(r + pared, r + pared, cfg.alto_cilindro_copa_m, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_cuerpo + cfg.alto_cilindro_copa_m * 0.5, 0.0)), ALUMINIO))
	# Borde ancho: el canal del rebosadero (un anillo más bajo y oscuro) y el labio de fuera.
	var canal := r + (cfg.radio_borde_copa_m - r) * 0.55
	partes.append(MallasSimples.parte(MallasSimples.cilindro(r, canal, 0.0006, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_borde, 0.0)), ALUMINIO))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(canal, cfg.radio_borde_copa_m, 0.0006, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_borde - 0.003, 0.0)), GRABADO))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(cfg.radio_borde_copa_m, cfg.radio_borde_copa_m, 0.006, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_borde - 0.004, 0.0)), ALUMINIO))
	# Borde marcado (naranja) en la boca de la copa y en el borde de fuera del canal del rebosadero.
	partes.append(MallasSimples.parte(MallasSimples.cilindro(r + 0.0035, r, 0.0004, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_borde + 0.0005, 0.0)), cfg.color_borde_recipientes))
	partes.append(MallasSimples.parte(MallasSimples.cilindro(canal + 0.0035, canal, 0.0004, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_borde - 0.0025, 0.0)), cfg.color_borde_recipientes))
	# Rótulo grabado.
	partes.append(texto_en_cilindro(texto, 0.0065, r + pared + 0.0004, y_cuerpo + cfg.alto_cilindro_copa_m * 0.62, GRABADO))
	# Trípode: un aro bajo el borde y tres patas de varilla hasta la bandeja (por detrás y a los lados: delante queda libre para la mano).
	var y_aro := y_borde - 0.012
	partes.append(MallasSimples.parte(MallasSimples.cilindro(r + pared + 0.003, r + pared + 0.003, 0.005, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y_aro, 0.0)), METAL_OSCURO))
	for grados: float in [60.0, 180.0, 300.0]:
		var d := Basis(Vector3.UP, deg_to_rad(grados)) * Vector3(0.0, 0.0, 1.0)
		var arriba := Vector3(0.0, y_aro, 0.0) + d * (r + pared + 0.003)
		var abajo := Vector3(0.0, 0.006, 0.0) + d * 0.075
		partes.append(_varilla(arriba, abajo, 0.0025, METAL_OSCURO, 4))
	return partes


## El vaso de recogida (plástico, abierto por arriba), en su sistema.
static func recogida(cfg: ConfiguracionRutina) -> Array:
	return [MallasSimples.parte(MallasSimples.cilindro(cfg.radio_recogida_m + 0.0015, cfg.radio_recogida_m + 0.0005, cfg.alto_recogida_m, SEGMENTOS, false, true),
			Transform3D(Basis.IDENTITY, Vector3(0.0, cfg.alto_recogida_m * 0.5, 0.0)), PLASTICO),
			MallasSimples.parte(MallasSimples.cilindro(cfg.radio_recogida_m + 0.003, cfg.radio_recogida_m + 0.003, 0.004, SEGMENTOS, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, cfg.alto_recogida_m - 0.002, 0.0)), PLASTICO.darkened(0.08)),
			# Borde marcado (naranja) en la boca.
			MallasSimples.parte(MallasSimples.cilindro(cfg.radio_recogida_m + 0.0045, cfg.radio_recogida_m, 0.0004, SEGMENTOS, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, cfg.alto_recogida_m + 0.0005, 0.0)), cfg.color_borde_recipientes)]


## El pulsador «Empezar la mezcla de nuevo»: caja amarilla con la seta roja y un cartel inclinado detrás con su texto.
static func pulsador(cfg: ConfiguracionRutina, texto: String) -> Array:
	var r := cfg.radio_pulsador_m
	var partes: Array = [MallasSimples.parte(MallasSimples.caja(Vector3(r * 3.0, 0.03, r * 3.0)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.0)), AMARILLO),
			MallasSimples.parte(MallasSimples.cilindro(r * 0.5, r * 0.5, 0.01, 12, false, false), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, 0.0)), METAL_OSCURO),
			MallasSimples.parte(MallasSimples.cilindro(r * 0.85, r, 0.012, 16, true, false), Transform3D(Basis.IDENTITY, Vector3(0.0, ALTO_PULSADOR_M - 0.006, 0.0)), ROJO_SETA)]
	# Cartel amarillo inclinado detrás de la seta (su texto va en un Label3D: pose_texto_pulsador()).
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(ANCHO_CARTEL_M, 0.05, 0.004)), pose_cartel_pulsador(cfg), AMARILLO))
	return partes


const ANCHO_CARTEL_M := 0.15


## Pose del cartel del pulsador (inclinado 30° hacia el alumno, detrás de la seta) en el sistema del pulsador.
static func pose_cartel_pulsador(cfg: ConfiguracionRutina) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-30.0)), Vector3(0.0, 0.03, -cfg.radio_pulsador_m * 1.5 - 0.02))


## Pose del texto del cartel (justo delante de su cara).
static func pose_texto_pulsador(cfg: ConfiguracionRutina) -> Transform3D:
	var cartel := pose_cartel_pulsador(cfg)
	return Transform3D(cartel.basis, cartel.origin + cartel.basis * Vector3(0.0, 0.0, 0.0025))


## Pose del texto de la etiqueta de una botella (en su sistema).
static func pose_texto_botella(cfg: ConfiguracionRutina) -> Transform3D:
	var t := cfg.tamano_botella_m
	return Transform3D(Basis.IDENTITY, Vector3(0.0, t.y * 0.48, t.z * 0.5 + 0.0012))


## Etiqueta plana (Label3D) de letra negra de `alto_letra` m de alto que cabe en `ancho_maximo`: para las botellas y el cartel del pulsador.
## Se dibuja en la pasada opaca (recorte con suavizado por cobertura), sin contorno: no es un objeto con transparencia.
static func etiqueta(texto: String, alto_letra: float, ancho_maximo: float) -> Label3D:
	var t := Label3D.new()
	t.text = texto
	t.font_size = 64
	t.outline_size = 0
	t.modulate = TINTA
	t.shaded = false
	t.double_sided = false
	t.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.line_spacing = -8.0
	# Una mayúscula mide unos 0,72 × font_size píxeles de la fuente.
	var pixel := alto_letra / (0.72 * t.font_size)
	var fuente := ThemeDB.fallback_font
	if fuente != null:
		var ancho_px := fuente.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, -1, t.font_size).x
		if ancho_px > 0.0:
			pixel = minf(pixel, ancho_maximo / ancho_px)
	t.pixel_size = pixel
	return t


## Altura (m) de la parte de arriba de la seta del pulsador sobre la tapa (caja de 3 cm, cuello y seta).
const ALTO_PULSADOR_M := 0.052


# --- El nivel del líquido (siempre legible) y los avisos de la copa ----------------------------------------------------------------

## El disco de líquido de la copa y del vaso de recogida, de radio 1 (se escala al radio del nivel): un disco del color del líquido (oscuro, de
## contraste) y, justo por fuera de su borde, el anillo de nivel (amarillo; verde con el recipiente lleno). Todo en el plano del nivel.
static func disco_de_nivel(cfg: ConfiguracionRutina, lleno: bool) -> ArrayMesh:
	var anillo := cfg.color_anillo_lleno if lleno else cfg.color_anillo_nivel
	return MallasSimples.fusionar([
		MallasSimples.parte(MallasSimples.cilindro(1.0, 1.0, 0.0006, 12, true, false), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0003, 0.0)), cfg.color_liquido),
		MallasSimples.parte(MallasSimples.cilindro(1.0 + cfg.ancho_anillo_relativo, 1.0, 0.0004, 12, false, false),
				Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0009, 0.0)), anillo)])


## El anillo de nivel del vaso de mezcla: una banda de radio 1 y `grosor_anillo_nivel_m` de alto (se escala al radio del nivel y se sube a su altura).
static func anillo_de_nivel_vaso(cfg: ConfiguracionRutina) -> ArrayMesh:
	return MallasSimples.fusionar([MallasSimples.parte(MallasSimples.cilindro(1.0, 1.0, cfg.grosor_anillo_nivel_m, 14, false, false),
			Transform3D.IDENTITY, cfg.color_anillo_nivel)])


## Lo que avisa la copa, en el sistema de su sitio (origen en la tapa, bajo el orificio): la zona del orificio, que se ilumina mientras una mano lo
## tapa, y, con la copa llena, el exceso que ha rebosado: una película en el canal del rebosadero y un hilo que cae por fuera a la bandeja, en
## el tono de contraste del líquido.
static func avisos_copa(cfg: ConfiguracionRutina, con_rebose: bool) -> ArrayMesh:
	var y0 := cfg.altura_orificio_copa_m
	var y_borde := y0 + cfg.alto_cono_copa_m + cfg.alto_cilindro_copa_m
	var r := cfg.radio_copa_m
	var canal := r + (cfg.radio_borde_copa_m - r) * 0.55
	# La zona del orificio: un aro ancho bajo el orificio (visto desde abajo y de lado).
	var partes: Array = [MallasSimples.parte(MallasSimples.cilindro(0.016, 0.009, 0.006, 14, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, y0 - 0.004, 0.0)), cfg.color_orificio_tapado)]
	if con_rebose:
		# Película en el canal (un poco por encima de su fondo) y el hilo por el lado de delante (+Z) hasta la bandeja.
		partes.append(MallasSimples.parte(MallasSimples.cilindro(canal, r + 0.0035, 0.0004, 16, false, false),
				Transform3D(Basis.IDENTITY, Vector3(0.0, y_borde - 0.0022, 0.0)), cfg.color_liquido))
		var x := cfg.radio_borde_copa_m + 0.002
		partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.007, y_borde - 0.012, 0.003)),
				Transform3D(Basis.IDENTITY, Vector3(0.0, (y_borde - 0.012) * 0.5 + 0.006, x)), cfg.color_liquido))
	return MallasSimples.fusionar(partes)


## Las partes de un nivel en un recipiente: el disco de líquido (tono de contraste) de radio `r` a la altura `y` y su anillo (por fuera del disco).
static func _partes_de_nivel(cfg: ConfiguracionRutina, r: float, y: float, anillo: Color) -> Array:
	return [MallasSimples.parte(MallasSimples.cilindro(r, r, 0.0006, 12, true, false), Transform3D(Basis.IDENTITY, Vector3(0.0, y + 0.0003, 0.0)),
					cfg.color_liquido),
			MallasSimples.parte(MallasSimples.cilindro(r * (1.0 + cfg.ancho_anillo_relativo), r, 0.0004, 12, false, false),
					Transform3D(Basis.IDENTITY, Vector3(0.0, y + 0.0009, 0.0)), anillo)]


## El vaso de recogida con su nivel (en su sistema): el vaso y, si lleva `ml`, el disco de líquido con su anillo a esa altura. Una malla por escalón de
## nivel (ControladorRutina las hace la primera vez que las pide y las guarda), así el líquido no es otra malla que dibujar.
static func recogida_con_nivel(cfg: ConfiguracionRutina, vaso: VasoMezcla, ml: float) -> ArrayMesh:
	var partes := recogida(cfg)
	if ml > 0.5:
		var r := vaso.radio_a(vaso.altura_de_ml(ml)) / (1.0 + cfg.ancho_anillo_relativo)
		partes.append_array(_partes_de_nivel(cfg, r, vaso.altura_de_ml(ml), cfg.color_anillo_nivel))
	return MallasSimples.fusionar(partes)


## El nivel del depósito de la pistola: en el sistema de la boca (origen en el centro de la boca, +Y arriba por el eje de la taza): el disco de
## líquido y su anillo a `ml` ml de nivel, y el borde de la boca marcado (la marca de «lleno»): naranja, o verde si está lleno.
static func nivel_deposito(cfg: ConfiguracionRutina, vaso: VasoMezcla, ml: float, lleno: bool) -> ArrayMesh:
	var h := vaso.altura_de_ml(ml)
	var r := vaso.radio_a(h)
	var alto := cfg.alto_deposito_m
	var anillo := cfg.color_anillo_lleno if lleno else cfg.color_anillo_nivel
	var partes: Array = [MallasSimples.parte(MallasSimples.cilindro(cfg.radio_deposito_m + 0.0045, cfg.radio_deposito_m - 0.001, 0.0004, 12, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0005, 0.0)), cfg.color_anillo_lleno if lleno else cfg.color_borde_recipientes)]
	if ml > 0.3:
		partes.append_array(_partes_de_nivel(cfg, r, h - alto, anillo))
	return MallasSimples.fusionar(partes)


## El soporte de la pistola (placa + clavija y, si se pide, un brazo hasta la pared), en su sistema: el origen es el agarre de la pistola colgada (+Z hacia el alumno; la boquilla mira
## a la placa). La pistola cuelga de la clavija por el guardamonte, con la taza hacia arriba.
## Lo que queda la cara de atrás de la placa por detrás del agarre de la pistola colgada (m): de ahí sale el brazo hacia la pared.
const ATRAS_PLACA_GANCHO_M := 0.17


static func gancho(largo_brazo: float = 0.0) -> Array:
	var metal := Color(0.35, 0.37, 0.4)
	var partes: Array = [MallasSimples.parte(MallasSimples.caja(Vector3(0.08, 0.42, 0.02)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, -0.16)), metal),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.016, 0.016, 0.12)), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.03, -0.09)), AMARILLO)]
	# Un brazo une la placa a la pared (largo_brazo m más atrás de la placa).
	if largo_brazo > 0.0:
		partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.03, 0.03, largo_brazo)),
				Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -ATRAS_PLACA_GANCHO_M - largo_brazo * 0.5)), metal))
	return partes
