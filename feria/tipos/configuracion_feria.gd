class_name ConfiguracionFeria
extends Resource
## Todo lo configurable del modo feria (feria/): duraciones, pieza, producto, textos del
## tutorial y de los consejos, umbral de celebración y combinación para salir.
##
## Valores reales en res://data/feria/por_defecto.tres (se edita con un editor de texto).
## Ninguno es un valor técnico de pintura: la pieza y el producto son fichas de data/ y la
## nota sale de la evaluación de siempre.

const RUTA_POR_DEFECTO := "res://data/feria/por_defecto.tres"

@export var id: String = ""

@export_group("Duraciones (s)")
## Tiempo máximo del mini tutorial (cuenta desde que se puede pintar).
@export var segundos_tutorial: float = 0.0
## Tiempo para pintar la pieza (solo corre con la pistola a punto: no cuenta la cuenta atrás ni las pausas).
@export var segundos_reto: float = 0.0
## Con las gafas quitadas más de esto, se vuelve a la pantalla de espera.
@export var segundos_gafas_quitadas: float = 0.0
## Sin elegir la mano en esta pantalla, se vuelve a la espera (alguien se ha ido).
@export var segundos_inactividad_mano: float = 0.0
## Con la nota a la vista, tiempo máximo antes de volver solo a la espera. 0 = nunca.
@export var segundos_resultado_max: float = 0.0

@export_group("Reto")
## Nombre con el que se anota el intento (nada personal).
@export var alumno: String = ""
@export var pieza_id: String = ""
@export var producto_id: String = ""
## Nivel de dificultad (id de data/dificultad/).
@export var dificultad_id: String = ""

@export_group("Mini tutorial")
@export var tutorial_activo: bool = true
@export var pasos_tutorial: Array[PasoFeria] = []

@export_group("Resultado")
## Nota (0-100) a partir de la cual se celebra una mejor nota del día. Evita festejar
## «la mejor» cuando solo ha pintado una persona y lo ha hecho mal.
@export var nota_minima_celebracion: int = 0
## Consejos que se enseñan como mucho.
@export var consejos_max: int = 0
## Texto de cada consejo por su clave (ver Recomendaciones, campo "clave"). «defecto» sirve
## para cualquier defecto sin texto propio.
@export var consejos: Dictionary = {}
## Si no hay nada que corregir.
@export var consejo_todo_bien: String = ""
## Si casi no ha pintado.
@export var consejo_sin_pintar: String = ""
## Nota (0-100) por debajo de la cual se considera que casi no ha pintado y no se dan más consejos.
@export var nota_sin_pintar: int = 0

@export_group("Salida del modo feria")
## Botones que hay que mantener a la vez: «mano:entrada» (izquierda/derecha y una entrada de
## data/controles/, p. ej. grip_click o menu_button).
@export var combinacion_salida_vr: PackedStringArray = PackedStringArray()
## Misma combinación en el PC (sin gafas): una tecla de Godot, p. ej. «F9».
@export var tecla_salida_escritorio: String = ""
## Cuánto hay que mantenerla (s). La misma sirve, en la portada, para entrar en el modo feria.
@export var segundos_salida: float = 0.0

@export_group("Entrada desde el menú")
## Segundos que la pregunta «¿Activar el modo feria?» espera respuesta; pasado el tiempo se cancela sola y
## el menú vuelve a la lista (así no se queda abierta delante de un visitante). 0 = no se cancela sola.
@export var segundos_confirmar_entrada: float = 0.0

@export_group("Guardado")
## Solo guarda si está activo, el contador del día y la mejor nota. Nada de personas.
@export var ruta_estado: String = ""

@export_group("PC")
## Abrir la vista de espectador al activar el modo (solo PC, con pantalla).
@export var abrir_espectador: bool = true

@export_group("Textos de las pantallas")
## Claves: espera_titulo, espera_ayuda, mano_titulo, mano_izquierda, mano_derecha, tutorial_saltar,
## reto_titulo, reto_terminar, evaluando, resultado_titulo, resultado_siguiente, celebracion, salida;
## y las del menú normal: menu_titulo, menu_descripcion, menu_confirmar_pregunta, menu_confirmar_nota,
## menu_confirmar_cuenta (con un %d: los segundos que quedan), menu_confirmar_si, menu_confirmar_no.
@export var textos: Dictionary = {}


static func por_defecto() -> ConfiguracionFeria:
	return load(RUTA_POR_DEFECTO) as ConfiguracionFeria


func texto(clave: String) -> String:
	return str(textos.get(clave, clave))


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if segundos_reto <= 0.0 or segundos_gafas_quitadas <= 0.0 or segundos_inactividad_mano <= 0.0:
		errores.append("El tiempo del reto, el de gafas quitadas y el de inactividad deben ser mayores que 0.")
	if segundos_tutorial < 0.0 or segundos_resultado_max < 0.0:
		errores.append("Las duraciones no pueden ser negativas.")
	if alumno.strip_edges().is_empty():
		errores.append("Falta el nombre con el que se anota el intento.")
	if pieza_id.is_empty() or producto_id.is_empty() or dificultad_id.is_empty():
		errores.append("Faltan la pieza, el producto o la dificultad del reto.")
	if tutorial_activo and pasos_tutorial.is_empty():
		errores.append("El tutorial está activo y no tiene pasos.")
	for paso in pasos_tutorial:
		if paso == null:
			errores.append("Hay un paso vacío en el tutorial.")
		else:
			errores.append_array(paso.validar())
	if consejos_max <= 0:
		errores.append("consejos_max debe ser mayor que 0.")
	if nota_minima_celebracion < 0 or nota_minima_celebracion > 100 or nota_sin_pintar < 0 or nota_sin_pintar > 100:
		errores.append("Las notas de feria van de 0 a 100.")
	if consejo_todo_bien.is_empty() or consejo_sin_pintar.is_empty() or not consejos.has("defecto"):
		errores.append("Faltan consejo_todo_bien, consejo_sin_pintar o el consejo «defecto».")
	if combinacion_salida_vr.size() < 2:
		errores.append("La combinación de salida necesita al menos dos botones (si no, se haría sin querer).")
	for elemento in combinacion_salida_vr:
		var partes := elemento.split(":")
		if partes.size() != 2 or not ["izquierda", "derecha"].has(partes[0]) or partes[1].is_empty():
			errores.append("Botón de salida «%s»: debe ser «izquierda:entrada» o «derecha:entrada»." % elemento)
	if tecla_salida_escritorio.is_empty() or OS.find_keycode_from_string(tecla_salida_escritorio) == KEY_NONE:
		errores.append("tecla_salida_escritorio no es una tecla válida.")
	if segundos_salida < 2.0:
		errores.append("segundos_salida debe ser al menos 2 s (si no, se saldría sin querer).")
	if segundos_confirmar_entrada < 0.0:
		errores.append("segundos_confirmar_entrada no puede ser negativo.")
	if ruta_estado.is_empty():
		errores.append("Falta ruta_estado.")
	for clave in ["espera_titulo", "espera_ayuda", "mano_titulo", "mano_izquierda", "mano_derecha", "tutorial_saltar",
			"reto_titulo", "reto_terminar", "evaluando", "resultado_titulo", "resultado_siguiente", "celebracion", "salida",
			"menu_titulo", "menu_descripcion", "menu_confirmar_pregunta", "menu_confirmar_nota", "menu_confirmar_cuenta",
			"menu_confirmar_si", "menu_confirmar_no"]:
		if not textos.has(clave):
			errores.append("Falta el texto «%s»." % clave)
	return errores
