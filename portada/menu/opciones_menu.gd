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
## El modo feria (feria/): título y descripción salen de data/feria/, y la escena es la de la práctica.
const FERIA := &"feria"
const PROFESOR := &"profesor"
const AJUSTES := &"ajustes"
const SALIR := &"salir"

## Orden en el menú (el modo feria, lejos de Salir y de Práctica: se elige sin querer menos).
const ORDEN: Array[StringName] = [PRACTICA, PRACTICA_RAPIDA, TUTORIAL, REPETICION, FERIA, PROFESOR, AJUSTES, SALIR]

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
	PRACTICA: "La práctica completa: eliges alumno, pieza, trabajo y modo. Al terminar, nota, mapa de espesor sobre la pieza e informe.",
	PRACTICA_RAPIDA: "Directo a pintar, sin escribir el nombre: %s en modo %s.",
	TUTORIAL: "Aprende paso a paso a manejar la pistola: distancia, velocidad, ángulo y solape entre pasadas.",
	REPETICION: "Vuelve a ver una práctica guardada: el recorrido de la pistola y cómo se fue cargando la pintura.",
	PROFESOR: "Abre en el monitor del PC el panel del profesor: historial de intentos, notas e informes de cada alumno.",
	AJUSTES: "Volumen, mano dominante (la que lleva la pistola) y estatura del alumno.",
	SALIR: "Cierra el simulador.",
}


## Lista de opciones en orden. Cada una: {"id", "titulo", "descripcion", "disponible", "estado"}.
## admite_ventanas: si se pueden abrir ventanas en el PC (false en las gafas y en headless).
## feria: los textos del modo feria (null = data/feria/por_defecto.tres).
static func lista(config: ConfiguracionPortada, admite_ventanas: bool, feria: ConfiguracionFeria = null) -> Array[Dictionary]:
	var opciones: Array[Dictionary] = []
	for id: StringName in ORDEN:
		var estado := estado_de(config, id, admite_ventanas)
		opciones.append({
			"id": id,
			"titulo": titulo_de(id, feria),
			"descripcion": descripcion_de(config, id, feria),
			"disponible": estado == ESTADO_DISPONIBLE,
			"estado": estado,
		})
	return opciones


## ESTADO_DISPONIBLE, ESTADO_PROXIMAMENTE o ESTADO_SOLO_PC.
static func estado_de(config: ConfiguracionPortada, id: StringName, admite_ventanas: bool) -> String:
	match id:
		PRACTICA, PRACTICA_RAPIDA, TUTORIAL, REPETICION, FERIA:
			return ESTADO_DISPONIBLE if escena_existe(escena_de(config, id)) else ESTADO_PROXIMAMENTE
		PROFESOR:
			return ESTADO_DISPONIBLE if admite_ventanas else ESTADO_SOLO_PC
		AJUSTES, SALIR:
			return ESTADO_DISPONIBLE
	return ESTADO_PROXIMAMENTE


## Escena que abre una opción ("" si no abre ninguna).
static func escena_de(config: ConfiguracionPortada, id: StringName) -> String:
	match id:
		PRACTICA, PRACTICA_RAPIDA, FERIA:
			return config.escena_practica
		TUTORIAL:
			return config.escena_tutorial
		REPETICION:
			return config.escena_repeticion
	return ""


static func escena_existe(ruta: String) -> bool:
	return not ruta.is_empty() and ResourceLoader.exists(ruta)


## El texto de la opción: los de siempre están aquí; el del modo feria sale de su ficha.
static func titulo_de(id: StringName, feria: ConfiguracionFeria = null) -> String:
	if id == FERIA:
		return _ficha_feria(feria).texto("menu_titulo")
	return TITULOS[id]


static func descripcion_de(config: ConfiguracionPortada, id: StringName, feria: ConfiguracionFeria = null) -> String:
	if id == FERIA:
		return _ficha_feria(feria).texto("menu_descripcion")
	if id == PRACTICA_RAPIDA:
		var ficha := Fichas.pieza(config.pieza_practica_rapida) if not config.pieza_practica_rapida.is_empty() else null
		var pieza := "«%s»" % ficha.nombre if ficha != null else "la pieza de práctica"
		return DESCRIPCIONES[id] % [pieza, String(config.modo_practica_rapida)]
	return DESCRIPCIONES.get(id, "")


static func _ficha_feria(feria: ConfiguracionFeria) -> ConfiguracionFeria:
	return feria if feria != null else ConfiguracionFeria.por_defecto()
