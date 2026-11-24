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


## El vidrio de un vaso medidor (tronco de cono abierto por arriba, de su ficha), en su sistema (origen en el centro del fondo).
static func vidrio_vaso(vaso: FichaVasoMedidor) -> Array:
	var grosor := EscalasVaso.GROSOR_VIDRIO
	return [MallasSimples.parte(MallasSimples.cilindro(vaso.radio_boca_m + grosor, vaso.radio_fondo_m + grosor, vaso.alto_m, 18, false, true),
			Transform3D(Basis.IDENTITY, Vector3(0.0, vaso.alto_m * 0.5, 0.0)), Color.WHITE)]


## Lo impreso en un vaso medidor, de la disposición de EscalasVaso: cada línea (núcleo claro con borde oscuro), cada línea guía y cada rótulo (texto en
## la letra de los menús sobre su placa), pegados a la cara de fuera del vidrio y doblados con ella (sin deformar las letras). Sin papel ni fondo: el
## vaso es transparente y el nivel se ve a través. Más el borde marcado de la boca. resalte: el de EscalasVaso.disposicion (la ayuda de Fácil).
static func escalas_vaso(cfg: ConfiguracionRutina, vaso: FichaVasoMedidor, forma: VasoMezcla, resalte: Dictionary = {}) -> Array:
	var partes: Array = []
	var d := EscalasVaso.disposicion(vaso, forma, cfg, resalte)
	var alfa := atan2(vaso.radio_boca_m - vaso.radio_fondo_m, vaso.alto_m)
	for s: Dictionary in d["segmentos"]:
		var desde: Vector2 = s["desde"]
		var hasta: Vector2 = s["hasta"]
		var grosor := float(s["grosor"])
		var borde := float(s["borde"])
		if borde > 0.0:
			partes.append(_segmento_en_pared(forma, alfa, desde, hasta, grosor + 2.0 * borde, borde, cfg.color_borde_vaso, CAPA_FONDO))
		partes.append(_segmento_en_pared(forma, alfa, desde, hasta, grosor, 0.0, s["color"], CAPA_TINTA))
	var fuente := EscalasVaso.fuente_de(cfg)
	for r: Dictionary in d["rotulos"]:
		var angulo := float(r["angulo"])
		var h := float(r["h"])
		partes.append(_en_pared(forma, alfa, angulo, h, _rectangulo(float(r["ancho"]), float(r["alto"])), 0.0, r["color_placa"], CAPA_FONDO))
		var malla := MallasSimples.texto(String(r["texto"]), float(r["alto_letra"]), fuente)
		# Centrada por su tinta (la caja de línea de TextMesh no está centrada en la mayúscula).
		var caja := malla.get_aabb()
		partes.append(_en_pared(forma, alfa, angulo, h, malla, 0.0, r["color_texto"], CAPA_TINTA, -caja.get_center()))
	# Borde marcado de la boca.
	partes.append(MallasSimples.parte(MallasSimples.cilindro(vaso.radio_boca_m + 0.0014, vaso.radio_boca_m + 0.0014, cfg.grosor_borde_m, 18, false, false),
			Transform3D(Basis.IDENTITY, Vector3(0.0, vaso.alto_m - cfg.grosor_borde_m * 0.5, 0.0)), cfg.color_borde_recipientes))
	return partes


## Solo las líneas que colorea la ayuda de Fácil (el resalte de EscalasVaso.disposicion), un poco por encima de las impresas: es una malla pequeña que se
## pone encima de las escalas sin rehacerlas (así cambiar de color al verter no cuesta nada).
static func resalte_vaso(cfg: ConfiguracionRutina, vaso: FichaVasoMedidor, forma: VasoMezcla, resalte: Dictionary) -> Array:
	var partes: Array = []
	if resalte.is_empty():
		return partes
	var color: Color = resalte["color"]
	var alfa := atan2(vaso.radio_boca_m - vaso.radio_fondo_m, vaso.alto_m)
	for s: Dictionary in EscalasVaso.disposicion(vaso, forma, cfg, resalte)["segmentos"]:
		if (s["color"] as Color).is_equal_approx(color) and not color.is_equal_approx(cfg.color_tinta_vaso):
			partes.append(_segmento_en_pared(forma, alfa, s["desde"], s["hasta"], float(s["grosor"]), 0.0, color, CAPA_RESALTE))
	return partes


## El material de lo impreso en el vaso: el de color por vértice de la mesa, pero solo por su cara de fuera (lo impreso del otro lado no se ve del revés a
## través del vidrio: no hay números «fantasma»).
static func material_impreso() -> StandardMaterial3D:
	var m := MallasSimples.material_opaco()
	m.cull_mode = BaseMaterial3D.CULL_BACK
	return m


## Cuánto sobresalen de la cara de fuera del vidrio (m): las placas y los bordes oscuros de las líneas, encima la tinta y encima el resalte de Fácil.
const CAPA_FONDO := 0.0003
const CAPA_TINTA := 0.0006
const CAPA_RESALTE := 0.0009
## Largo máximo de cada trozo de un rectángulo (m): se dobla con la pared sin separarse de ella.
const TROZO_PARED_M := 0.008


## Un rectángulo de ancho × alto (en el plano X-Y, centrado), partido a lo ancho para poder doblarse con la pared.
static func _rectangulo(ancho: float, alto: float) -> QuadMesh:
	var m := MallasSimples.rectangulo(Vector2(ancho, alto))
	m.subdivide_width = maxi(ceili(ancho / TROZO_PARED_M) - 1, 0)
	return m


## Un segmento de línea de `desde` a `hasta` (Vector2(ángulo, h)) de ese grosor (m), pegado a la pared. alargar: lo que se alarga por cada punta (el
## borde oscuro rodea también las puntas).
static func _segmento_en_pared(forma: VasoMezcla, alfa: float, desde: Vector2, hasta: Vector2, grosor: float, alargar: float, color: Color,
		capa: float) -> Dictionary:
	var medio := (desde + hasta) * 0.5
	var r := EscalasVaso.radio_exterior(forma, medio.y)
	var dx := (hasta.x - desde.x) * r
	var dy := (hasta.y - desde.y) / cos(alfa)
	var largo := sqrt(dx * dx + dy * dy) + 2.0 * alargar
	return _en_pared(forma, alfa, medio.x, medio.y, _rectangulo(largo, grosor), atan2(dy, dx), color, capa)


## Una malla plana (en el plano X-Y, centrada) pegada a la cara de fuera del vidrio con su centro en ese ángulo y esa altura, girada `giro` en su plano:
## cada vértice se lleva a la pared (su x, a lo largo de la circunferencia; su y, hacia arriba por la pared inclinada), así se dobla con el tronco
## de cono sin deformarse. desplazamiento: lo que se mueve la malla antes (para centrarla).
static func _en_pared(forma: VasoMezcla, alfa: float, angulo: float, h: float, malla: PrimitiveMesh, giro: float, color: Color, capa: float,
		desplazamiento: Vector3 = Vector3.ZERO) -> Dictionary:
	var c := cos(giro)
	var s := sin(giro)
	var mapa := func(p: Vector3) -> Vector3:
		var q := p + desplazamiento
		var x := q.x * c - q.y * s
		var y := q.x * s + q.y * c
		var altura := h + y * cos(alfa)
		var radio := EscalasVaso.radio_exterior(forma, altura) + capa
		var a := angulo + x / radio
		return Vector3(sin(a) * radio, altura, cos(a) * radio)
	var parte := MallasSimples.parte(malla, Transform3D.IDENTITY, color)
	parte["mapa"] = mapa
	return parte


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


## Un pulsador más sencillo (la mitad de triángulos: la mesa va justa en las Pico), el de «Cartón nuevo»: peana, seta de 8 lados y cartel. Se pulsa
## igual que el otro (su seta está a ALTO_PULSADOR_M).
static func pulsador_sencillo(cfg: ConfiguracionRutina) -> Array:
	var r := cfg.radio_pulsador_m
	return [MallasSimples.parte(MallasSimples.caja(Vector3(r * 3.0, ALTO_PULSADOR_M - 0.012, r * 3.0)),
			Transform3D(Basis.IDENTITY, Vector3(0.0, (ALTO_PULSADOR_M - 0.012) * 0.5, 0.0)), AMARILLO),
			MallasSimples.parte(MallasSimples.cilindro(r * 0.85, r, 0.012, 8, true, false), Transform3D(Basis.IDENTITY, Vector3(0.0, ALTO_PULSADOR_M - 0.006, 0.0)),
					ROJO_SETA),
			MallasSimples.parte(MallasSimples.caja(Vector3(ANCHO_CARTEL_M, 0.05, 0.004)), pose_cartel_pulsador(cfg), AMARILLO)]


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
