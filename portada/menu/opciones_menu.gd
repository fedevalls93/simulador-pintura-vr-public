class_name OpcionesMenuPrincipal
extends RefCounted
## Qué opciones tiene el menú principal y cuáles se pueden usar ahora.
##
## Lógica pura (sin nodos) para poder probarla en headless. Una opción cuya pantalla
## todavía no existe sale deshabilitada con "Próximamente": basta con que exista el
## fichero de su escena (ConfiguracionPortada.escena_tutorial, escena_repeticion)
## para que se habilite sola.

const PRACTICA := &"practica"
const PRACTICA_RAPIDA := &"practica_rapida"
const TUTORIAL := &"tutorial"
const REPETICION := &"repeticion"
const PROFESOR := &"profesor"
const AJUSTES := &"ajustes"
const SALIR := &"salir"

## Orden en el menú.
const ORDEN: Array[StringName] = [PRACTICA, PRACTICA_RAPIDA, TUTORIAL, REPETICION, PROFESOR, AJUSTES, SALIR]

const ESTADO_DISPONIBLE := ""
const ESTADO_PROXIMAMENTE := "Próximamente"
const ESTADO_SOLO_PC := "Solo en el PC"

const TITULOS := {
	PRACTICA: "Práctica",
	PRACTICA_RAPIDA: "Práctica rápida",
	TUTORIAL: "Tutorial",
	REPETICION: "Repetir sesiones",
	PROFESOR: "Profesor",
	AJUSTES: "Ajustes",
	SALIR: "Salir",
}

const DESCRIPCIONES := {
	PRACTICA: "La práctica completa: eliges alumno, pieza, producto y modo. Al terminar, nota, mapa de espesor sobre la pieza e informe.",
	PRACTICA_RAPIDA: "Directo a pintar, sin escribir el nombre: %s en modo %s.",
	TUTORIAL: "Aprende paso a paso a manejar la pistola: distancia, velocidad, ángulo y solape entre pasadas.",
	REPETICION: "Vuelve a ver una práctica guardada: el recorrido de la pistola y cómo se fue cargando la pintura.",
	PROFESOR: "Abre en el monitor del PC el panel del profesor: historial de intentos, notas e informes de cada alumno.",
	AJUSTES: "Volumen, mano dominante (la que lleva la pistola) y estatura del alumno.",
	SALIR: "Cierra el simulador.",
}


## Lista de opciones en orden. Cada una: {"id", "titulo", "descripcion", "disponible", "estado"}.
## admite_ventanas: si se pueden abrir ventanas en el PC (false en las gafas y en headless).
static func lista(config: ConfiguracionPortada, admite_ventanas: bool) -> Array[Dictionary]:
	var opciones: Array[Dictionary] = []
	for id: StringName in ORDEN:
		var estado := estado_de(config, id, admite_ventanas)
		opciones.append({
			"id": id,
			"titulo": TITULOS[id],
			"descripcion": descripcion_de(config, id),
			"disponible": estado == ESTADO_DISPONIBLE,
			"estado": estado,
		})
	return opciones


## ESTADO_DISPONIBLE, ESTADO_PROXIMAMENTE o ESTADO_SOLO_PC.
static func estado_de(config: ConfiguracionPortada, id: StringName, admite_ventanas: bool) -> String:
	match id:
		PRACTICA, PRACTICA_RAPIDA, TUTORIAL, REPETICION:
			return ESTADO_DISPONIBLE if escena_existe(escena_de(config, id)) else ESTADO_PROXIMAMENTE
		PROFESOR:
			return ESTADO_DISPONIBLE if admite_ventanas else ESTADO_SOLO_PC
		AJUSTES, SALIR:
			return ESTADO_DISPONIBLE
	return ESTADO_PROXIMAMENTE


## Escena que abre una opción ("" si no abre ninguna).
static func escena_de(config: ConfiguracionPortada, id: StringName) -> String:
	match id:
		PRACTICA, PRACTICA_RAPIDA:
			return config.escena_practica
		TUTORIAL:
			return config.escena_tutorial
		REPETICION:
			return config.escena_repeticion
	return ""


static func escena_existe(ruta: String) -> bool:
	return not ruta.is_empty() and ResourceLoader.exists(ruta)


static func descripcion_de(config: ConfiguracionPortada, id: StringName) -> String:
	if id == PRACTICA_RAPIDA:
		var ficha := Fichas.pieza(config.pieza_practica_rapida) if not config.pieza_practica_rapida.is_empty() else null
		var pieza := "«%s»" % ficha.nombre if ficha != null else "la pieza de práctica"
		return DESCRIPCIONES[id] % [pieza, String(config.modo_practica_rapida)]
	return DESCRIPCIONES.get(id, "")
