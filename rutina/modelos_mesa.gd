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


## Las escalas impresas del vaso medidor, sobre tiras de papel claro (así se leen con el líquido oscuro de detrás): la de volumen (una marca cada
## marca_vaso_ml, más larga y con número cada marca_larga_vaso_ml, hasta escala_vaso_max_ml) y la ESCALERA de relaciones de EscalasVaso. Para cada
## relación n : 1: a la izquierda el número n con su línea del PRIMER componente (n partes), en el centro un escalón y la línea del SEGUNDO componente
## (n + 1 partes) con su número a la derecha, y más a la derecha la regla de DILUYENTE (marcas cada 5 % desde la línea del segundo componente, con número en
## las que dice data/ y en las extra de las fichas; son % del volumen: cuesta menos dibujar el signo «%» que repetirlo en cada regla). Las relaciones pares llevan su regla desplazada a un lado para que no se pisen con las de arriba y abajo. Las alturas
## salen de la forma del vaso (vaso.altura_de_ml), no a ojo. Los números son rectángulos de la fuente de segmentos (FuenteSegmentos): pocos triángulos.
## También el borde marcado de la boca. resalte: {} (nada) o {"escalon": i, "pct_ml": ml (0 = sin marca de diluyente), "color": Color}: la tira iluminada de
## Fácil detrás del escalón de esa relación y de su marca de diluyente.
static func escalas_vaso(cfg: ConfiguracionRutina, vaso: VasoMezcla, resalte: Dictionary = {}) -> Array:
	var partes: Array = []
	var alfa := _pendiente_vaso(vaso)
	# --- La escala de ml: marcas a la derecha de una tira y números a su izquierda.
	var angulo_ml := deg_to_rad(cfg.angulo_escala_ml_grados)
	var h_primera := vaso.altura_de_ml(cfg.marca_vaso_ml)
	var h_ultima := vaso.altura_de_ml(cfg.escala_vaso_max_ml)
	partes.append_array(_tiras(vaso, alfa, angulo_ml, h_primera - 0.007, h_ultima + 0.009, -0.0155, 0.0155))
	var ml := cfg.marca_vaso_ml
	while ml <= cfg.escala_vaso_max_ml + 0.001:
		var larga := absf(fmod(ml + 0.001, cfg.marca_larga_vaso_ml)) < 0.01
		var h := vaso.altura_de_ml(ml)
		var ancho_marca := 0.012 if larga else 0.007
		var r := vaso.radio_a(h)
		partes.append(_en_pared(alfa, r, h, angulo_ml, 0.0075, 0.0, ancho_marca, 0.0016, TINTA, CAPA_TINTA))
		if larga:
			partes.append_array(_texto_pared("%d" % roundi(ml), cfg.alto_numeros_vaso_m, alfa, r, h, angulo_ml, -0.0005, ALINEA_DERECHA))
		ml += cfg.marca_vaso_ml
	# --- La escalera de relaciones.
	var angulo := deg_to_rad(cfg.angulo_escalera_grados)
	var escalones := EscalasVaso.escalera(cfg)
	var h_bajo := INF
	var h_alto := 0.0
	for e: Dictionary in escalones:
		h_bajo = minf(h_bajo, vaso.altura_de_ml(float(e["primera_ml"])))
		for marca: Dictionary in e["marcas_pct"]:
			h_alto = maxf(h_alto, vaso.altura_de_ml(float(marca["ml"])))
		h_alto = maxf(h_alto, vaso.altura_de_ml(float(e["segunda_ml"])))
	partes.append_array(_tiras(vaso, alfa, angulo, h_bajo - 0.008, h_alto + 0.008, X_BANDA_IZQ, X_BANDA_DER))
	var alto_cifra_der := cfg.alto_numeros_vaso_m * 0.85
	for e: Dictionary in escalones:
		var i := int(e["indice"])
		var lineas := EscalasVaso.alturas_lineas(vaso, e)
		var h1 := lineas[0]
		var h2 := lineas[1]
		var r1 := vaso.radio_a(h1)
		var r2 := vaso.radio_a(h2)
		var x0 := X_REGLA + (DESPLAZAMIENTO_REGLA_PAR if i % 2 == 1 else 0.0)
		var marcas: Array = e["marcas_pct"]
		var h_regla := h2
		if not marcas.is_empty():
			h_regla = vaso.altura_de_ml(float((marcas[marcas.size() - 1] as Dictionary)["ml"]))
		# La tira iluminada de Fácil: el escalón de esta relación y la marca de diluyente que pide la ficha.
		if not resalte.is_empty() and int(resalte["escalon"]) == i:
			partes.append_array(_tiras(vaso, alfa, angulo, h1 - 0.0045, h2 + 0.0045, X_BANDA_IZQ + 0.0015, X_CIFRA_DER + 0.0035, CAPA_RESALTE, resalte["color"]))
			if float(resalte["pct_ml"]) > 0.0:
				var hp := vaso.altura_de_ml(float(resalte["pct_ml"]))
				partes.append_array(_tiras(vaso, alfa, angulo, hp - 0.0032, hp + 0.0032, x0 - 0.0015, x0 + 0.0135, CAPA_RESALTE, resalte["color"]))
		# Las dos líneas, el escalón que las une y los números de la relación.
		partes.append(_en_pared(alfa, r1, h1, angulo, -0.005, 0.0, 0.012, 0.0016, TINTA, CAPA_TINTA))
		partes.append(_en_pared(alfa, r2, h2, angulo, 0.005, 0.0, 0.012, 0.0016, TINTA, CAPA_TINTA))
		partes.append(_en_pared(alfa, vaso.radio_a((h1 + h2) * 0.5), (h1 + h2) * 0.5, angulo, 0.0, 0.0, 0.0012, (h2 - h1) / cos(alfa), TINTA, CAPA_TINTA))
		partes.append_array(_texto_pared(EscalasVaso.texto_numero(float(e["razon"])), cfg.alto_numeros_vaso_m, alfa, r1, h1, angulo, X_CIFRA_IZQ, ALINEA_CENTRO))
		partes.append_array(_texto_pared(EscalasVaso.texto_numero(float(e["razon"])), alto_cifra_der, alfa, r2, h2, angulo, X_CIFRA_DER, ALINEA_CENTRO))
		# La regla de diluyente: su origen (0 %, una raya más larga) y las marcas de 5 en 5.
		partes.append(_en_pared(alfa, r2, h2, angulo, x0 + 0.003, 0.0, 0.006, 0.0016, TINTA, CAPA_TINTA))
		# Los números: primero los de las marcas extra y después, de arriba abajo, los de la regla que no se pisen con otro (en las relaciones bajas las marcas
		# quedan casi pegadas y solo cabe uno de cada dos).
		var rotulos: Array = []
		for marca: Dictionary in marcas:
			if bool(marca["extra"]):
				rotulos.append(marca)
		for k in range(marcas.size() - 1, -1, -1):
			var marca: Dictionary = marcas[k]
			if not bool(marca["rotulada"]) or bool(marca["extra"]):
				continue
			var h_m := vaso.altura_de_ml(float(marca["ml"]))
			var libre := true
			for otro: Dictionary in rotulos:
				if absf(vaso.altura_de_ml(float(otro["ml"])) - h_m) < cfg.alto_letra_porcentajes_m * 1.2:
					libre = false
			if libre:
				rotulos.append(marca)
		for marca: Dictionary in marcas:
			var h_m := vaso.altura_de_ml(float(marca["ml"]))
			var r_m := vaso.radio_a(h_m)
			partes.append(_en_pared(alfa, r_m, h_m, angulo, x0 + 0.0023, 0.0, 0.0046, 0.0011, TINTA, CAPA_TINTA))
			if rotulos.has(marca):
				partes.append_array(_texto_pared(EscalasVaso.texto_numero(roundf(float(marca["pct"]))), cfg.alto_letra_porcentajes_m, alfa, r_m, h_m, angulo,
						x0 + 0.0062, ALINEA_IZQUIERDA))
	# Borde marcado de la boca.
	partes.append(MallasSimples.parte(MallasSimples.cilindro(cfg.radio_boca_vaso_m + 0.0014, cfg.radio_boca_vaso_m + 0.0014, cfg.grosor_borde_m, 14, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, cfg.alto_vaso_m - cfg.grosor_borde_m * 0.5, 0.0)), cfg.color_borde_recipientes))
	return partes


## Dónde va cada cosa de la escalera, a lo largo de la pared del vaso (m desde su ángulo): los números de la relación, la regla de diluyente (y cuánto se
## corre la de las relaciones pares) y los bordes de la tira de papel.
const X_CIFRA_IZQ := -0.0145
const X_CIFRA_DER := 0.0145
const X_REGLA := 0.019
const DESPLAZAMIENTO_REGLA_PAR := 0.0145
const X_BANDA_IZQ := -0.019
const X_BANDA_DER := 0.0505


const PAPEL_ESCALA := Color(0.96, 0.96, 0.92)
const ALINEA_IZQUIERDA := 0
const ALINEA_CENTRO := 1
const ALINEA_DERECHA := 2
## Cuánto sobresalen de la pared del vidrio (m): la tira de papel, la tira iluminada de Fácil y la tinta.
const CAPA_TIRA := 0.0014
const CAPA_RESALTE := 0.0016
const CAPA_TINTA := 0.0019
static var _unidad: QuadMesh = null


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


## Una tira rectangular pegada a la pared del vaso entre las alturas h0 y h1 y desde x0 hasta x1 (m a lo largo de la pared, desde el ángulo `angulo`). Como la
## pared es curva, se parte en trozos de ≤ 1,1 cm (un rectángulo plano de ancho se separaría milímetros de ella). Por defecto, el papel claro de una escala.
static func _tiras(vaso: VasoMezcla, alfa: float, angulo: float, h0: float, h1: float, x0: float, x1: float, capa: float = CAPA_TIRA,
		color: Color = PAPEL_ESCALA) -> Array:
	var trozos := maxi(ceili((x1 - x0) / 0.011), 1)
	var ancho := (x1 - x0) / trozos
	var h := (h0 + h1) * 0.5
	var r := vaso.radio_a(h)
	var partes: Array = []
	for k in trozos:
		partes.append(_en_pared(alfa, r, h, angulo, x0 + ancho * (k + 0.5), 0.0, ancho * 1.25, (h1 - h0) / cos(alfa), color, capa))
	return partes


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


## El soporte de la pistola (placa + clavija sobre un poste que baja hasta el suelo), en su sistema: el origen es el agarre de la pistola colgada (+Z hacia el alumno; la boquilla mira
## a la placa). La pistola cuelga de la clavija por el guardamonte, con la taza hacia arriba.
static func gancho(alto_poste: float) -> Array:
	var metal := Color(0.35, 0.37, 0.4)
	var partes: Array = [MallasSimples.parte(MallasSimples.caja(Vector3(0.08, 0.42, 0.02)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, -0.16)), metal),
			MallasSimples.parte(MallasSimples.caja(Vector3(0.016, 0.016, 0.12)), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.03, -0.09)), AMARILLO)]
	# El poste, detrás de la placa, hasta el suelo (alto_poste m por debajo del agarre de la pistola colgada): el gancho ya no está pegado a la pared.
	var largo := alto_poste + 0.24
	partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(0.04, largo, 0.04)), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24 - largo * 0.5, -0.19)), metal))
	return partes
