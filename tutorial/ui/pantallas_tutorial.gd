class_name PantallasTutorial
extends RefCounted
## Las pantallas del tutorial dentro del panel de menú (MenuSesion, de ui/).
##
## MenuSesion pregunta aquí antes de poner su pantalla: si se está en el tutorial
## (GestorSesion en modo tutorial y hay un ControladorTutorial en la escena),
## para_estado() devuelve la pantalla del tutorial para esa fase; si no, null y
## MenuSesion sigue con la suya. Así ui/ solo necesita dos líneas para engancharlo.
##
##   menú        → PantallaTutorialPasos (lista de pasos e instrucciones)
##   pintando    → PantallaTutorialPintando (objetivo, avance y respuesta en directo)
##   resultados  → PantallaTutorialResultado (superado o no, y por qué)
##   cuenta atrás y evaluando: las normales de ui/.


## Pantalla del tutorial para una fase de GestorSesion (null = la normal de ui/).
static func para_estado(estado: StringName, menu: MenuSesion) -> Control:
	if GestorSesion.modo != GestorSesion.MODO_TUTORIAL or menu == null or not menu.is_inside_tree():
		return null
	var tutorial := ControladorTutorial.buscar(menu.get_tree())
	if tutorial == null:
		return null
	match estado:
		GestorSesion.ESTADO_MENU:
			return PantallaTutorialPasos.new(menu, tutorial)
		GestorSesion.ESTADO_PINTANDO:
			return PantallaTutorialPintando.new(tutorial)
		GestorSesion.ESTADO_RESULTADOS:
			return PantallaTutorialResultado.new(menu, tutorial)
	return null


## Qué hay que conseguir para superar un paso, con los números de los criterios
## de evaluación de su pieza.
static func texto_objetivo(paso: PasoTutorial) -> String:
	var pieza: FichaPieza = Fichas.pieza(paso.pieza_id) if paso != null and not paso.pieza_id.is_empty() else null
	var c: CriteriosEvaluacion = GestorSesion.criterios_practica(pieza) if pieza != null else null
	if c == null:
		return ""
	var distancia := FormatoUI.rango(c.distancia_optima_min_m * 100.0, c.distancia_optima_max_m * 100.0, 0, "cm")
	# La velocidad buena depende del equipo (producto, boquilla, caudal, presión y abanico).
	var velocidad := "la velocidad de la bola azul"
	if c.velocidad_correcta_m_s > 0.0:
		velocidad += " (%s con este equipo)" % FormatoUI.velocidad(c.velocidad_correcta_m_s)
	if paso is PasoTutorialDistancia:
		var d := paso as PasoTutorialDistancia
		var texto := "Mantén la boquilla a %s de la chapa" % distancia
		if d.exigir_angulo:
			texto += ", perpendicular (± %s)," % FormatoUI.grados(c.angulo_maximo_grados)
		texto += " durante %s s seguidos" % FormatoUI.decimal(d.segundos_seguidos, 1)
		if d.exigir_gatillo_suelto:
			texto += ", sin apretar el gatillo"
		return texto + "."
	if paso is PasoTutorialPasada:
		var p := paso as PasoTutorialPasada
		var texto := "%s seguidas: de lado a lado, rectas, a %s y sin cambiar de ritmo" % [
			_cantidad(p.pasadas_buenas_seguidas, "1 pasada buena", "%d pasadas buenas"), velocidad]
		if p.exigir_gatillo_fuera_de_pieza:
			texto += ", apretando y soltando el gatillo fuera de la pieza"
		return texto + "."
	if paso is PasoTutorialSolape:
		var s := paso as PasoTutorialSolape
		return "%s seguidos entre pasadas paralelas: %s ± %s, poniendo cada pasada sobre la línea amarilla." % [
			_cantidad(s.pares_buenos_seguidos, "1 solape bueno", "%d solapes buenos"),
			FormatoUI.porcentaje(c.solape_objetivo_pct), FormatoUI.porcentaje(c.solape_tolerancia_pct)]
	if paso is PasoTutorialPieza:
		var z := paso as PasoTutorialPieza
		var partes := PackedStringArray()
		if z.nota_minima > 0.0:
			partes.append("nota de %s o más" % FormatoUI.decimal(z.nota_minima, 1))
		if z.porcentaje_en_tolerancia_minimo > 0.0:
			partes.append("%s de la superficie con el espesor correcto" % FormatoUI.porcentaje(z.porcentaje_en_tolerancia_minimo))
		if z.porcentaje_sin_cubrir_maximo < 100.0:
			partes.append("como mucho un %s de falta de cubrición" % FormatoUI.porcentaje(z.porcentaje_sin_cubrir_maximo))
		var texto := "Pinta toda la pieza y pulsa TERMINAR"
		if not partes.is_empty():
			texto += ". Hace falta: %s" % ", ".join(partes)
		return texto + "."
	if paso is PasoTutorialBordes:
		var b := paso as PasoTutorialBordes
		var partes := PackedStringArray()
		partes.append("el %s del contorno repasado (franja de %s desde el canto) ANTES de empezar la superficie plana" % [
			FormatoUI.porcentaje(100.0 * b.fraccion_contorno_minima), FormatoUI.centimetros(b.anchura_franja_bordes_m, 0)])
		if b.nota_minima > 0.0:
			partes.append("nota de %s o más" % FormatoUI.decimal(b.nota_minima, 1))
		if b.porcentaje_sin_cubrir_maximo < 100.0:
			partes.append("como mucho un %s de falta de cubrición" % FormatoUI.porcentaje(b.porcentaje_sin_cubrir_maximo))
		if b.porcentaje_sin_cubrir_bordes_maximo < 100.0:
			partes.append("y un %s de los bordes" % FormatoUI.porcentaje(b.porcentaje_sin_cubrir_bordes_maximo))
		return "Primero el contorno (cantos y esquinas) a %s, después la superficie plana, y TERMINAR. Hace falta: %s." % [
			velocidad, ", ".join(partes)]
	return ""


static func _cantidad(n: int, singular: String, plural: String) -> String:
	return singular if n == 1 else plural % n
