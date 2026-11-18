class_name ConfiguracionAnclajes
extends Resource
## Cómo se anclan los paneles de menú a la pared de la cabina: la pared por defecto, el sitio y
## el tamaño de cada panel, y el comportamiento común (cuándo se acopla, imán, qué pasa al
## cambiar de pantalla). Valores en res://data/anclaje_paneles/por_defecto.tres.
## Son de comodidad, no de pintura: se validan con las gafas puestas
## (docs/pruebas-pendientes-gafas.md). Los usa el componente AnclajePanel.

const RUTA_POR_DEFECTO := "res://data/anclaje_paneles/por_defecto.tres"

## Qué hace un panel suelto cuando cambia de pantalla (de «menú» a «pintando»…).
const REGLA_MANTENER_SUELTO := &"mantener_suelto"
const REGLA_ACOPLAR := &"acoplar"
const REGLAS := [REGLA_MANTENER_SUELTO, REGLA_ACOPLAR]

@export var id: String = ""
## Pared donde van los paneles que no dicen otra (CalculoAnclaje.PAREDES).
@export var pared_por_defecto: StringName = &"derecha"
## A cuánto de la pared queda el panel (m): para que no se mezcle con ella.
@export var separacion_pared_m: float = 0.03
## Cuánto se retrasan TODOS los paneles acoplados, a lo largo de la pared, hacia donde empieza el alumno (m). Se resta
## al `adelante_m` de cada panel: un solo valor para ajustar dónde queda el conjunto de menús sin tocar uno a uno
## (0 = donde dice cada ficha; mayor = más cerca del alumno y más lejos de la pieza).
@export var retroceso_paneles_m: float = 0.0

@export_group("Soltar y acoplar")
## Cuánto hay que mover la mano (m) con el grip apretado para que el panel se suelte de la pared
## (un toque sin querer no lo suelta).
@export var umbral_desacople_m: float = 0.04
## Al soltarlo de la pared, a qué distancia de la mano queda (m): cerca, para poder llevarlo.
@export var distancia_al_coger_m: float = 1.0
## Al soltarlo a menos de esta distancia de su zona de anclaje (centro a centro, m), se pega solo.
@export var radio_acople_m: float = 0.9
## Desde esta distancia (m) hasta la anterior, el panel que se lleva es atraído por la pared (imán
## suave) y se ve el aviso «se acoplará aquí».
@export var radio_iman_m: float = 1.4
## Fuerza del imán (0–1): cuánto de la distancia a la pared recorre el panel por sí solo al llegar
## al radio de acople.
@export_range(0.0, 1.0) var fuerza_iman: float = 0.6
## Duración del movimiento al acoplar o al cambiar de sitio dentro de la pared (s).
@export var duracion_movimiento_s: float = 0.35

@export_group("Cambio de pantalla")
## REGLAS: qué pasa con un panel soltado cuando el menú pasa a otra pantalla (p. ej. al empezar a
## pintar). «mantener_suelto»: sigue donde el alumno lo dejó; «acoplar»: vuelve a la pared.
@export var regla_cambio_de_pantalla: StringName = REGLA_MANTENER_SUELTO
## true: al entrar un alumno nuevo (la sesión se queda sin nombre), todos los paneles vuelven a
## la pared (el panel soltado era para la altura del anterior).
@export var acoplar_con_alumno_nuevo: bool = true

@export_group("Panel que nace delante (pausa)")
## Ángulo (°) entre la mirada del alumno y la dirección a la zona de anclaje a partir del cual la
## pared «no está a la vista» y el panel aparece delante de él.
@export var angulo_pared_visible_max_grados: float = 70.0
## Dónde aparece delante de los ojos: distancia y cuánto por debajo (m), con gafas y sin ellas.
@export var distancia_delante_vr_m: float = 0.75
@export var distancia_delante_escritorio_m: float = 0.9
@export var bajada_delante_m: float = 0.08

@export_group("Botón «Volver a la pared»")
## El botón va en un panelito bajo el panel suelto (así no tapa ningún control). Su imagen (px), su ancho
## en el mundo (m, con el panel a escala 1: crece con él) y la separación hasta el borde del panel (m).
@export var boton_volver_px: Vector2 = Vector2(440.0, 72.0)
@export var boton_volver_ancho_m: float = 0.5
@export var boton_volver_separacion_m: float = 0.02

@export_group("Aviso «se acoplará aquí»")
@export var color_aviso: Color = Color(0.95, 0.72, 0.02, 0.35)
@export var grosor_borde_aviso_m: float = 0.04

## Un anclaje por panel del registro.
@export var paneles: Array[FichaAnclajePanel] = []


static func por_defecto() -> ConfiguracionAnclajes:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("ConfiguracionAnclajes: falta '%s'." % RUTA_POR_DEFECTO)
		return ConfiguracionAnclajes.new()
	return load(RUTA_POR_DEFECTO) as ConfiguracionAnclajes


## La ficha de un panel (null si no está).
func ficha(id_panel: StringName) -> FichaAnclajePanel:
	for f in paneles:
		if f.id == id_panel:
			return f
	return null


## La pared de un panel: la suya o, si no dice, la común.
func pared_de(id_panel: StringName) -> StringName:
	var f := ficha(id_panel)
	return f.pared if f != null and f.pared != &"" else pared_por_defecto


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if not CalculoAnclaje.PAREDES.has(pared_por_defecto):
		errores.append("La pared por defecto «%s» no existe (%s)." % [pared_por_defecto, ", ".join(CalculoAnclaje.PAREDES)])
	if radio_acople_m <= 0.0 or radio_iman_m < radio_acople_m:
		errores.append("El radio del imán debe ser mayor o igual que el de acople, y este mayor que 0.")
	if umbral_desacople_m < 0.0 or distancia_al_coger_m <= 0.0 or separacion_pared_m < 0.0:
		errores.append("Umbral, distancia al coger y separación de la pared: mayores que 0.")
	if absf(retroceso_paneles_m) > 3.0:
		errores.append("El retroceso de los paneles (%.2f m) es mayor que lo que mide la cabina por la pared." % retroceso_paneles_m)
	if not REGLAS.has(regla_cambio_de_pantalla):
		errores.append("Regla de cambio de pantalla «%s» desconocida (%s)." % [regla_cambio_de_pantalla, ", ".join(REGLAS)])
	if angulo_pared_visible_max_grados <= 0.0 or angulo_pared_visible_max_grados >= 180.0:
		errores.append("El ángulo máximo de pared a la vista debe estar entre 0° y 180°.")
	var vistos := {}
	for f in paneles:
		errores.append_array(f.validar())
		if vistos.has(f.id):
			errores.append("El anclaje «%s» está repetido." % f.id)
		vistos[f.id] = true
	for id_panel: StringName in RegistroPaneles.IDS:
		if not vistos.has(id_panel):
			errores.append("Falta el anclaje del panel «%s» (RegistroPaneles.IDS)." % id_panel)
	for id_panel: Variant in vistos:
		if not RegistroPaneles.IDS.has(id_panel):
			errores.append("El anclaje «%s» no es un panel del registro." % id_panel)
	return errores
