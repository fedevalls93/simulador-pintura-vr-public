class_name Cabina
extends Node3D
## Cabina de pintura: el escenario estático donde se pinta.
##
## Interfaz pública (lo único que deben usar los demás módulos):
##   obtener_punto_pieza()  -> dónde se coloca la pieza.
##   obtener_punto_alumno() -> dónde aparece el alumno.
##   obtener_aabb_interior() -> caja interior de la cabina (suelo a techo).
##   obtener_altura_pared_m() -> hasta dónde sube la pared recta (después viene el chaflán).
##   obtener_punto_cartel() / obtener_tamano_cartel_m() -> el cartel de titulaciones de la pared izquierda.
##   luces() / luz_simple()  -> luces del techo y luz única de las Pico.
## No usa EventBus. Escucha Calidad.preset_aplicado para ajustar luces, reflejos y
## entorno (aplicar_calidad).
##
## La geometría y las luces cuelgan del nodo "Geometria" (CabinaModelada: la cabina modelada
## en Blender, con la luz horneada en un atlas y dibujada sin sombreado; booth/README.md).

@onready var _geometria: Node3D = $Geometria
@onready var _punto_pieza: Marker3D = $PuntoPieza
@onready var _punto_alumno: Marker3D = $PuntoAlumno
@onready var _entorno: WorldEnvironment = $Entorno
@onready var _luz_simple: DirectionalLight3D = $LuzSimple
@onready var _cartel: CartelTitulaciones = $Cartel


func _ready() -> void:
	_cartel.colocar_en_pared(_geometria.call(&"aabb_interior") as AABB)
	var calidad := get_node_or_null(^"/root/Calidad")
	if calidad == null:
		return
	calidad.preset_aplicado.connect(aplicar_calidad)
	if calidad.preset_actual != null:
		aplicar_calidad(calidad.preset_actual)


## Transform global del sitio de la pieza: su origen es el centro de la pieza y su
## eje -Z (el "delante" de Godot) mira hacia el alumno.
func obtener_punto_pieza() -> Transform3D:
	return _punto_pieza.global_transform


## Transform global del sitio del alumno: su origen está en el suelo y su eje -Z
## mira hacia la pieza.
func obtener_punto_alumno() -> Transform3D:
	return _punto_alumno.global_transform


## Transform global del centro del cartel de titulaciones, sobre el plano interior de la pared izquierda (la de la puerta de personal):
## su +Z mira al interior de la cabina y su +X queda a la derecha de quien lo mira. El puesto de preparación se coloca respecto a él.
func obtener_punto_cartel() -> Transform3D:
	return _cartel.global_transform


## Tamaño (ancho × alto, m) del tablero del cartel.
func obtener_tamano_cartel_m() -> Vector2:
	return _cartel.obtener_tamano_m()


## Caja interior de la cabina en coordenadas globales.
func obtener_aabb_interior() -> AABB:
	if _geometria.has_method(&"aabb_interior"):
		return global_transform * (_geometria.call(&"aabb_interior") as AABB)
	return AABB()


## Hasta dónde sube la pared recta (m): por encima, las paredes laterales se doblan en chaflán hacia el
## techo. Los paneles de menú no pasan de ahí (ui/anclaje/).
func obtener_altura_pared_m() -> float:
	if _geometria.has_method(&"altura_pared_recta_m"):
		return float(_geometria.call(&"altura_pared_recta_m"))
	return obtener_aabb_interior().size.y


## Los focos del techo de la cabina. Solo iluminan la pieza y la pistola: la cabina lleva
## la luz horneada en su atlas. No incluye la luz simple (luz_simple()).
func luces() -> Array[Light3D]:
	var resultado: Array[Light3D] = []
	for nodo: Node in _geometria.find_children("*", "Light3D", true, false):
		resultado.append(nodo as Light3D)
	return resultado


## Luz direccional única, sin sombras, que sustituye a las del techo cuando el
## preset pide iluminación simple (Pico). No entra en el horneado.
func luz_simple() -> DirectionalLight3D:
	return _luz_simple


## Ajusta luces, reflejos (panorámica de la cabina, ReflejosCabina) y entorno al preset. El modelo de la cabina (PC o
## Pico) lo cambia la propia geometría (CabinaModelada) con el mismo aviso de Calidad.
func aplicar_calidad(preset: PresetCalidad) -> void:
	for luz: Light3D in luces():
		luz.visible = not preset.iluminacion_simple
		luz.shadow_enabled = preset.sombras_activadas
	_luz_simple.visible = preset.iluminacion_simple
	_luz_simple.shadow_enabled = false
	if _entorno.environment != null:
		_entorno.environment.glow_enabled = preset.glow_activado
		ReflejosCabina.aplicar(_entorno.environment, preset.reflejos_panoramica, _ruta_panoramica())


## Panorámica de reflejos de la geometría cargada (la de data/cabina/ si no lo dice).
func _ruta_panoramica() -> String:
	var ficha: FichaCabina = _geometria.get(&"ficha") as FichaCabina
	return ficha.ruta_panoramica if ficha != null else ""
