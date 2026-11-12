class_name ConfiguracionPanelPractica
extends Resource
## Dónde y de qué tamaño está el panel de la práctica (reloj, ayudas y mapa de calor en
## directo) mientras se pinta. Valores en res://data/panel_practica/por_defecto.tres.
## No son valores de pintura: es comodidad de lectura, y solo se valida con las gafas puestas
## (docs/pruebas-pendientes-gafas.md).
##
## Geometría: el panel se coloca al lado de la mano que NO lleva la pistola, algo por debajo de
## la vista y girado hacia los ojos. Se mide desde los ojos del alumno y se orienta respecto a
## la dirección en que mira a la pieza (así no depende de hacia dónde tenga la cabeza girada).
## Con gafas y en escritorio hay valores distintos: en la ventana, la vista es más estrecha.

const RUTA_POR_DEFECTO := "res://data/panel_practica/por_defecto.tres"

@export var id: String = ""

@export_group("Con gafas")
## Distancia horizontal de los ojos al panel (m).
@export var distancia_vr_m: float = 0.0
## Cuántos grados se aparta, hacia el lado de la mano que no lleva la pistola, de la
## dirección en que se mira a la pieza.
@export var angulo_lateral_vr_grados: float = 0.0
## Cuánto por debajo de los ojos está el centro del panel (m).
@export var bajada_vr_m: float = 0.0
## Cuánto se echa hacia atrás la parte de arriba del panel para que mire a los ojos (°).
@export var inclinacion_vr_grados: float = 0.0
## Ancho del panel en el mundo (m). El alto sale de la proporción del panel del menú.
@export var ancho_vr_m: float = 0.0

@export_group("Sin gafas (modo escritorio)")
@export var distancia_escritorio_m: float = 0.0
@export var angulo_lateral_escritorio_grados: float = 0.0
@export var bajada_escritorio_m: float = 0.0
@export var inclinacion_escritorio_grados: float = 0.0
@export var ancho_escritorio_m: float = 0.0

@export_group("Mapa de calor en directo")
## Lado (px de la maqueta del panel) del cuadrado donde se dibuja el mapa de calor.
@export var lado_mapa_px: float = 0.0


static func por_defecto() -> ConfiguracionPanelPractica:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("ConfiguracionPanelPractica: falta '%s'." % RUTA_POR_DEFECTO)
		return ConfiguracionPanelPractica.new()
	return load(RUTA_POR_DEFECTO) as ConfiguracionPanelPractica


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	for conjunto: Array in [
			[distancia_vr_m, angulo_lateral_vr_grados, bajada_vr_m, inclinacion_vr_grados, ancho_vr_m, "con gafas"],
			[distancia_escritorio_m, angulo_lateral_escritorio_grados, bajada_escritorio_m,
					inclinacion_escritorio_grados, ancho_escritorio_m, "en escritorio"]]:
		var donde: String = conjunto[5]
		if float(conjunto[0]) <= 0.0 or float(conjunto[4]) <= 0.0:
			errores.append("Panel de la práctica %s: la distancia y el ancho deben ser mayores que 0." % donde)
		if absf(float(conjunto[1])) > 80.0 or float(conjunto[2]) < 0.0 or absf(float(conjunto[3])) > 60.0:
			errores.append("Panel de la práctica %s: ángulo lateral ≤ 80°, bajada ≥ 0 e inclinación ≤ 60°." % donde)
	if lado_mapa_px < 120.0:
		errores.append("El mapa de calor en directo debe medir al menos 120 px.")
	return errores


## Dónde queda el panel de la práctica y con qué escala. `ojos`: posición de los ojos;
## `hacia`: punto al que mira el alumno (la pieza); `vr`: con gafas o en escritorio;
## `mano_libre_izquierda`: la pistola va en la derecha (el panel va a la izquierda).
## `ancho_panel_m`: ancho del panel del menú (se escala hasta el ancho de esta ficha).
## Devuelve la Transform3D del panel (con la escala dentro de la base).
func transformacion(ojos: Vector3, hacia: Vector3, vr: bool, mano_libre_izquierda: bool, ancho_panel_m: float) -> Transform3D:
	var distancia := distancia_vr_m if vr else distancia_escritorio_m
	var lateral := angulo_lateral_vr_grados if vr else angulo_lateral_escritorio_grados
	var bajada := bajada_vr_m if vr else bajada_escritorio_m
	var inclinacion := inclinacion_vr_grados if vr else inclinacion_escritorio_grados
	var ancho := ancho_vr_m if vr else ancho_escritorio_m
	var adelante := hacia - ojos
	adelante.y = 0.0
	adelante = adelante.normalized() if not adelante.is_zero_approx() else Vector3.FORWARD
	# La izquierda del alumno, mirando a la pieza.
	var izquierda := Vector3.UP.cross(adelante).normalized()
	var signo := 1.0 if mano_libre_izquierda else -1.0
	var direccion := (adelante * cos(deg_to_rad(lateral)) + izquierda * sin(deg_to_rad(lateral)) * signo).normalized()
	var centro := ojos + direccion * distancia + Vector3.DOWN * bajada
	# La cara visible (+Z) mira a los ojos, algo inclinada hacia arriba.
	var base := Basis.looking_at(direccion, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(-inclinacion))
	return Transform3D(base.scaled(Vector3.ONE * (ancho / ancho_panel_m)), centro)
