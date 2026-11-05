class_name PantallaRecuperar
extends VBoxContainer
## Al arrancar, si el simulador se cerró de golpe a mitad de un intento: quién
## era, qué pintaba y cuánto llevaba, y qué hacer con él.
##   Continuar pintando   rehace lo pintado y el alumno sigue donde lo dejó.
##   Ver la nota          rehace lo pintado y lo evalúa tal cual.
##   Descartar            queda en el historial como "interrumpido".

var boton_continuar: Button = null
var boton_evaluar: Button = null
var boton_descartar: Button = null


func _init() -> void:
	add_theme_constant_override("separation", 16)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var datos := GestorSesion.intento_recuperable
	add_child(ComponentesUI.etiqueta("RECUPERACIÓN", "Rotulo"))
	add_child(ComponentesUI.etiqueta("Hay un intento sin terminar", "Titulo"))
	add_child(ComponentesUI.etiqueta(
		"El simulador se cerró mientras %s estaba pintando. Lo pintado está guardado: se puede seguir donde lo dejó." % str(datos.get("alumno", "un alumno")),
		"Subtitulo", true))

	var resumen := VBoxContainer.new()
	resumen.add_theme_constant_override("separation", 6)
	resumen.add_child(ComponentesUI.etiqueta(str(datos.get("alumno", "—")), "Subtitulo"))
	var pieza := Fichas.pieza(str(datos.get("pieza_id", "")))
	var producto := Fichas.producto(str(datos.get("producto_id", "")))
	resumen.add_child(ComponentesUI.etiqueta("%s · %s · %s" % [
		pieza.nombre if pieza != null else str(datos.get("pieza_nombre", "—")),
		producto.nombre if producto != null else str(datos.get("producto_nombre", "—")),
		str(datos.get("modo", ""))], "Secundario", true))
	var fase := "ya había terminado; faltaba la nota" if str(datos.get("fase", "")) == "evaluando" else "estaba pintando"
	resumen.add_child(ComponentesUI.etiqueta("%s pintando · %s · guardado %s" % [
		FormatoUI.reloj(float(datos.get("tiempo_pintando_s", 0.0))), fase,
		FormatoUI.fecha_corta(str(datos.get("actualizado_iso", "")))], "Secundario", true))
	var tarjeta := ComponentesUI.tarjeta(resumen)
	tarjeta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tarjeta)

	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 12)
	boton_descartar = ComponentesUI.boton("Descartar", "BotonPeligro")
	boton_descartar.custom_minimum_size.x = 220.0
	boton_descartar.pressed.connect(func() -> void: GestorSesion.descartar_intento_recuperable())
	pie.add_child(boton_descartar)
	pie.add_child(ComponentesUI.expansor())
	boton_evaluar = ComponentesUI.boton("Ver la nota de lo pintado")
	boton_evaluar.pressed.connect(func() -> void: GestorSesion.recuperar_intento(false))
	pie.add_child(boton_evaluar)
	boton_continuar = ComponentesUI.boton("Continuar pintando", "BotonPrimario", 86.0)
	boton_continuar.custom_minimum_size.x = 340.0
	boton_continuar.pressed.connect(func() -> void: GestorSesion.recuperar_intento(true))
	boton_continuar.disabled = str(datos.get("fase", "")) == "evaluando"
	pie.add_child(boton_continuar)
	add_child(pie)
