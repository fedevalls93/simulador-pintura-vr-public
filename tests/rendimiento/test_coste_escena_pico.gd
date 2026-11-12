extends GutTest
## Presupuesto de dibujo de la escena principal en el menú con el preset de las Pico
## (primera prueba con gafas: 24 FPS en el menú, limitado por la GPU). Cuenta lo que
## se ve con CosteEscena, que funciona sin tarjeta. Las cifras de llamadas de dibujo y
## triángulos con tarjeta salen de tests/rendimiento/medicion_escena_pico.gd.

const ESCENA := preload("res://core/principal.tscn")
const RUTA_HISTORIAL := "user://tests/historial_coste_escena.json"
const CARPETA_RECUPERACION := "user://tests/recuperacion_coste_escena"
## Medido el 5 nov 2026: 77 mallas y ~2900 triángulos en el menú. Si se pasa mucho
## de aquí, algo nuevo se está dibujando en el menú de las Pico: mirarlo antes de subirlo.
const MAX_MALLAS := 110
## 12 nov 2026: 6000 → 10000 al poner la pistola definitiva (≤ 7.000 triángulos en la versión
## Pico, con el detalle horneado en un mapa de normales; gun/README.md); sin ella el menú sigue en
## ~1500. PENDIENTE VALIDAR (gafas): que con la pistola a la vista se mantengan los 72 FPS
## (docs/pruebas-pendientes-gafas.md).
## 12 nov 2026: 10000 → 14000 con la cabina de Blender (versión Pico: ~2.300 triángulos, una sola
## malla con 2 materiales y sin sombreado; las mallas del menú bajan de 77 a 19). Medido: ~10.100.
const MAX_TRIANGULOS := 14000

var _preset_original: PresetCalidad


func before_all() -> void:
	var config := (load(GestorSesion.RUTA_CONFIGURACION) as ConfiguracionSesion).duplicate() as ConfiguracionSesion
	config.ruta_historial = RUTA_HISTORIAL
	config.carpeta_recuperacion = CARPETA_RECUPERACION
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	GestorSesion.inicializar(config)
	GestorSesion.restablecer()


func after_all() -> void:
	DirAccess.remove_absolute(RUTA_HISTORIAL)
	DirAccess.remove_absolute(CARPETA_RECUPERACION)
	GestorSesion.inicializar(load(GestorSesion.RUTA_CONFIGURACION))
	GestorSesion.restablecer()


func before_each() -> void:
	_preset_original = Calidad.preset_actual


func after_each() -> void:
	Calidad.aplicar(_preset_original)


## Escena principal en el menú con el preset indicado. Devuelve el recuento.
func _contar_menu(id_preset: String) -> Dictionary:
	Calidad.aplicar(Calidad.cargar_preset(id_preset))
	var vista := SubViewport.new()
	vista.size = Vector2i(320, 180)
	add_child_autofree(vista)
	var principal := ESCENA.instantiate()
	# En las Pico no hay ventana del profesor (en headless tampoco se crea).
	(principal.get_node("InterfazSesion") as InterfazSesion).mostrar_panel_profesor = false
	vista.add_child(principal)
	await get_tree().process_frame
	await get_tree().process_frame
	var recuento := CosteEscena.contar(principal)
	gut.p("Menú con '%s': %s" % [id_preset, str(recuento)])
	return recuento


func test_el_menu_de_las_pico_cabe_en_el_presupuesto() -> void:
	var r := await _contar_menu(Calidad.PRESET_PICO)
	assert_eq(r.luces, 1, "una sola luz en tiempo real")
	assert_eq(r.direccionales, 1, "la luz simple de la cabina")
	assert_eq(r.focos + r.omnidireccionales, 0, "sin focos ni puntos de luz")
	assert_eq(r.luces_con_sombra, 0, "sin sombras dinámicas")
	assert_eq(r.sondas_reflejos, 0, "sin sonda de reflejos")
	assert_eq(r.decals, 0, "sin decals en el menú (la niebla de overspray va apagada en las Pico)")
	assert_eq(r.particulas, 0, "sin partículas")
	assert_eq(r.volumenes_niebla, 0, "sin niebla volumétrica")
	assert_eq(r.subvistas_cada_frame, 0, "el panel de menú no se redibuja en cada frame")
	assert_lte(r.mallas, MAX_MALLAS)
	assert_lte(r.triangulos, MAX_TRIANGULOS)


func test_en_el_pc_sigue_la_iluminacion_completa() -> void:
	var r := await _contar_menu(Calidad.PRESET_PC)
	assert_eq(r.focos, 6, "los 6 focos del techo")
	assert_eq(r.direccionales, 0, "sin la luz simple de las Pico")
	assert_eq(r.sondas_reflejos, 0, "los reflejos salen de la panorámica de la cabina, sin sonda")
	assert_gt(r.luces_con_sombra, 0, "con sombras")
