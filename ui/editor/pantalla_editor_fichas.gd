class_name PantallaEditorFichas
extends MarcoMenu
## Editor de fichas para el profesor: ver y cambiar los valores de los productos (también su
## ventana de repintado), las pistolas (el equipo), los sistemas de pintado y «Dejar secar» (la
## lista de tiempos y la ayuda de cada nivel) SIN tocar los ficheros de data/. Es un MarcoMenu (el
## componente común de todos los menús): igual en las gafas que en la ventana del profesor.
##
##   arriba:    Productos · Pistolas · Sistemas · Secado
##   izquierda: las fichas de esa carpeta (★ = con cambios guardados)
##   derecha:   los campos que se pueden editar (data/editor/por_defecto.tres), cada uno con
##              su unidad, − / + (y escritura directa en el PC) y el valor de data/ si se ha cambiado.
##              La lista de tiempos de «Dejar secar» se escribe en el PC («5 min; 1 h; 7 d»); en las
##              gafas solo se ve. La ayuda de cada nivel se cambia con − / + en los dos.
##   pie:       Restaurar ficha · Restaurar todo · Exportar · Importar; Aceptar = Guardar
##
## Al guardar se valida (rango razonable de cada campo y la coherencia de la ficha: p. ej.
## mínimo ≤ objetivo ≤ máximo) y, si algo falla, no se guarda nada y se dice qué y por qué.
## Los cambios van a user:// (Sobrescrituras) y se aplican desde la siguiente práctica.
## No se puede abrir con una práctica en marcha, ni desde las gafas en modo examen
## (GestorSesion.puede_editar_fichas).

## Los campos se enseñan en esta cantidad de columnas: todos a la vez, sin desplazar.
const COLUMNAS_FORMULARIO := 3
const CARPETAS := [["productos", "Productos"], ["pistolas", "Pistolas"], ["sistemas", "Sistemas"], ["secado", "Secado"]]

## Carpeta y ficha que se están viendo.
var carpeta: String = Fichas.CARPETA_PRODUCTOS
var id_ficha: String = ""
## Cambios sin guardar de la ficha elegida (mismo formato que Sobrescrituras: los de las capas
## en "capas": {"0": {campo: valor}}).
var pendientes: Dictionary = {}
## Mensaje del último guardado, importación… (errores en rojo).
var etiqueta_mensaje: Label = null
var botones_carpeta: Dictionary = {}
var botones_ficha: Dictionary = {}
## "campo" o "capa/campo" -> LineEdit con el valor.
var campos: Dictionary = {}
var boton_guardar: Button = null
var boton_restaurar: Button = null
var boton_restaurar_todo: Button = null
var boton_exportar: Button = null
var boton_importar: Button = null
## false en las gafas: los valores se cambian con − / + (no hay teclado).
var escritura_libre: bool = true

var _al_salir: Callable = Callable()
var _profesor: bool = false
var _lista: VBoxContainer = null
var _formulario: VBoxContainer = null
var _grupo_carpeta := ButtonGroup.new()
var _grupo_ficha := ButtonGroup.new()
var _config: ConfiguracionEditorFichas = null


## al_salir: qué hace Atrás. profesor: abierto desde la ventana del profesor (PC).
func _init(al_salir: Callable = Callable(), profesor: bool = false, con_teclado: bool = true) -> void:
	super("Editor de fichas (profesor)")
	_al_salir = al_salir
	_profesor = profesor
	escritura_libre = con_teclado
	_config = Sobrescrituras.configuracion()
	for par in CARPETAS:
		var b := ComponentesUI.boton(par[1], "Opcion", 56.0)
		b.toggle_mode = true
		b.button_group = _grupo_carpeta
		b.custom_minimum_size.x = 150.0
		b.pressed.connect(elegir_carpeta.bind(par[0]))
		botones_carpeta[par[0]] = b
		barra_titulo.add_child(b)
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 20)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(cuerpo)
	_lista = VBoxContainer.new()
	_lista.custom_minimum_size.x = 340.0
	_lista.add_theme_constant_override("separation", 8)
	cuerpo.add_child(_lista)
	_formulario = VBoxContainer.new()
	_formulario.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_formulario.add_theme_constant_override("separation", 6)
	cuerpo.add_child(_formulario)
	etiqueta_mensaje = ComponentesUI.etiqueta("", "Secundario", true)
	contenido.add_child(etiqueta_mensaje)

	boton_restaurar = _boton_pie("Restaurar ficha", restaurar_ficha)
	boton_restaurar_todo = _boton_pie("Restaurar todo", restaurar_todo)
	boton_exportar = _boton_pie("Exportar", exportar)
	boton_importar = _boton_pie("Importar", importar)
	poner_atras(_salir, "Salir")
	vigilar_cambios(func() -> bool: return not pendientes.is_empty())
	poner_aceptar(guardar, "Guardar")
	boton_guardar = boton_aceptar
	if not puede_editar():
		_bloquear()
		return
	elegir_carpeta(Fichas.CARPETA_PRODUCTOS)


## true si ahora se puede editar (ver GestorSesion.puede_editar_fichas).
func puede_editar() -> bool:
	return GestorSesion.puede_editar_fichas(_profesor)


## Enseña las fichas de una carpeta ("productos", "pistolas" o "sistemas") y elige la primera.
func elegir_carpeta(nueva: String) -> void:
	carpeta = nueva
	pendientes = {}
	if botones_carpeta.has(nueva):
		(botones_carpeta[nueva] as Button).set_pressed_no_signal(true)
	for hijo in _lista.get_children():
		_lista.remove_child(hijo)
		hijo.queue_free()
	botones_ficha.clear()
	var primera := ""
	for id in Fichas.listar(carpeta):
		var ficha: Resource = Fichas.ficha(carpeta, id)
		if ficha == null:
			continue
		var b := ComponentesUI.boton(_texto_ficha(id, ficha), "Opcion", 56.0)
		# Con minúsculas el nombre ocupa menos y cabe entero en la lista.
		b.text = _texto_ficha(id, ficha)
		b.toggle_mode = true
		b.button_group = _grupo_ficha
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Los nombres largos (pistolas) se parten en dos líneas en lugar de ensanchar la lista.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(elegir_ficha.bind(id))
		botones_ficha[id] = b
		_lista.add_child(b)
		if primera.is_empty():
			primera = id
	elegir_ficha(primera)


## Enseña los campos de una ficha (se pierden los cambios sin guardar de la anterior).
func elegir_ficha(id: String) -> void:
	id_ficha = id
	pendientes = {}
	if botones_ficha.has(id):
		(botones_ficha[id] as Button).set_pressed_no_signal(true)
	_construir_formulario()


## Valor que se ve ahora de un campo (con los cambios guardados y los pendientes).
## capa: índice de la capa en un sistema (-1 = la ficha).
func valor(campo: String, capa: int = -1) -> Variant:
	if capa >= 0:
		var por_capa: Dictionary = pendientes.get(Sobrescrituras.CLAVE_CAPAS, {})
		var de_capa: Dictionary = por_capa.get(str(capa), {})
		if de_capa.has(campo):
			return de_capa[campo]
		var sistema := _ficha_actual() as SistemaPintado
		return sistema.capa(capa).get(campo) if sistema != null and sistema.capa(capa) != null else null
	if pendientes.has(campo):
		return pendientes[campo]
	var ficha := _ficha_actual()
	return ficha.get(campo) if ficha != null else null


## Cambia un valor (sin guardar todavía). Devuelve el error del campo ("" = vale).
func poner_valor(campo: String, nuevo: Variant, capa: int = -1) -> String:
	var definicion := _config.definicion("capas" if capa >= 0 else carpeta, campo)
	if definicion.is_empty():
		return "«%s» no se puede editar." % campo
	if str(definicion.get("tipo", "numero")) == "entero":
		nuevo = int(roundf(float(nuevo)))
	if capa >= 0:
		var por_capa: Dictionary = pendientes.get(Sobrescrituras.CLAVE_CAPAS, {})
		var de_capa: Dictionary = por_capa.get(str(capa), {})
		de_capa[campo] = nuevo
		por_capa[str(capa)] = de_capa
		pendientes[Sobrescrituras.CLAVE_CAPAS] = por_capa
	else:
		pendientes[campo] = nuevo
	var error := ConfiguracionEditorFichas.error_valor(definicion, nuevo)
	_refrescar_campo(campo, capa)
	if str(definicion.get("tipo", "")) == "ayudas":
		_refrescar_ayudas(campo)
	_mostrar_mensaje(error, not error.is_empty())
	return error


## Guarda los cambios de la ficha (los que ya tenía y los pendientes). Devuelve los errores
## (vacío = guardado). Si hay alguno, no se guarda nada.
func guardar() -> PackedStringArray:
	if not puede_editar() or id_ficha.is_empty():
		return PackedStringArray(["Ahora no se pueden editar las fichas."])
	var cambios := _fusionar(Sobrescrituras.cambios(carpeta, id_ficha), pendientes)
	var errores := Sobrescrituras.guardar_ficha(carpeta, id_ficha, cambios)
	if errores.is_empty():
		pendientes = {}
		_mostrar_mensaje("Guardado. Se aplica desde la siguiente práctica. (Los valores de data/ no se han tocado.)", false)
		GestorSesion.recargar_fichas()
		_refrescar_lista()
		_construir_formulario()
	else:
		_mostrar_mensaje("No se ha guardado:\n• " + "\n• ".join(errores), true)
	return errores


## Vuelve a los valores de data/ en la ficha elegida.
func restaurar_ficha() -> void:
	if not puede_editar() or id_ficha.is_empty():
		return
	Sobrescrituras.restaurar_ficha(carpeta, id_ficha)
	pendientes = {}
	GestorSesion.recargar_fichas()
	_refrescar_lista()
	_construir_formulario()
	_mostrar_mensaje("Restaurados los valores de data/ en «%s»." % id_ficha, false)


## Vuelve a los valores de data/ en todas las fichas.
func restaurar_todo() -> void:
	if not puede_editar():
		return
	var error := Sobrescrituras.restaurar_todo()
	pendientes = {}
	GestorSesion.recargar_fichas()
	_refrescar_lista()
	_construir_formulario()
	_mostrar_mensaje("Restaurados los valores de data/ en todas las fichas." if error == OK
			else "No se pudo guardar (%s)." % error_string(error), error != OK)


## Escribe todos los cambios en el fichero de intercambio (para llevarlos a otro equipo).
func exportar() -> Error:
	var ruta := _config.ruta_intercambio
	var error := Sobrescrituras.exportar(ruta)
	_mostrar_mensaje("Exportado a %s" % ProjectSettings.globalize_path(ruta) if error == OK
			else "No se pudo exportar (%s)." % error_string(error), error != OK)
	return error


## Lee el fichero de intercambio y, si todo vale, sustituye a los cambios actuales.
func importar() -> PackedStringArray:
	if not puede_editar():
		return PackedStringArray(["Ahora no se pueden editar las fichas."])
	var ruta := _config.ruta_intercambio
	var errores := Sobrescrituras.importar(ruta)
	if errores.is_empty():
		pendientes = {}
		GestorSesion.recargar_fichas()
		_refrescar_lista()
		_construir_formulario()
		_mostrar_mensaje("Importado de %s" % ProjectSettings.globalize_path(ruta), false)
	else:
		_mostrar_mensaje("No se ha importado nada:\n• " + "\n• ".join(errores), true)
	return errores


# --- Interno -------------------------------------------------------------------------------

func _ficha_actual() -> Resource:
	if id_ficha.is_empty():
		return null
	return Fichas.ficha(carpeta, id_ficha)


## Ficha de data/ sin cambios (para enseñar el valor original).
func _ficha_original() -> Resource:
	return load(Fichas.ruta(carpeta, id_ficha)) if not id_ficha.is_empty() else null


func _texto_ficha(id: String, ficha: Resource) -> String:
	return ("★ " if Sobrescrituras.tiene(carpeta, id) else "") + _nombre_ficha(id, ficha)


static func _nombre_ficha(id: String, ficha: Resource) -> String:
	if ficha is ConfiguracionSecado:
		return "Dejar secar"
	return str(ficha.get("nombre")) if ficha.get("nombre") != null else id


func _refrescar_lista() -> void:
	for id: String in botones_ficha:
		var ficha: Resource = Fichas.ficha(carpeta, id)
		if ficha != null:
			(botones_ficha[id] as Button).text = _texto_ficha(id, ficha)


func _construir_formulario() -> void:
	for hijo in _formulario.get_children():
		_formulario.remove_child(hijo)
		hijo.queue_free()
	campos.clear()
	var ficha := _ficha_actual()
	if ficha == null:
		return
	_formulario.add_child(ComponentesUI.etiqueta("%s · %s" % [_nombre_ficha(id_ficha, ficha), id_ficha], "Subtitulo", true))
	var rejilla := ComponentesUI.rejilla(COLUMNAS_FORMULARIO, 10)
	_formulario.add_child(rejilla)
	_rellenar_campos(rejilla, _config.campos(carpeta), -1)
	if ficha is SistemaPintado:
		var sistema := ficha as SistemaPintado
		for k in sistema.numero_capas():
			var capa := sistema.capa(k)
			var rotulo := ComponentesUI.etiqueta("CAPA %d · %s" % [k + 1, capa.nombre_mostrado().to_upper()], "Rotulo")
			rotulo.add_theme_color_override("font_color", TemaIndustrial.ACENTO)
			_formulario.add_child(rotulo)
			var rejilla_capa := ComponentesUI.rejilla(COLUMNAS_FORMULARIO, 10)
			_formulario.add_child(rejilla_capa)
			_rellenar_campos(rejilla_capa, _config.campos("capas"), k)


## Los campos de una ficha (o de una capa) en la rejilla; los que necesitan una fila entera (la lista
## de tiempos de «Dejar secar», la ayuda de cada nivel) van debajo de la rejilla.
func _rellenar_campos(rejilla: GridContainer, definiciones: Array[Dictionary], capa: int) -> void:
	for d: Dictionary in definiciones:
		var tipo := str(d.get("tipo", ""))
		if tipo == "ayudas":
			for perfil in Fichas.dificultades():
				_formulario.add_child(_fila_ayuda(d, perfil.id, perfil.nombre))
		elif tipo == "lista_tiempos" or tipo == "texto":
			_formulario.add_child(_fila_campo(d, capa, true))
		else:
			rejilla.add_child(_fila_campo(d, capa, false))


## Un campo. fila_entera: una fila propia, con el texto a un lado (lista de tiempos); si no, una
## casilla de la rejilla: el nombre arriba y, debajo, el valor con − / +.
func _fila_campo(d: Dictionary, capa: int, fila_entera: bool) -> Control:
	var campo := str(d["campo"])
	var tipo_campo := str(d.get("tipo", "numero"))
	# La lista de tiempos es larguísima: su nombre arriba y el texto debajo, a todo el ancho.
	var fila: BoxContainer = HBoxContainer.new() if fila_entera and tipo_campo != "lista_tiempos" else VBoxContainer.new()
	fila.add_theme_constant_override("separation", 8 if fila_entera else 2)
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", -2)
	var unidad := str(d.get("unidad", ""))
	textos.add_child(ComponentesUI.etiqueta("%s%s" % [d["etiqueta"], " (%s)" % unidad if not unidad.is_empty() else ""], "Secundario", true))
	var original := ComponentesUI.etiqueta("", "Rotulo", true)
	original.name = "Original"
	textos.add_child(original)
	fila.add_child(textos)
	var tipo := str(d.get("tipo", "numero"))
	var texto := ComponentesUI.campo_texto()
	texto.custom_minimum_size.x = 120.0
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.editable = escritura_libre and tipo != "opcion"
	if not fila_entera:
		# Casilla de la rejilla: menos margen interior para que entren tres columnas.
		texto.add_theme_stylebox_override("normal", TemaIndustrial.caja(Color("0b0d0f"), TemaIndustrial.LINEA, 2, 4, 10, 10))
		texto.add_theme_stylebox_override("focus", TemaIndustrial.caja(Color("0b0d0f"), TemaIndustrial.ACENTO, 3, 4, 10, 10))
	var entrada: BoxContainer = fila if fila_entera and tipo_campo != "lista_tiempos" else HBoxContainer.new()
	entrada.add_theme_constant_override("separation", 8)
	if entrada != fila:
		fila.add_child(entrada)
	if tipo == "texto":
		texto.custom_minimum_size.x = 560.0
	if tipo == "lista_tiempos":
		# Se ve entera (fila propia, más ancha): «5 min; 10 min; …; 7 días».
		texto.custom_minimum_size.x = 0.0
		if not escritura_libre:
			textos.add_child(ComponentesUI.etiqueta("(se cambia desde el editor del PC)", "Rotulo"))
	texto.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	texto.text_submitted.connect(func(_t: String) -> void: _leer_texto(campo, capa, texto))
	texto.focus_exited.connect(func() -> void: _leer_texto(campo, capa, texto))
	entrada.add_child(texto)
	var clave := _clave(campo, capa)
	campos[clave] = texto
	if tipo != "texto" and tipo != "lista_tiempos":
		var menos := ComponentesUI.boton("−", "", 52.0)
		menos.custom_minimum_size.x = 64.0
		menos.pressed.connect(_pasar.bind(campo, capa, -1))
		entrada.add_child(menos)
		var mas := ComponentesUI.boton("+", "", 52.0)
		mas.custom_minimum_size.x = 64.0
		mas.pressed.connect(_pasar.bind(campo, capa, 1))
		entrada.add_child(mas)
	texto.set_meta(&"original", original)
	_refrescar_campo(campo, capa)
	return fila


## Fila de la ayuda de un nivel de dificultad (campo de tipo "ayudas"): − / + cambian la ayuda.
func _fila_ayuda(d: Dictionary, nivel: String, nombre_nivel: String) -> Control:
	var campo := str(d["campo"])
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	var rotulo := ComponentesUI.etiqueta("%s en %s" % [d["etiqueta"], nombre_nivel], "Secundario", true)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(rotulo)
	var texto := ComponentesUI.campo_texto()
	texto.custom_minimum_size.x = 380.0
	texto.editable = false
	texto.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(texto)
	campos["%s:%s" % [campo, nivel]] = texto
	for pasos in [-1, 1]:
		var b := ComponentesUI.boton("−" if pasos < 0 else "+", "", 52.0)
		b.custom_minimum_size.x = 58.0
		b.pressed.connect(_pasar_ayuda.bind(campo, nivel, pasos))
		fila.add_child(b)
	_refrescar_ayudas(campo)
	return fila


func _pasar_ayuda(campo: String, nivel: String, pasos: int) -> void:
	var d := _config.definicion(carpeta, campo)
	var opciones: Array = d.get("opciones", [])
	var actual: Dictionary = (valor(campo) as Dictionary).duplicate()
	var k := maxi(opciones.find(str(actual.get(nivel, ""))), 0)
	actual[nivel] = opciones[posmod(k + pasos, opciones.size())]
	poner_valor(campo, actual)


func _refrescar_ayudas(campo: String) -> void:
	var actual: Variant = valor(campo)
	var original: Variant = _valor_original(campo, -1)
	for clave: String in campos:
		if not clave.begins_with(campo + ":"):
			continue
		var nivel := clave.trim_prefix(campo + ":")
		var texto: LineEdit = campos[clave]
		var ayuda := str((actual as Dictionary).get(nivel, ConfiguracionSecado.AYUDA_NINGUNA)) if actual is Dictionary else ""
		texto.text = ConfiguracionSecado.nombre_ayuda(ayuda)
		var cambiado := original is Dictionary and str((original as Dictionary).get(nivel, ConfiguracionSecado.AYUDA_NINGUNA)) != ayuda
		texto.add_theme_color_override("font_color", TemaIndustrial.ACENTO if cambiado else TemaIndustrial.TEXTO)


func _pasar(campo: String, capa: int, pasos: int) -> void:
	var d := _config.definicion("capas" if capa >= 0 else carpeta, campo)
	if str(d.get("tipo", "")) == "opcion":
		var opciones: Array = d.get("opciones", [])
		var k := maxi(opciones.find(str(valor(campo, capa))), 0)
		poner_valor(campo, opciones[posmod(k + pasos, opciones.size())], capa)
		return
	var actual := float(valor(campo, capa))
	var nuevo := clampf(actual + pasos * float(d.get("paso", 1.0)), float(d.get("minimo", -INF)), float(d.get("maximo", INF)))
	poner_valor(campo, nuevo, capa)


func _leer_texto(campo: String, capa: int, texto: LineEdit) -> void:
	var d := _config.definicion("capas" if capa >= 0 else carpeta, campo)
	var tipo := str(d.get("tipo", "numero"))
	if tipo == "opcion":
		return
	if tipo == "lista_tiempos":
		if texto.text == _formatear(valor(campo, capa), d):
			return
		var tiempos: Array = []
		for parte in texto.text.split(";", false):
			var segundos := VentanaRepintado.leer_tiempo(parte)
			if segundos <= 0.0:
				_mostrar_mensaje("«%s»: no entiendo «%s». Escribe los tiempos separados por «;», p. ej. «5 min; 1 h; 7 d»." % [
					d.get("etiqueta", campo), parte.strip_edges()], true)
				_refrescar_campo(campo, capa)
				return
			tiempos.append(segundos)
		poner_valor(campo, tiempos, capa)
		return
	if tipo == "texto":
		if texto.text != str(valor(campo, capa)):
			poner_valor(campo, texto.text.strip_edges(), capa)
		return
	var limpio := texto.text.strip_edges().replace(",", ".")
	if not limpio.is_valid_float():
		_mostrar_mensaje("«%s»: escribe un número (con coma o punto decimal)." % d.get("etiqueta", campo), true)
		_refrescar_campo(campo, capa)
		return
	var escala := float(d.get("escala", 1.0))
	var nuevo := limpio.to_float() / escala
	if not is_equal_approx(nuevo, float(valor(campo, capa))):
		poner_valor(campo, nuevo, capa)


func _refrescar_campo(campo: String, capa: int) -> void:
	var texto: LineEdit = campos.get(_clave(campo, capa))
	if texto == null:
		return
	var d := _config.definicion("capas" if capa >= 0 else carpeta, campo)
	var actual: Variant = valor(campo, capa)
	texto.text = _formatear(actual, d)
	var original: Variant = _valor_original(campo, capa)
	var etiqueta: Label = texto.get_meta(&"original")
	var cambiado := original != null and str(_formatear(original, d)) != texto.text
	etiqueta.text = "data/: %s" % _formatear(original, d) if cambiado else ""
	etiqueta.visible = cambiado
	var error := ConfiguracionEditorFichas.error_valor(d, actual) if actual != null else ""
	texto.add_theme_color_override("font_color", TemaIndustrial.MAL if not error.is_empty()
			else (TemaIndustrial.ACENTO if cambiado else TemaIndustrial.TEXTO))


func _valor_original(campo: String, capa: int) -> Variant:
	var ficha := _ficha_original()
	if ficha == null:
		return null
	if capa >= 0:
		var sistema := ficha as SistemaPintado
		return sistema.capa(capa).get(campo) if sistema != null and sistema.capa(capa) != null else null
	return ficha.get(campo)


static func _formatear(v: Variant, d: Dictionary) -> String:
	if v == null:
		return "—"
	match str(d.get("tipo", "numero")):
		"texto":
			return str(v)
		"opcion":
			return ConfiguracionSecado.nombre_ayuda(str(v))
		"lista_tiempos":
			var partes := PackedStringArray()
			for segundos: Variant in v:
				partes.append(VentanaRepintado.texto_tiempo(float(segundos)))
			return "; ".join(partes)
	var x := float(v) * float(d.get("escala", 1.0))
	if str(d.get("tipo", "numero")) == "entero" or is_equal_approx(x, roundf(x)):
		return str(int(roundf(x)))
	return String.num(x, 3).replace(".", ",")


static func _clave(campo: String, capa: int) -> String:
	return campo if capa < 0 else "%d/%s" % [capa, campo]


## Une los cambios guardados con los pendientes (los de las capas, campo a campo).
static func _fusionar(guardados: Dictionary, nuevos: Dictionary) -> Dictionary:
	var salida := guardados.duplicate(true)
	for clave: String in nuevos:
		if clave == Sobrescrituras.CLAVE_CAPAS:
			var por_capa: Dictionary = salida.get(clave, {})
			for k: String in nuevos[clave]:
				var de_capa: Dictionary = por_capa.get(k, {})
				de_capa.merge(nuevos[clave][k], true)
				por_capa[k] = de_capa
			salida[clave] = por_capa
		else:
			salida[clave] = nuevos[clave]
	return salida


func _mostrar_mensaje(texto: String, error: bool) -> void:
	etiqueta_mensaje.text = texto
	etiqueta_mensaje.add_theme_color_override("font_color", TemaIndustrial.MAL if error else TemaIndustrial.BIEN)


func _boton_pie(texto: String, accion: Callable) -> Button:
	var b := ComponentesUI.boton(texto, "", MarcoMenu.ALTO_PIE)
	b.pressed.connect(func() -> void: accion.call())
	pie_centro.add_child(b)
	return b


func _bloquear() -> void:
	for b: Button in [boton_restaurar, boton_restaurar_todo, boton_importar, boton_guardar]:
		b.disabled = true
	for b: Button in botones_carpeta.values():
		b.disabled = true
	var texto := "El editor de fichas no se puede abrir ahora: "
	if GestorSesion.practica_en_marcha() or GestorSesion.sistema_en_marcha():
		texto += "hay una práctica en marcha. Termínala o cancélala."
	elif GestorSesion.modo == GestorSesion.MODO_EXAMEN and not _profesor:
		texto += "en modo examen el alumno no puede cambiar los valores con los que se le evalúa."
	else:
		texto += "solo se puede desde el menú o los resultados."
	_mostrar_mensaje(texto, true)


func _salir() -> void:
	if _al_salir.is_valid():
		_al_salir.call()
