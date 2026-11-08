class_name MapaControles
extends RefCounted
## Traduce botones de los mandos y teclas a acciones del simulador según
## ConfiguracionControles (data/controles/). Sin nodos: se prueba en headless
## (tests/xr/test_mapa_controles.gd).
##
## Espejo para zurdos: las asignaciones con mano &"pistola" o &"libre" van al mando
## que corresponda según la mano dominante; las de &"izquierda"/&"derecha" no se
## mueven (p. ej. el botón de menú, que en la Pico 4 solo existe en el mando izquierdo).

const ACCION_PINTAR := &"pintar"
const ACCION_PAUSA := &"pausa"
const ACCION_MENU_MANO := &"menu_mano"
const ACCION_AYUDAS := &"ayudas"
const ACCION_COGER_PANEL := &"coger_panel"
const ACCION_DESPLAZAR := &"desplazar"
const ACCION_GIRAR_PIEZA := &"girar_pieza"
const ACCION_CAUDAL_MENOS := &"caudal_menos"
const ACCION_CAUDAL_MAS := &"caudal_mas"
const ACCION_ABANICO_MENOS := &"abanico_menos"
const ACCION_ABANICO_MAS := &"abanico_mas"
const ACCION_PRESION_MENOS := &"presion_menos"
const ACCION_PRESION_MAS := &"presion_mas"

## Acciones que son un joystick (se leen con eje(), no con botones).
const ACCIONES_EJE: Array[StringName] = [ACCION_DESPLAZAR, ACCION_GIRAR_PIEZA]
## Acciones que tiene que haber sí o sí.
const ACCIONES_OBLIGATORIAS: Array[StringName] = [ACCION_PINTAR, ACCION_PAUSA, ACCION_MENU_MANO,
		ACCION_AYUDAS, ACCION_COGER_PANEL, ACCION_DESPLAZAR, ACCION_GIRAR_PIEZA,
		ACCION_CAUDAL_MENOS, ACCION_CAUDAL_MAS]

const MANO_PISTOLA := &"pistola"
const MANO_LIBRE := &"libre"
const MANO_DERECHA := &"derecha"
const MANO_IZQUIERDA := &"izquierda"
## Nombre especial de "tecla": el botón de la rueda del ratón.
const RATON_CENTRAL := "raton_central"

var configuracion: ConfiguracionControles = null


func _init(config: ConfiguracionControles = null) -> void:
	configuracion = config if config != null else ConfiguracionControles.por_defecto()


## Mando físico (&"derecha" o &"izquierda") de una asignación, con la pistola en mano_pistola.
static func mano_fisica(mano_asignacion: StringName, mano_pistola: StringName) -> StringName:
	var pistola := MANO_IZQUIERDA if mano_pistola == MANO_IZQUIERDA else MANO_DERECHA
	var libre := MANO_DERECHA if pistola == MANO_IZQUIERDA else MANO_IZQUIERDA
	match mano_asignacion:
		MANO_PISTOLA:
			return pistola
		MANO_LIBRE:
			return libre
		MANO_IZQUIERDA, MANO_DERECHA:
			return mano_asignacion
	return &""


## Asignación de una acción (null si no está).
func asignacion(accion: StringName) -> AsignacionControl:
	for a: AsignacionControl in configuracion.asignaciones:
		if a != null and a.accion == accion:
			return a
	return null


## Dónde está una acción en los mandos: {"mano": &"derecha"/&"izquierda", "entrada": &"…"}
## o {} si no tiene botón en las gafas.
func entrada_de(accion: StringName, mano_pistola: StringName) -> Dictionary:
	var a := asignacion(accion)
	if a == null or a.entrada_xr == &"":
		return {}
	return {"mano": mano_fisica(a.mano, mano_pistola), "entrada": a.entrada_xr}


## Acción de un botón (no joystick) de un mando físico, o &"" si no tiene ninguna.
func accion_de_boton(mano: StringName, entrada: StringName, mano_pistola: StringName) -> StringName:
	for a: AsignacionControl in configuracion.asignaciones:
		if a == null or a.entrada_xr != entrada or ACCIONES_EJE.has(a.accion) or a.accion == ACCION_PINTAR:
			continue
		if mano_fisica(a.mano, mano_pistola) == mano:
			return a.accion
	return &""


## Acción de una tecla (o del botón central del ratón con RATON_CENTRAL), o &"".
func accion_de_tecla(tecla: Key) -> StringName:
	for a: AsignacionControl in configuracion.asignaciones:
		if a == null or ACCIONES_EJE.has(a.accion):
			continue
		for nombre_tecla in a.teclas:
			if not nombre_tecla.is_empty() and nombre_tecla != RATON_CENTRAL \
					and OS.find_keycode_from_string(nombre_tecla) == tecla:
				return a.accion
	return &""


## true si la acción usa el botón central del ratón en escritorio.
func usa_raton_central(accion: StringName) -> bool:
	var a := asignacion(accion)
	return a != null and a.teclas.has(RATON_CENTRAL)


## Teclas de un joystick en escritorio: [izquierda, derecha, abajo, arriba] (KEY_NONE si faltan).
func teclas_eje(accion: StringName) -> Array[Key]:
	var teclas: Array[Key] = [KEY_NONE, KEY_NONE, KEY_NONE, KEY_NONE]
	var a := asignacion(accion)
	if a == null:
		return teclas
	for k in mini(4, a.teclas.size()):
		if not a.teclas[k].is_empty():
			teclas[k] = OS.find_keycode_from_string(a.teclas[k])
	return teclas


## Valor del joystick con la zona muerta quitada (cada eje vuelve a ir de 0 a 1).
func aplicar_zona_muerta(valor: Vector2) -> Vector2:
	var zona := configuracion.zona_muerta_joystick
	var salida := Vector2.ZERO
	for k in 2:
		var v := valor[k]
		if absf(v) > zona:
			salida[k] = signf(v) * (absf(v) - zona) / (1.0 - zona)
	return salida.clampf(-1.0, 1.0)


## Nombres cortos de las teclas para la ayuda en pantalla.
const NOMBRES_CORTOS := {"Escape": "Esc", "Left": "←", "Right": "→", "Down": "↓", "Up": "↑",
		RATON_CENTRAL: "rueda pulsada"}


## Texto de ayuda: "Esc: Menú de pausa · Tab: …" (solo las que tienen tecla), en
## líneas de como mucho por_linea acciones.
func texto_teclas(por_linea: int = 4) -> String:
	var partes := PackedStringArray()
	for a: AsignacionControl in configuracion.asignaciones:
		if a == null or a.teclas.is_empty() or a.accion == ACCION_PINTAR:
			continue
		var teclas := PackedStringArray()
		for t in a.teclas:
			if not t.is_empty():
				teclas.append(NOMBRES_CORTOS.get(t, t))
		partes.append("%s: %s" % ["/".join(teclas) if teclas.size() <= 2 else "".join(teclas), a.descripcion])
	var lineas := PackedStringArray()
	for k in range(0, partes.size(), maxi(por_linea, 1)):
		lineas.append(" · ".join(partes.slice(k, k + por_linea)))
	return "\n".join(lineas)


## Problemas del mapeo (vacío si es correcto): acciones obligatorias, manos y teclas
## válidas, y que ningún botón haga dos cosas ni con la pistola en la derecha ni en la izquierda.
func validar() -> PackedStringArray:
	var errores := configuracion.validar() if configuracion != null else PackedStringArray(["Sin configuración."])
	if configuracion == null:
		return errores
	var vistas := {}
	for a: AsignacionControl in configuracion.asignaciones:
		if a == null:
			errores.append("Hay una asignación vacía.")
			continue
		if vistas.has(a.accion):
			errores.append("La acción '%s' está dos veces." % a.accion)
		vistas[a.accion] = true
		if mano_fisica(a.mano, MANO_DERECHA) == &"":
			errores.append("'%s': mano '%s' desconocida (pistola, libre, izquierda o derecha)." % [a.accion, a.mano])
		var es_eje := ACCIONES_EJE.has(a.accion)
		if es_eje and not a.teclas.is_empty() and a.teclas.size() != 4:
			errores.append("'%s': un joystick lleva 4 teclas (izquierda, derecha, abajo, arriba)." % a.accion)
		for nombre_tecla in a.teclas:
			if nombre_tecla.is_empty() and es_eje:
				continue
			if nombre_tecla != RATON_CENTRAL and OS.find_keycode_from_string(nombre_tecla) == KEY_NONE:
				errores.append("'%s': tecla '%s' desconocida." % [a.accion, nombre_tecla])
	for accion in ACCIONES_OBLIGATORIAS:
		if not vistas.has(accion):
			errores.append("Falta la acción '%s'." % accion)
	for mano_pistola in [MANO_DERECHA, MANO_IZQUIERDA]:
		var usados := {}
		for a: AsignacionControl in configuracion.asignaciones:
			if a == null or a.entrada_xr == &"":
				continue
			var clave := "%s/%s" % [mano_fisica(a.mano, mano_pistola), a.entrada_xr]
			if usados.has(clave):
				errores.append("Con la pistola en la mano %s, '%s' y '%s' usan el mismo botón (%s)." % [
						mano_pistola, usados[clave], a.accion, clave])
			usados[clave] = a.accion
	var teclas_usadas := {}
	for a: AsignacionControl in configuracion.asignaciones:
		if a == null:
			continue
		for nombre_tecla in a.teclas:
			if nombre_tecla.is_empty():
				continue
			if teclas_usadas.has(nombre_tecla) and teclas_usadas[nombre_tecla] != a.accion:
				errores.append("La tecla '%s' está en '%s' y en '%s'." % [nombre_tecla, teclas_usadas[nombre_tecla], a.accion])
			teclas_usadas[nombre_tecla] = a.accion
	return errores
