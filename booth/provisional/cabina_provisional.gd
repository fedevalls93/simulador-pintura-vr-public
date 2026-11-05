@tool
class_name CabinaProvisional
extends Node3D
## Geometría y luces PROVISIONALES de la cabina, generadas por código.
##
## Cabina industrial de tiro cruzado: el aire entra por los filtros de la puerta
## doble (pared delantera, x negativa) y sale por el banco de filtros de la pared
## trasera (x positiva). Suelo de rejilla, paredes de chapa blanca, techo con
## filtro plenum y paneles de luz, y luminarias verticales en las paredes.
##
## Las luminarias verticales (junto a la puerta y en los laterales) solo emiten
## luz en su superficie: no son luces en tiempo real (no cuestan nada por frame).
## Están para que el barniz las refleje, como en una cabina real: en una chapa
## vertical, el alumno ve reflejado lo que tiene detrás y más abajo que sus ojos
## (la pared de la puerta), no el techo. La sonda de reflejos de Cabina las
## captura una vez al arrancar.
##
## Se sustituirá por el modelo de Blender: basta con cambiar el nodo "Geometria"
## de booth/cabina.tscn por la escena nueva (ver booth/README.md).
##
## Ejes: X = largo, Y = alto, Z = ancho. Suelo en y = 0, centro de la planta en
## el origen. Unidades: metros.
##
## Se genera al entrar en el árbol (también en el editor, por eso es @tool), antes
## de que LightmapGI asigne la iluminación horneada. Los nodos generados se crean
## siempre igual y con los mismos nombres, que es lo que LightmapGI necesita para
## encontrar sus mallas. Su dueño (owner) es este nodo: LightmapGI no hornea nodos
## sin dueño, y Godot no guarda en booth/cabina.tscn los nodos internos de una
## escena instanciada, así que el .tscn sigue pequeño.

## Medidas interiores: largo (x), alto (y), ancho (z).
@export var dimensiones_m := Vector3(7.0, 2.8, 4.0):
	set(valor):
		dimensiones_m = valor
		if is_inside_tree():
			regenerar()

@export_group("Luces del techo")
@export_range(1, 2) var filas_luces: int = 2:
	set(valor):
		filas_luces = valor
		if is_inside_tree():
			regenerar()
@export_range(1, 6) var luces_por_fila: int = 3:
	set(valor):
		luces_por_fila = valor
		if is_inside_tree():
			regenerar()
## Intensidad de cada luz del techo (provisional, se ajustará con las gafas).
@export var energia_luz: float = 2.0
## Luz blanca fría, tipo luz de día de cabina (~6500 K).
@export var color_luz := Color(0.95, 0.97, 1.0)
## Semiapertura del cono de cada luz (grados).
@export_range(10.0, 89.0) var apertura_luz_grados: float = 65.0

@export_group("Luminarias (reflejos en el barniz)")
## Brillo de la superficie de los paneles de luz (techo y paredes). Alto a propósito:
## un barniz solo refleja ~4 % de lo que tiene delante, y para que se vea el reflejo
## de un panel encima de una pintura blanca el panel tiene que ser muy brillante,
## como un fluorescente de verdad. Provisional, se ajustará con las gafas.
@export var energia_emision_paneles: float = 40.0
## Luminarias verticales a los dos lados de la puerta doble (pared delantera): son las
## que se reflejan en la pieza mirándola de frente.
@export var luminarias_puerta: bool = true
## Luminarias verticales en cada pared lateral (0 = ninguna): se reflejan al mirar la
## pieza de lado, como hace el pintor para "leer" el brillo.
@export_range(0, 4) var luminarias_por_lateral: int = 3
## Alto de las luminarias verticales y altura de su centro (m).
const ALTO_LUMINARIA_M := 1.8
const CENTRO_LUMINARIA_M := 1.5
const ANCHO_LUMINARIA_M := 0.3

const GROSOR_PARED_M := 0.05
const SEPARACION_JUNTAS_M := 1.0
const ANCHO_PUERTA_DOBLE_M := 2.8
const ALTO_PUERTA_DOBLE_M := 2.4
const ANCHO_PUERTA_PERSONAL_M := 0.9
const ALTO_PUERTA_PERSONAL_M := 2.1
const MARGEN_FILTROS_M := 0.2
const HUECO_FILTROS_M := 0.05
const COLUMNAS_FILTROS := 4
const FILAS_FILTROS := 2

var _mat_pared: StandardMaterial3D
var _mat_puerta: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_oscuro: StandardMaterial3D
var _mat_filtro_extraccion: StandardMaterial3D
var _mat_filtro_admision: StandardMaterial3D
var _mat_panel_luz: StandardMaterial3D


func _enter_tree() -> void:
	if get_child_count() == 0:
		_generar()


## Borra lo generado y lo vuelve a crear (al cambiar medidas o luces).
func regenerar() -> void:
	# free() y no queue_free(): los nombres nuevos deben quedar libres ya.
	for hijo: Node in get_children():
		remove_child(hijo)
		hijo.free()
	_generar()


## Caja interior de la cabina (de suelo a techo, de pared a pared).
func aabb_interior() -> AABB:
	return AABB(Vector3(-dimensiones_m.x / 2.0, 0.0, -dimensiones_m.z / 2.0), dimensiones_m)


func _generar() -> void:
	_crear_materiales()
	_generar_suelo()
	_generar_paredes()
	_generar_puertas()
	_generar_techo()
	_generar_luces()
	_generar_luminarias()


func _crear_materiales() -> void:
	_mat_pared = _material(Color(0.86, 0.87, 0.87), 0.55)
	_mat_puerta = _material(Color(0.8, 0.81, 0.82), 0.5)
	_mat_metal = _material(Color(0.55, 0.56, 0.57), 0.45, 0.8)
	_mat_oscuro = _material(Color(0.12, 0.12, 0.13), 0.6, 0.3)
	# Filtro de extracción (fibra de vidrio) algo amarillento por el overspray.
	_mat_filtro_extraccion = _material(Color(0.78, 0.74, 0.6), 1.0)
	# Filtro de admisión y plenum del techo: manta blanca.
	_mat_filtro_admision = _material(Color(0.93, 0.93, 0.91), 1.0)
	_mat_panel_luz = _material(Color(1, 1, 1), 0.3)
	_mat_panel_luz.emission_enabled = true
	_mat_panel_luz.emission = color_luz
	_mat_panel_luz.emission_energy_multiplier = energia_emision_paneles


func _material(color: Color, rugosidad: float, metalico: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rugosidad
	material.metallic = metalico
	return material


func _grupo(nombre: String) -> Node3D:
	var nodo := Node3D.new()
	nodo.name = nombre
	_anadir(self, nodo)
	return nodo


## Añade un nodo generado y le pone dueño (ver la explicación del principio).
func _anadir(padre: Node, nodo: Node) -> void:
	padre.add_child(nodo)
	# Abierta esta escena sola en el editor, un dueño haría que se guardase todo lo
	# generado dentro de cabina_provisional.tscn: ahí no se pone.
	if Engine.is_editor_hint() and is_inside_tree() and get_tree().edited_scene_root == self:
		return
	nodo.owner = self


## Caja estática (entra en el horneado de luz: lleva UV2 y gi_mode estático).
func _caja(padre: Node3D, nombre: String, tamano: Vector3, centro: Vector3, material: Material) -> MeshInstance3D:
	var malla := BoxMesh.new()
	malla.size = tamano
	malla.add_uv2 = true
	malla.material = material
	var instancia := MeshInstance3D.new()
	instancia.name = nombre
	instancia.mesh = malla
	instancia.position = centro
	instancia.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	_anadir(padre, instancia)
	return instancia


func _generar_suelo() -> void:
	var largo := dimensiones_m.x
	var ancho := dimensiones_m.z
	var material := ShaderMaterial.new()
	material.shader = preload("res://booth/provisional/rejilla.gdshader")
	material.set_shader_parameter("tamano_m", Vector2(largo, ancho))
	var malla := PlaneMesh.new()
	malla.size = Vector2(largo, ancho)
	malla.add_uv2 = true
	malla.material = material
	var suelo := MeshInstance3D.new()
	suelo.name = "Suelo"
	suelo.mesh = malla
	suelo.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	_anadir(self, suelo)


func _generar_paredes() -> void:
	var largo := dimensiones_m.x
	var alto := dimensiones_m.y
	var ancho := dimensiones_m.z
	var g := GROSOR_PARED_M
	var paredes := _grupo("Paredes")

	# Laterales de chapa con juntas verticales cada metro.
	for lado: int in [-1, 1]:
		var sufijo := "Izquierda" if lado < 0 else "Derecha"
		_caja(paredes, "Lateral" + sufijo, Vector3(largo + 2.0 * g, alto, g),
			Vector3(0.0, alto / 2.0, lado * (ancho / 2.0 + g / 2.0)), _mat_pared)
		var juntas := roundi(largo / SEPARACION_JUNTAS_M)
		for i: int in range(1, juntas):
			var x := -largo / 2.0 + i * largo / juntas
			_caja(paredes, "Junta%s%d" % [sufijo, i], Vector3(0.012, alto, 0.004),
				Vector3(x, alto / 2.0, lado * (ancho / 2.0 - 0.002)), _mat_oscuro)

	# Pared delantera (la de la puerta doble).
	_caja(paredes, "Delantera", Vector3(g, alto, ancho),
		Vector3(-largo / 2.0 - g / 2.0, alto / 2.0, 0.0), _mat_pared)

	# Pared trasera: banco de filtros de extracción sobre bastidor galvanizado.
	_caja(paredes, "Trasera", Vector3(g, alto, ancho),
		Vector3(largo / 2.0 + g / 2.0, alto / 2.0, 0.0), _mat_metal)
	var filtros := _grupo("FiltrosExtraccion")
	var ancho_util := ancho - 2.0 * MARGEN_FILTROS_M
	var alto_util := alto - 2.0 * MARGEN_FILTROS_M - 0.1
	var ancho_filtro := (ancho_util - (COLUMNAS_FILTROS - 1) * HUECO_FILTROS_M) / COLUMNAS_FILTROS
	var alto_filtro := (alto_util - (FILAS_FILTROS - 1) * HUECO_FILTROS_M) / FILAS_FILTROS
	for fila: int in FILAS_FILTROS:
		for columna: int in COLUMNAS_FILTROS:
			var z := -ancho_util / 2.0 + ancho_filtro / 2.0 + columna * (ancho_filtro + HUECO_FILTROS_M)
			var y := MARGEN_FILTROS_M + 0.1 + alto_filtro / 2.0 + fila * (alto_filtro + HUECO_FILTROS_M)
			_caja(filtros, "Filtro_%d_%d" % [fila, columna], Vector3(0.03, alto_filtro, ancho_filtro),
				Vector3(largo / 2.0 - 0.015, y, z), _mat_filtro_extraccion)


func _generar_puertas() -> void:
	var largo := dimensiones_m.x
	var ancho := dimensiones_m.z
	var puertas := _grupo("Puertas")

	# Puerta doble de la pared delantera, con filtros de admisión en cada hoja.
	var ancho_total := minf(ANCHO_PUERTA_DOBLE_M, ancho - 0.6)
	var alto_puerta := minf(ALTO_PUERTA_DOBLE_M, dimensiones_m.y - 0.2)
	var ancho_hoja := ancho_total / 2.0
	var x_cara := -largo / 2.0
	for lado: int in [-1, 1]:
		var sufijo := "Izquierda" if lado < 0 else "Derecha"
		var z := lado * ancho_hoja / 2.0
		_caja(puertas, "Hoja" + sufijo, Vector3(0.04, alto_puerta, ancho_hoja - 0.01),
			Vector3(x_cara + 0.02, alto_puerta / 2.0, z), _mat_puerta)
		var lado_filtro := minf(1.0, ancho_hoja - 0.3)
		_caja(puertas, "FiltroAdmision" + sufijo, Vector3(0.01, lado_filtro, lado_filtro),
			Vector3(x_cara + 0.045, alto_puerta * 0.66, z), _mat_filtro_admision)
		_caja(puertas, "Manilla" + sufijo, Vector3(0.04, 0.2, 0.03),
			Vector3(x_cara + 0.06, 1.05, lado * 0.08), _mat_oscuro)
		_caja(puertas, "Marco" + sufijo, Vector3(0.05, alto_puerta + 0.06, 0.06),
			Vector3(x_cara + 0.025, (alto_puerta + 0.06) / 2.0, lado * (ancho_total / 2.0 + 0.03)), _mat_oscuro)
	_caja(puertas, "MarcoSuperior", Vector3(0.05, 0.06, ancho_total + 0.12),
		Vector3(x_cara + 0.025, alto_puerta + 0.03, 0.0), _mat_oscuro)

	# Puerta de personal en el lateral derecho, junto a la pared delantera.
	var x := -largo / 2.0 + 0.4 + ANCHO_PUERTA_PERSONAL_M / 2.0
	var z_cara := ancho / 2.0
	_caja(puertas, "HojaPersonal", Vector3(ANCHO_PUERTA_PERSONAL_M, ALTO_PUERTA_PERSONAL_M, 0.04),
		Vector3(x, ALTO_PUERTA_PERSONAL_M / 2.0, z_cara - 0.02), _mat_puerta)
	_caja(puertas, "ManillaPersonal", Vector3(0.15, 0.04, 0.04),
		Vector3(x + ANCHO_PUERTA_PERSONAL_M / 2.0 - 0.12, 1.0, z_cara - 0.06), _mat_oscuro)


func _generar_techo() -> void:
	var largo := dimensiones_m.x
	var alto := dimensiones_m.y
	var ancho := dimensiones_m.z
	var g := GROSOR_PARED_M
	var techo := _grupo("Techo")
	_caja(techo, "Plafon", Vector3(largo + 2.0 * g, g, ancho + 2.0 * g),
		Vector3(0.0, alto + g / 2.0, 0.0), _mat_pared)
	# Filtro plenum: la manta por la que baja el aire limpio.
	_caja(techo, "FiltroPlenum", Vector3(largo - 0.4, 0.02, ancho * 0.4),
		Vector3(0.0, alto - 0.01, 0.0), _mat_filtro_admision)


## Z de cada fila de luces (cerca de las paredes laterales, como en las cabinas reales).
func _z_filas_luces() -> Array[float]:
	var ancho := dimensiones_m.z
	if filas_luces == 1:
		return [0.0]
	return [-(ancho / 2.0 - 0.55), ancho / 2.0 - 0.55]


func _generar_luces() -> void:
	var largo := dimensiones_m.x
	var alto := dimensiones_m.y
	var luces := _grupo("Luces")
	var tramo := largo / luces_por_fila
	var fila := 0
	for z: float in _z_filas_luces():
		for i: int in luces_por_fila:
			var x := -largo / 2.0 + (i + 0.5) * tramo
			_caja(luces, "Panel_%d_%d" % [fila, i], Vector3(tramo - 0.5, 0.04, 0.45),
				Vector3(x, alto - 0.02, z), _mat_panel_luz)
			var luz := SpotLight3D.new()
			luz.name = "Luz_%d_%d" % [fila, i]
			luz.position = Vector3(x, alto - 0.06, z)
			luz.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			luz.spot_angle = apertura_luz_grados
			luz.spot_range = alto + 1.5
			luz.light_energy = energia_luz
			luz.light_color = color_luz
			# Estática: entra en el horneado. En tiempo real solo ilumina lo que no
			# está horneado (pieza y pistola).
			luz.light_bake_mode = Light3D.BAKE_STATIC
			# Con sombra al hornear; Cabina la quita en tiempo real si el preset lo pide.
			luz.shadow_enabled = true
			_anadir(luces, luz)
		fila += 1


## Luminarias verticales (solo superficie emisiva): a los lados de la puerta doble y
## en las paredes laterales, entre las juntas de la chapa.
func _generar_luminarias() -> void:
	var largo := dimensiones_m.x
	var ancho := dimensiones_m.z
	var grupo := _grupo("Luminarias")
	var tamano_frontal := Vector3(0.03, ALTO_LUMINARIA_M, ANCHO_LUMINARIA_M)
	if luminarias_puerta:
		var ancho_puerta := minf(ANCHO_PUERTA_DOBLE_M, ancho - 0.6)
		var z := ancho_puerta / 2.0 + 0.06 + 0.12 + ANCHO_LUMINARIA_M / 2.0
		if z + ANCHO_LUMINARIA_M / 2.0 < ancho / 2.0:
			for lado: int in [-1, 1]:
				_caja(grupo, "Puerta%s" % ("Izquierda" if lado < 0 else "Derecha"), tamano_frontal,
					Vector3(-largo / 2.0 + 0.015, CENTRO_LUMINARIA_M, lado * z), _mat_panel_luz)
	if luminarias_por_lateral <= 0:
		return
	var tamano_lateral := Vector3(ANCHO_LUMINARIA_M, ALTO_LUMINARIA_M, 0.03)
	var tramo := largo / luminarias_por_lateral
	for lado: int in [-1, 1]:
		for i: int in luminarias_por_lateral:
			# A medio camino entre dos juntas de la chapa (cada SEPARACION_JUNTAS_M).
			var x := -largo / 2.0 + (i + 0.5) * tramo
			var juntas := maxi(1, roundi(largo / SEPARACION_JUNTAS_M))
			var paso := largo / juntas
			x = -largo / 2.0 + (floorf((x + largo / 2.0) / paso) + 0.5) * paso
			_caja(grupo, "Lateral%s_%d" % ["Izquierda" if lado < 0 else "Derecha", i], tamano_lateral,
				Vector3(x, CENTRO_LUMINARIA_M, lado * (ancho / 2.0 - 0.015)), _mat_panel_luz)
