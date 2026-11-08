class_name CatalogoPiezas
extends RefCounted
## Construye la pieza que describe una FichaPieza.
##
## - origen "procedural": usa el script res://pieces/generadores/generador_<generador>.gd,
##   que tiene un método generar(ficha) -> PiezaGenerada.
## - origen "modelo": carga el .glb o .tscn de ruta_modelo y usa su primera malla.
##
## Añadir una pieza = añadir una ficha en data/piezas/ (con un generador que ya
## exista o con un modelo). Solo una forma nueva de pieza necesita un generador nuevo.

const CARPETA_GENERADORES := "res://pieces/generadores"


## Ruta del script de un generador.
static func ruta_generador(nombre: String) -> String:
	return "%s/generador_%s.gd" % [CARPETA_GENERADORES, nombre]


static func existe_generador(nombre: String) -> bool:
	return not nombre.is_empty() and ResourceLoader.exists(ruta_generador(nombre))


## Genera la malla y los datos de una pieza procedural (null si no se puede).
static func generar(ficha: FichaPieza) -> PiezaGenerada:
	return generar_con(generador_de(ficha), ficha)


## El generador de una ficha procedural (null si no hay). En el hilo principal: cargar
## el script de un generador en otro hilo dejaba un objeto sin liberar al cerrar.
static func generador_de(ficha: FichaPieza) -> RefCounted:
	if ficha == null:
		push_error("CatalogoPiezas: ficha nula.")
		return null
	if ficha.origen != "procedural":
		push_error("CatalogoPiezas: la pieza '%s' no es procedural." % ficha.id)
		return null
	if not existe_generador(ficha.generador):
		push_error("CatalogoPiezas: no existe el generador '%s' (%s)." % [ficha.generador, ruta_generador(ficha.generador)])
		return null
	var script: GDScript = load(ruta_generador(ficha.generador))
	return script.new()


## Genera la pieza con un generador ya creado (generador_de). Solo crea datos y recursos
## (mallas, materiales): se puede llamar desde otro hilo.
static func generar_con(generador: RefCounted, ficha: FichaPieza) -> PiezaGenerada:
	if generador == null:
		return null
	return generador.call("generar", ficha) as PiezaGenerada


## Crea el nodo de la pieza listo para colocar en el caballete (null si falla).
static func crear(ficha: FichaPieza) -> PiezaMontada:
	if ficha == null:
		push_error("CatalogoPiezas: ficha nula.")
		return null
	if ficha.origen == "modelo":
		return _crear_desde_modelo(ficha)
	return montar(ficha, generar(ficha))


## El nodo de la pieza a partir de lo que ha dado su generador (generar(), que puede
## hacerse en otro hilo: solo crea datos y mallas). null si generada es null.
static func montar(ficha: FichaPieza, generada: PiezaGenerada) -> PiezaMontada:
	if generada == null:
		return null
	var pieza := PiezaMontada.new()
	pieza.configurar(ficha, generada.malla, generada.metros_por_unidad_uv, generada.anclaje_m, generada)
	return pieza


static func _crear_desde_modelo(ficha: FichaPieza) -> PiezaMontada:
	if not ResourceLoader.exists(ficha.ruta_modelo):
		push_error("CatalogoPiezas: no existe el modelo '%s'." % ficha.ruta_modelo)
		return null
	var escena := load(ficha.ruta_modelo) as PackedScene
	if escena == null:
		push_error("CatalogoPiezas: '%s' no es una escena." % ficha.ruta_modelo)
		return null
	var raiz := escena.instantiate()
	var origen := _primera_malla(raiz)
	if origen == null:
		raiz.free()
		push_error("CatalogoPiezas: '%s' no contiene ninguna malla." % ficha.ruta_modelo)
		return null
	var malla := origen.mesh as ArrayMesh
	raiz.free()
	if malla == null:
		push_error("CatalogoPiezas: la malla de '%s' no es un ArrayMesh." % ficha.ruta_modelo)
		return null
	var caja := malla.get_aabb()
	# El caballete sujeta los modelos por el centro de su cara trasera.
	var anclaje := Vector3(caja.get_center().x, caja.get_center().y, caja.position.z)
	var metros_uv := float(ficha.parametros_generador.get("lado_uv_m", 0.0))
	var pieza := PiezaMontada.new()
	pieza.configurar(ficha, malla, metros_uv, anclaje)
	return pieza


static func _primera_malla(nodo: Node) -> MeshInstance3D:
	if nodo is MeshInstance3D:
		return nodo
	for hijo in nodo.get_children():
		var encontrada := _primera_malla(hijo)
		if encontrada != null:
			return encontrada
	return null
