extends RefCounted
## Comprueba que un menú se lee bien en las gafas: con la distancia real del panel a los
## ojos, el texto, los títulos y los botones miden al menos lo que dice
## data/legibilidad/por_defecto.tres (ángulo visual), ningún texto se corta dentro de su
## botón o etiqueta y entre el texto y el borde de su cuadro hay al menos el 5 % de aire.
## Sin nodos propios: lo usan tests/ui/test_legibilidad_menus.gd y tools/comprobar_menus.sh.

## Variaciones de etiqueta que cuentan como título (el resto es texto normal).
const VARIACIONES_TITULO := ["Titulo"]
## Margen que se tolera (px de la maqueta) por redondeos.
const TOLERANCIA_PX := 0.6


## Distancia (m) de los ojos del alumno con gafas al panel de ese menú: la real, de los ojos de pie en su
## sitio de la cabina al centro del panel acoplado a su pared (data/anclaje_paneles/). El menú de mano va
## en la muñeca: su distancia es la supuesta de data/legibilidad/. `escena` es la escena principal con la
## cabina y la interfaz montadas.
static func distancia_ojos_m(id: StringName, panel: PanelMenu3D, escena: Node3D,
		c: ConfiguracionLegibilidad) -> float:
	var interfaz: InterfazSesion = escena.get("interfaz")
	var perfil := perfil_de(id, panel, interfaz)
	if perfil == &"":
		return c.distancia_menu_mano_vr_m
	var contexto := interfaz.contexto_anclaje()
	var centro := CalculoAnclaje.pose_en_pared(contexto, interfaz.configuracion_anclajes, interfaz.configuracion_anclajes.ficha(perfil)).origin
	return contexto.ojos().distance_to(centro)


## Qué panel del registro (RegistroPaneles) es el de esa pantalla del recorrido; &"" si es el menú de mano
## (fuera del registro: va en la muñeca).
static func perfil_de(id: StringName, panel: PanelMenu3D, interfaz: InterfazSesion) -> StringName:
	if panel == interfaz.panel_mano:
		return &""
	if String(id).begins_with("portada_"):
		return RegistroPaneles.PORTADA
	if id == &"feria":
		return RegistroPaneles.FERIA
	if panel == interfaz.panel_pausa:
		return RegistroPaneles.PAUSA
	if id in [&"pintando", &"pintando_examen", &"pintando_capas", &"tutorial_pintando", &"pintando_oreo"]:
		return RegistroPaneles.PRACTICA
	return RegistroPaneles.MENU


## Metros que mide en el mundo un píxel de la maqueta del panel (ancho).
static func metros_por_pixel(panel: PanelMenu3D) -> float:
	return panel.tamano_m.x / float(panel.tamano_maqueta().x) * panel.global_transform.basis.x.length()


## Una fila por control con texto o botón: {"control", "nombre", "tipo" (&"titulo", &"texto",
## &"boton"), "grados" (altura de letra o alto del botón), "minimo", "margen_px", "margen_min_px"}.
static func medir(raiz: Control, panel: PanelMenu3D, distancia_m: float, c: ConfiguracionLegibilidad) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	var mpp := metros_por_pixel(panel)
	for nodo in raiz.find_children("*", "Control", true, false):
		var control := nodo as Control
		if control == null or not control.is_visible_in_tree() or control.size.x < 0.5 or control.size.y < 0.5:
			continue
		var tam_letra := _tamano_letra(control)
		if tam_letra > 0:
			var tipo := &"texto"
			var minimo := c.texto_min_grados
			if control is Label and String((control as Label).theme_type_variation) in VARIACIONES_TITULO:
				tipo = &"titulo"
				minimo = c.titulo_min_grados
			salida.append({"control": control, "nombre": _nombre(control, raiz), "tipo": tipo,
					"grados": ConfiguracionLegibilidad.angulo_grados(tam_letra * mpp, distancia_m),
					"minimo": minimo, "tam_letra": tam_letra})
		# Cualquier botón (con texto o sin él: los de color) cuenta por su alto.
		if control is BaseButton:
			salida.append({"control": control, "nombre": _nombre(control, raiz), "tipo": &"boton",
					"grados": ConfiguracionLegibilidad.angulo_grados(control.size.y * mpp, distancia_m),
					"minimo": c.boton_alto_min_grados, "tam_letra": tam_letra})
	return salida


## Problemas del menú (vacío = cumple).
static func problemas(raiz: Control, panel: PanelMenu3D, distancia_m: float, c: ConfiguracionLegibilidad) -> PackedStringArray:
	var salida := PackedStringArray()
	for fila in medir(raiz, panel, distancia_m, c):
		if float(fila["grados"]) + 0.001 < float(fila["minimo"]):
			var que: String = {&"titulo": "título", &"texto": "texto", &"boton": "alto del botón"}[fila["tipo"]]
			salida.append("%s: %s de %.2f° (mínimo %.2f° a %.2f m)." % [
					fila["nombre"], que, fila["grados"], fila["minimo"], distancia_m])
	salida.append_array(_problemas_de_aire(raiz, panel, c))
	return salida


## Resumen para la tabla de tools/comprobar_menus.sh: menor ángulo de texto, de título y de botón.
static func resumen(raiz: Control, panel: PanelMenu3D, distancia_m: float, c: ConfiguracionLegibilidad) -> Dictionary:
	var menores := {&"texto": INF, &"titulo": INF, &"boton": INF}
	for fila in medir(raiz, panel, distancia_m, c):
		menores[fila["tipo"]] = minf(float(menores[fila["tipo"]]), float(fila["grados"]))
	return menores


# --- Texto cortado y aire hasta el borde ------------------------------------------------------

static func _problemas_de_aire(raiz: Control, panel: PanelMenu3D, c: ConfiguracionLegibilidad) -> PackedStringArray:
	var salida := PackedStringArray()
	var tamano := Vector2(panel.tamano_maqueta())
	for nodo in raiz.find_children("*", "Control", true, false):
		var control := nodo as Control
		if control == null or not control.is_visible_in_tree() or control.size.x < 0.5 or control.size.y < 0.5:
			continue
		var tam_letra := _tamano_letra(control)
		if tam_letra <= 0:
			continue
		var texto := _texto(control)
		if texto.is_empty():
			continue
		if control is Button or control is LineEdit:
			salida.append_array(_aire_en_boton(control, raiz, texto, tam_letra, c))
		else:
			salida.append_array(_aire_en_etiqueta(control, raiz, tamano, c))
	return salida


## Botón o campo: el texto (con sus márgenes internos) cabe, y a cada lado queda el aire mínimo.
static func _aire_en_boton(control: Control, raiz: Control, texto: String, tam_letra: int,
		c: ConfiguracionLegibilidad) -> PackedStringArray:
	var salida := PackedStringArray()
	var fuente := control.get_theme_font("font")
	var linea := texto.split("\n")[0] if control is Button else texto
	var ancho_texto := fuente.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_letra).x
	var alto_texto := fuente.get_height(tam_letra)
	var boton_partido := control is Button and (control as Button).autowrap_mode != TextServer.AUTOWRAP_OFF
	if boton_partido:
		# Texto partido en líneas: cuenta el ancho de su línea más larga con el ancho que tiene el botón.
		var caja_texto := fuente.get_multiline_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT,
				maxf(control.size.x - 2.0 * c.margen_texto_min_fraccion * minf(control.size.x, control.size.y), 1.0), tam_letra)
		ancho_texto = caja_texto.x
		alto_texto = caja_texto.y
	var minimo := c.margen_texto_min_fraccion * minf(control.size.x, control.size.y)
	var libre_x := (control.size.x - ancho_texto) * 0.5
	var libre_y := (control.size.y - alto_texto) * 0.5
	if libre_x + TOLERANCIA_PX < minimo or libre_y + TOLERANCIA_PX < minimo:
		salida.append("%s: el texto «%s» deja %.0f px (a los lados) y %.0f px (arriba y abajo) hasta el borde del botón; mínimo %.0f px (%d %% del lado menor)." % [
				_nombre(control, raiz), texto.left(30), libre_x, libre_y, minimo, roundi(c.margen_texto_min_fraccion * 100.0)])
	return salida


## Etiqueta: no se corta (si no se ajusta por líneas, su texto cabe en su ancho) y su
## rectángulo queda a un 5 % del lado menor de su cuadro (la tarjeta que la rodea o el panel).
static func _aire_en_etiqueta(control: Control, raiz: Control, tamano_panel: Vector2,
		c: ConfiguracionLegibilidad) -> PackedStringArray:
	var salida := PackedStringArray()
	var etiqueta := control as Label
	if etiqueta != null and etiqueta.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var fuente := control.get_theme_font("font")
		var ancho := fuente.get_string_size(etiqueta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tamano_letra(control)).x
		if ancho > control.size.x + TOLERANCIA_PX:
			salida.append("%s: el texto mide %.0f px y la etiqueta %.0f: se corta." % [
					_nombre(control, raiz), ancho, control.size.x])
	var caja := _caja_de(control, raiz)
	var rect_caja := Rect2(Vector2.ZERO, tamano_panel) if caja == null else caja.get_global_rect()
	var rect := control.get_global_rect()
	var minimo := c.margen_texto_min_fraccion * minf(rect_caja.size.x, rect_caja.size.y)
	var aire := minf(rect.position.x - rect_caja.position.x, rect_caja.end.x - rect.end.x)
	# Dentro de una lista que se desplaza, arriba y abajo no hay borde fijo: solo se mira a los lados.
	if not _en_lista(control, caja, raiz):
		aire = minf(aire, minf(rect.position.y - rect_caja.position.y, rect_caja.end.y - rect.end.y))
	if aire + TOLERANCIA_PX < minimo:
		salida.append("%s: queda a %.0f px del borde de su cuadro %s; mínimo %.0f px (%d %% del lado menor)." % [
				_nombre(control, raiz), aire, "(el panel)" if caja == null else _nombre(caja, raiz),
				minimo, roundi(c.margen_texto_min_fraccion * 100.0)])
	return salida


## La tarjeta o el botón con fondo que rodea al control (null = el panel entero).
static func _caja_de(control: Control, raiz: Control) -> Control:
	var padre := control.get_parent()
	while padre != null and padre != raiz.get_parent():
		if (padre is PanelContainer or padre is BaseButton) and padre != raiz:
			return padre as Control
		padre = padre.get_parent()
	return null


## true si entre el control y su cuadro (o el panel) hay una lista que se desplaza.
static func _en_lista(control: Control, caja: Control, raiz: Control) -> bool:
	var padre := control.get_parent()
	while padre != null and padre != caja and padre != raiz.get_parent():
		if padre is ScrollContainer:
			return true
		padre = padre.get_parent()
	return false


static func _tamano_letra(control: Control) -> int:
	if control is RichTextLabel:
		return control.get_theme_font_size("normal_font_size") if not _texto(control).is_empty() else 0
	if control is Label or control is Button or control is LineEdit:
		return control.get_theme_font_size("font_size") if not _texto(control).is_empty() else 0
	return 0


static func _texto(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	if control is LineEdit:
		var campo := control as LineEdit
		return campo.text if not campo.text.is_empty() else campo.placeholder_text
	if control is RichTextLabel:
		return (control as RichTextLabel).get_parsed_text()
	return ""


static func _nombre(control: Control, raiz: Control) -> String:
	var texto := _texto(control)
	return "%s%s (%s)" % [control.get_class(), " «%s»" % texto.left(40) if not texto.is_empty() else "",
			str(raiz.get_path_to(control))]
