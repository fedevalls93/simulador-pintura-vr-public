class_name CartelTitulaciones
extends Node3D
## El cartel de titulaciones de la pared izquierda de la cabina (data/cabina/cartel.tres, FichaCartel).
##
## Una sola malla fusionada (MallasSimples.fusionar: tablero, banda de color y letras en geometría) con el color en los vértices y un
## material sin sombreado y sin transparencia: no suma luces, ni sombras, ni más llamadas de dibujo que una. Es de la cabina, así que se
## ve siempre que se ve la cabina (también en el modo feria y en la portada).
##
## El nodo está en la pared (en su plano interior, a la altura del centro del cartel); su +Z mira al interior de la cabina y su +X
## queda a la derecha de quien lo mira. Cabina lo coloca (colocar_en_pared) y lo expone con obtener_punto_cartel().

## Cada una de las líneas dibujadas, para quien quiera comprobarlas: {"texto", "alto_m", "es_titulo", "ancho_m"} (ancho = lo que mide el
## texto dibujado). Se rellena al construir.
var lineas_dibujadas: Array[Dictionary] = []

@export var ficha: FichaCartel

var _malla: MeshInstance3D = null


func _ready() -> void:
	if ficha == null:
		ficha = FichaCartel.por_defecto()
	construir()


## Pone el cartel en la pared lateral z negativa de la cabina: x y altura de la ficha, y z en el plano interior de esa pared.
func colocar_en_pared(interior: AABB) -> void:
	if ficha == null:
		ficha = FichaCartel.por_defecto()
	position = Vector3(ficha.posicion_x_m, ficha.altura_centro_m, interior.position.z)


## El tablero en la pared: centro (en su sitio de la pared, +Z hacia dentro) y tamaño (m).
func obtener_tamano_m() -> Vector2:
	return ficha.tamano_m


## La malla del cartel (una sola), o null antes de construirlo.
func malla() -> MeshInstance3D:
	return _malla


## (Re)construye la malla desde la ficha.
func construir() -> void:
	if _malla == null:
		_malla = MeshInstance3D.new()
		_malla.name = "Malla"
		_malla.material_override = MallasSimples.material_opaco()
		_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_malla)
	_malla.mesh = MallasSimples.fusionar(partes())


## Las piezas del cartel (cada una con su color), de atrás hacia delante: tablero, banda y letras. Los colores de la ficha son los de los menús
## (sRGB, como en TemaIndustrial); el color de vértice de la malla es lineal, así que se convierten para que se vean igual que en los menús.
func partes() -> Array:
	lineas_dibujadas.clear()
	var f := ficha
	var fuente := _cargar_fuente()
	var partes_: Array = []
	var z_tablero := f.separacion_pared_m + f.grosor_m * 0.5
	# Con tablero, las letras van sobre su cara; sin él, directamente sobre la pared.
	var z_cara := f.separacion_pared_m + (f.grosor_m if f.mostrar_tablero else 0.0)
	if f.mostrar_tablero:
		partes_.append(MallasSimples.parte(MallasSimples.caja(Vector3(f.tamano_m.x, f.tamano_m.y, f.grosor_m)),
				Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, z_tablero)), f.color_fondo.srgb_to_linear()))
	# El texto se reparte de arriba abajo, centrado en el tablero.
	var y := f.alto_contenido_m() * 0.5
	var arriba_acento := 0.0
	var referencia := MallasSimples.texto("H", 1.0, fuente).get_aabb()
	for linea in f.lineas():
		y -= float(linea["gap_antes_m"])
		var alto: float = linea["alto_m"]
		var malla_texto := MallasSimples.texto(String(linea["texto"]), alto, fuente)
		var caja_texto := malla_texto.get_aabb()
		# El texto de TextMesh se centra por su caja de línea; se centra la mayúscula de la «H» (en vertical) y la tinta (en horizontal),
		# para que las tildes no muevan la línea.
		var escala := alto / maxf(referencia.size.y, 0.0001)
		var desplazamiento := Vector3(-caja_texto.get_center().x, -referencia.get_center().y * escala, 0.0)
		# Los ciclos, justificados a la izquierda: la tinta empieza en el borde izquierdo de la banda.
		if f.ciclos_a_la_izquierda and not linea["es_titulo"]:
			desplazamiento.x = -(f.tamano_m.x * 0.5 - f.margen_m) - caja_texto.position.x
		partes_.append(MallasSimples.parte(malla_texto, Transform3D(Basis.IDENTITY, Vector3(0.0, y - alto * 0.5, z_cara + 0.002) + desplazamiento),
				(linea["color"] as Color).srgb_to_linear()))
		lineas_dibujadas.append({"texto": linea["texto"], "alto_m": alto, "es_titulo": linea["es_titulo"], "ancho_m": caja_texto.size.x})
		if linea["es_titulo"]:
			arriba_acento = y - alto - (f.separacion_titulo_m + f.grosor_acento_m) * 0.5
		y -= alto
	if f.grosor_acento_m > 0.0:
		partes_.append(MallasSimples.parte(MallasSimples.caja(Vector3(f.tamano_m.x - 2.0 * f.margen_m, f.grosor_acento_m, 0.004)),
				Transform3D(Basis.IDENTITY, Vector3(0.0, arriba_acento, z_cara + 0.002)), f.color_acento.srgb_to_linear()))
	return partes_


func _cargar_fuente() -> Font:
	var base := load(ficha.ruta_fuente) as Font if not ficha.ruta_fuente.is_empty() else null
	if base == null:
		return ThemeDB.fallback_font
	var variacion := FontVariation.new()
	variacion.base_font = base
	variacion.fallbacks = [ThemeDB.fallback_font]
	return variacion
