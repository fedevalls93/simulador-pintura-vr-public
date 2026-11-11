class_name AsignacionControl
extends Resource
## Una acción del simulador y dónde está en los mandos y en el teclado.
## Se definen en data/controles/por_defecto.tres (ver ConfiguracionControles).

## Qué hace (ver las constantes ACCION_* de MapaControles).
@export var accion: StringName = &""
## En qué mando: &"pistola" (la mano que lleva la pistola), &"libre" (la otra),
## &"izquierda" o &"derecha" (fijo, aunque el alumno sea zurdo). Con "pistola" y
## "libre" el mapeo se espeja solo al cambiar la mano dominante.
@export var mano: StringName = &""
## Acción del mapa de OpenXR (openxr_action_map.tres) que la dispara: "trigger",
## "menu_button", "ax_button" (A o X), "by_button" (B o Y), "grip_click", "primary"
## (joystick)… Vacío = solo teclado (no hay botón para ella en las gafas).
@export var entrada_xr: StringName = &""
## Teclas en modo escritorio, con el nombre que usa Godot ("Escape", "Tab", "C",
## "Up"…) o "raton_central" (botón de la rueda). Para un joystick, cuatro teclas en
## este orden: izquierda, derecha, abajo, arriba.
@export var teclas: PackedStringArray = PackedStringArray()
## Texto para la ayuda en pantalla y la documentación.
@export var descripcion: String = ""
## Cuándo vale: &"" (siempre), &"menu" (solo con un menú abierto) o &"juego" (solo sin
## menú abierto). Así un mismo botón hace dos cosas sin chocar: A es Aceptar con un menú
## abierto y caudal − pintando. Si un botón tiene una asignación "siempre" y otra de un
## contexto, gana la del contexto (p. ej. Esc: Atrás en un menú y pausa pintando).
@export var contexto: StringName = &""
