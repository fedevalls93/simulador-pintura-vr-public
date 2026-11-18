class_name FichaAnclajePanel
extends Resource
## Dónde y de qué tamaño va UN panel de menú cuando está acoplado a la pared de la cabina
## (una entrada de data/anclaje_paneles/por_defecto.tres, ver ConfiguracionAnclajes).
##
## Las medidas son de comodidad, no de pintura. Todas son PENDIENTE VALIDAR (Fede) con las
## gafas puestas (docs/pruebas-pendientes-gafas.md).

## Id del panel del registro (RegistroPaneles.IDS).
@export var id: StringName = &""
## Pared donde se acopla (CalculoAnclaje.PAREDES). Vacío = la pared por defecto común.
@export var pared: StringName = &""
## Cuánto se adelanta, a lo largo de la pared, desde donde está el alumno hacia la pieza (m).
## Negativo = hacia atrás. A este valor se le resta el retroceso común de todos los paneles
## (ConfiguracionAnclajes.retroceso_paneles_m).
@export var adelante_m: float = 0.0
## Altura del centro del panel respecto a los ojos del alumno (m). Negativo = por debajo.
@export var altura_sobre_ojos_m: float = 0.0
## Distancia de los ojos a la que el panel (con su escala de referencia) está validado en la
## legibilidad (data/legibilidad/): el panel acoplado se agranda en proporción a su distancia
## real a la pared, para que se vea con el mismo ángulo visual.
@export var distancia_ref_m: float = 1.0
## Escala del panel a esa distancia de referencia. Suelto vale esta escala.
@export var escala_ref: float = 1.0
## Multiplicador sobre el tamaño acoplado (1 = el mismo ángulo visual que a la distancia de
## referencia). Menos de 1 lo encoge para que quepa en la pared, siempre que los mínimos de
## data/legibilidad/ sigan cumpliéndose con la distancia real (tools/comprobar_menus.sh).
@export var factor_tamano: float = 1.0
## true: cada vez que se abre vuelve a su sitio de la pared aunque el alumno lo hubiera soltado
## (la pausa). false: se queda donde el alumno lo dejó.
@export var acoplar_al_abrir: bool = false


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id == &"":
		errores.append("Una ficha de anclaje no tiene id.")
	if distancia_ref_m <= 0.0 or escala_ref <= 0.0 or factor_tamano <= 0.0:
		errores.append("Anclaje «%s»: la distancia de referencia, la escala y el factor deben ser mayores que 0." % id)
	if pared != &"" and not CalculoAnclaje.PAREDES.has(pared):
		errores.append("Anclaje «%s»: pared «%s» desconocida (%s)." % [id, pared, ", ".join(CalculoAnclaje.PAREDES)])
	return errores
