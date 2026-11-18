class_name FichaCartel
extends Resource
## El cartel de titulaciones de la pared izquierda de la cabina (el de la pared lateral z negativa, la de la puerta de personal): qué
## pone, dónde va, de qué tamaño y de qué colores. Valores en res://data/cabina/cartel.tres (todos PENDIENTE VALIDAR (Fede)).
##
## Lo dibuja CartelTitulaciones (booth/cartel_titulaciones.gd) como UNA malla fusionada sin sombreado ni transparencia, con el texto
## en negrita hecho de geometría. El puesto de preparación (rutina/) se coloca respecto a él: Cabina.obtener_punto_cartel().

const RUTA_POR_DEFECTO := "res://data/cabina/cartel.tres"

@export_group("Sitio")
## Dónde está el centro del cartel: x a lo largo de la cabina (la misma x de la cabina que usa la ficha de la cabina, el alumno
## empieza en x = 0,1) y altura del suelo (m).
@export var posicion_x_m: float = 0.0
@export var altura_centro_m: float = 1.8
## Ancho × alto del tablero (m).
@export var tamano_m: Vector2 = Vector2(2.4, 0.76)
## Grosor del tablero (m) y cuánto se despega de la pared (m).
@export var grosor_m: float = 0.03
@export var separacion_pared_m: float = 0.01
## Hasta qué distancia tiene que poder leerse (m): con las Pico se lee de 2 a 3 m.
@export var distancia_lectura_max_m: float = 3.0
## Presupuesto de triángulos del cartel (todo el cartel es una sola malla).
@export var triangulos_max: int = 11000
## true: tablero de fondo (color_fondo). false: solo las letras y la banda, directamente sobre la pared.
@export var mostrar_tablero: bool = true
## true: los ciclos (las líneas bajo el título) van justificados a la izquierda, con el borde izquierdo de la banda; false: centrados.
@export var ciclos_a_la_izquierda: bool = true

@export_group("Texto")
## Fuente en negrita (fichero de ui/estilo/fuentes/, la de los títulos de los menús).
@export_file("*.woff2", "*.ttf", "*.otf") var ruta_fuente: String = ""
## Primera línea: el centro (más grande), y debajo las titulaciones, una por entrada. Un «\n» parte una línea en dos.
@export var titulo: String = ""
@export var titulaciones: PackedStringArray = PackedStringArray()
## Alto de las mayúsculas (m) del título y de las titulaciones.
@export var alto_letra_titulo_m: float = 0.13
@export var alto_letra_titulaciones_m: float = 0.075
## Aire entre las dos líneas de una misma titulación, entre una titulación y la siguiente y entre el título y la primera (m).
@export var separacion_lineas_m: float = 0.03
@export var separacion_titulaciones_m: float = 0.045
@export var separacion_titulo_m: float = 0.07
## Grosor (m) de la banda de color bajo el título.
@export var grosor_acento_m: float = 0.012
## Margen (m) entre el texto y el borde del tablero.
@export var margen_m: float = 0.05

@export_group("Colores")
@export var color_fondo: Color = Color("101316")
@export var color_titulo: Color = Color("f2b705")
@export var color_texto: Color = Color("f1f3f4")
@export var color_acento: Color = Color("f2b705")


static func por_defecto() -> FichaCartel:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("FichaCartel: falta '%s'." % RUTA_POR_DEFECTO)
		return FichaCartel.new()
	return load(RUTA_POR_DEFECTO) as FichaCartel


## Todas las líneas que se dibujan, de arriba abajo: título y cada línea de cada titulación.
## Cada entrada: {"texto", "alto_m", "color", "es_titulo", "gap_antes_m"} (el aire que se deja por encima).
func lineas() -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	salida.append({"texto": titulo, "alto_m": alto_letra_titulo_m, "color": color_titulo, "es_titulo": true, "gap_antes_m": 0.0})
	for k in titulaciones.size():
		var partes := titulaciones[k].split("\n")
		for j in partes.size():
			var aire := separacion_titulo_m + grosor_acento_m if (k == 0 and j == 0) \
					else (separacion_titulaciones_m if j == 0 else separacion_lineas_m)
			salida.append({"texto": partes[j], "alto_m": alto_letra_titulaciones_m, "color": color_texto, "es_titulo": false,
					"gap_antes_m": aire})
	return salida


## Alto que ocupa todo el texto (m), sin márgenes.
func alto_contenido_m() -> float:
	var total := 0.0
	for linea in lineas():
		total += float(linea["alto_m"]) + float(linea["gap_antes_m"])
	return total


## El rectángulo que ocupa el tablero en la pared (x a lo largo de la cabina, y = altura), en las coordenadas de la cabina.
func huella() -> Rect2:
	return Rect2(Vector2(posicion_x_m - tamano_m.x * 0.5, altura_centro_m - tamano_m.y * 0.5), tamano_m)


## Problemas de la ficha (vacía = bien). Con la ficha de la cabina comprueba también que cabe en su pared: dentro de la pared recta, sin
## tapar la puerta de personal, el panel de mandos ni el manómetro.
func validar(cabina: FichaCabina = null) -> PackedStringArray:
	var errores := PackedStringArray()
	if tamano_m.x <= 0.0 or tamano_m.y <= 0.0 or grosor_m <= 0.0 or separacion_pared_m < 0.0:
		errores.append("Cartel: tamaño y grosor mayores que 0.")
	if titulo.strip_edges().is_empty() or titulaciones.is_empty():
		errores.append("Cartel: falta el título o las titulaciones.")
	for t in titulaciones:
		if t.strip_edges().is_empty():
			errores.append("Cartel: hay una titulación vacía.")
	if alto_letra_titulo_m <= 0.0 or alto_letra_titulaciones_m <= 0.0 or distancia_lectura_max_m <= 0.0 or triangulos_max <= 0:
		errores.append("Cartel: alto de letra, distancia de lectura y presupuesto de triángulos mayores que 0.")
	if ruta_fuente.is_empty() or not ResourceLoader.exists(ruta_fuente):
		errores.append("Cartel: falta la fuente en negrita («%s»)." % ruta_fuente)
	if alto_contenido_m() + 2.0 * margen_m > tamano_m.y + 0.0001:
		errores.append("Cartel: el texto (%.2f m con márgenes) no cabe en el alto del tablero (%.2f m)." % [alto_contenido_m() + 2.0 * margen_m, tamano_m.y])
	if cabina != null:
		var interior := cabina.aabb_interior()
		var h := huella()
		if h.position.x < interior.position.x or h.end.x > interior.end.x:
			errores.append("Cartel: se sale de la cabina a lo largo de la pared.")
		if h.position.y < 0.0 or h.end.y > cabina.altura_chaflan_m:
			errores.append("Cartel: llega a %.2f m y la pared recta acaba en %.2f m (después viene el chaflán del techo)." % [h.end.y, cabina.altura_chaflan_m])
		if h.intersects(cabina.huella_puerta_personal()):
			errores.append("Cartel: tapa la puerta de personal.")
		if h.intersects(cabina.huella_panel_mandos()):
			errores.append("Cartel: tapa el panel de mandos o el manómetro.")
	return errores
