class_name ConfiguracionEditorFichas
extends Resource
## Qué valores de las fichas puede cambiar el profesor desde el editor (ui/editor/), en qué
## rango razonable y dónde se guardan los cambios.
##
## Valores en res://data/editor/por_defecto.tres. Los cambios del editor NO tocan data/: se
## guardan como sobrescrituras en user:// (core/sobrescrituras.gd) y se pueden exportar,
## importar y restaurar.
##
## Cada campo es un diccionario:
##   "campo"      nombre de la propiedad de la ficha (p. ej. "tiempo_oreo_s")
##   "etiqueta"   texto para el profesor
##   "unidad"     unidad que se enseña ("µm", "s", "%", "")
##   "tipo"       "numero" (por defecto), "entero", "texto", "opcion" (una de "opciones"),
##                "ayudas" (diccionario nivel de dificultad -> una de "opciones") o
##                "lista_tiempos" (tiempos de «Dejar secar», s, de menor a mayor)
##   "minimo", "maximo"  rango razonable (números): fuera de él no se guarda
##   "paso"       cuánto cambia con − / +
##   "escala"     se enseña valor × escala (p. ej. 60 → minutos para un valor en s)

const RUTA := "res://data/editor/por_defecto.tres"

@export var id: String = ""
## Dónde se guardan los cambios del editor.
@export var ruta_sobrescrituras: String = "user://fichas/sobrescrituras.json"
## Fichero que escribe «Exportar» y que lee «Importar».
@export var ruta_intercambio: String = "user://fichas/fichas_editadas.json"
@export var campos_producto: Array[Dictionary] = []
@export var campos_pistola: Array[Dictionary] = []
@export var campos_sistema: Array[Dictionary] = []
## Campos de cada capa de un sistema.
@export var campos_capa: Array[Dictionary] = []
## Campos de «Dejar secar» (data/secado/).
@export var campos_secado: Array[Dictionary] = []


static func por_defecto() -> ConfiguracionEditorFichas:
	if not ResourceLoader.exists(RUTA):
		return ConfiguracionEditorFichas.new()
	return load(RUTA) as ConfiguracionEditorFichas


## Campos editables de una carpeta de data/ ("productos", "pistolas", "sistemas") o "capas".
func campos(carpeta: String) -> Array[Dictionary]:
	match carpeta:
		Fichas.CARPETA_PRODUCTOS:
			return campos_producto
		Fichas.CARPETA_PISTOLAS:
			return campos_pistola
		Fichas.CARPETA_SISTEMAS:
			return campos_sistema
		"capas":
			return campos_capa
		Fichas.CARPETA_SECADO:
			return campos_secado
	return []


## Definición de un campo (vacío si no es editable).
func definicion(carpeta: String, campo: String) -> Dictionary:
	for d: Dictionary in campos(carpeta):
		if str(d.get("campo", "")) == campo:
			return d
	return {}


## Error (texto para el profesor) si el valor no vale para el campo; vacío si vale.
static func error_valor(definicion_campo: Dictionary, valor: Variant) -> String:
	var etiqueta := str(definicion_campo.get("etiqueta", definicion_campo.get("campo", "")))
	var tipo := str(definicion_campo.get("tipo", "numero"))
	var opciones: Array = definicion_campo.get("opciones", [])
	match tipo:
		"opcion":
			return "" if opciones.has(str(valor)) else "«%s» debe ser una de: %s." % [etiqueta, ", ".join(opciones)]
		"ayudas":
			if not valor is Dictionary:
				return "«%s»: falta la ayuda de cada nivel." % etiqueta
			for nivel: Variant in valor:
				if not opciones.has(str(valor[nivel])):
					return "«%s» del nivel «%s» debe ser una de: %s." % [etiqueta, nivel, ", ".join(opciones)]
			return ""
		"lista_tiempos":
			if not (valor is Array or valor is PackedFloat32Array):
				return "«%s» debe ser una lista de tiempos." % etiqueta
			for numero: Variant in valor:
				if not (numero is float or numero is int):
					return "«%s» debe ser una lista de tiempos." % etiqueta
			var errores := ConfiguracionSecado.validar_tiempos(PackedFloat32Array(valor))
			return "«%s»: %s" % [etiqueta, " ".join(errores)] if not errores.is_empty() else ""
	if tipo == "texto":
		if str(valor).strip_edges().is_empty():
			return "«%s» es obligatorio: no puede quedar vacío." % etiqueta
		return ""
	if not (valor is float or valor is int):
		return "«%s» debe ser un número." % etiqueta
	var numero := float(valor)
	if is_nan(numero) or is_inf(numero):
		return "«%s» debe ser un número." % etiqueta
	if tipo == "entero" and not is_equal_approx(numero, roundf(numero)):
		return "«%s» debe ser un número entero." % etiqueta
	var minimo := float(definicion_campo.get("minimo", -INF))
	var maximo := float(definicion_campo.get("maximo", INF))
	if numero < minimo - 1e-6 or numero > maximo + 1e-6:
		var escala := float(definicion_campo.get("escala", 1.0))
		var unidad := str(definicion_campo.get("unidad", ""))
		return "«%s» debe estar entre %s y %s%s (has puesto %s)." % [etiqueta, _num(minimo * escala),
				_num(maximo * escala), (" " + unidad) if not unidad.is_empty() else "", _num(numero * escala)]
	return ""


## Lista de problemas de coherencia de esta configuración.
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	for carpeta in [Fichas.CARPETA_PRODUCTOS, Fichas.CARPETA_PISTOLAS, Fichas.CARPETA_SISTEMAS, "capas", Fichas.CARPETA_SECADO]:
		for d: Dictionary in campos(carpeta):
			if str(d.get("campo", "")).is_empty() or str(d.get("etiqueta", "")).is_empty():
				errores.append("%s: cada campo necesita «campo» y «etiqueta»." % carpeta)
			var tipo := str(d.get("tipo", "numero"))
			if tipo == "opcion" or tipo == "ayudas":
				if (d.get("opciones", []) as Array).is_empty():
					errores.append("%s.%s: faltan las opciones." % [carpeta, d.get("campo", "")])
			elif tipo == "numero" or tipo == "entero":
				if not d.has("minimo") or not d.has("maximo") or float(d["minimo"]) > float(d["maximo"]):
					errores.append("%s.%s: falta el rango o mínimo > máximo." % [carpeta, d.get("campo", "")])
				if float(d.get("paso", 0.0)) <= 0.0:
					errores.append("%s.%s: el paso debe ser mayor que 0." % [carpeta, d.get("campo", "")])
	return errores


static func _num(valor: float) -> String:
	if is_equal_approx(valor, roundf(valor)):
		return str(int(roundf(valor)))
	return String.num(valor, 2).replace(".", ",")
