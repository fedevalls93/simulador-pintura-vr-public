class_name FichaModeloPistola
extends Resource
## Datos del modelo 3D de la pistola (assets/pistola/): rutas de los .glb, punta de la boquilla y
## presupuesto de triángulos. Valores en res://data/modelo_pistola/por_defecto.tres.
##
## Los usa tools/generar_pistola.py (Python, sin Blender) para construir los .glb, y los tests
## (tests/test_modelo_pistola.gd) para comprobar que el .glb y la escena cuadran con estos valores.
## Cómo cambiarlos: gun/README.md, «Cambiar el modelo de la pistola».

const RUTA_POR_DEFECTO := "res://data/modelo_pistola/por_defecto.tres"

@export_group("Modelos")
## Versiones del .glb que genera la herramienta: PC (calidad alta) y Pico (standalone).
## Cuál se usa lo decide el preset de calidad (PresetCalidad.ruta_modelo_pistola).
@export_file("*.glb") var ruta_glb_pc: String = ""
@export_file("*.glb") var ruta_glb_pico: String = ""

@export_group("Boquilla")
## Punta de la boquilla respecto al agarre, en metros y en los ejes de la pistola
## (−Z delante, +Y arriba). La herramienta construye la boquilla aquí; pistola.tscn
## (marcador PuntaBoquilla) debe decir lo mismo (lo comprueba el test).
@export var punta_boquilla_m: Vector3 = Vector3.ZERO

@export_group("Malla")
## Máximo de triángulos de cada versión. La herramienta falla si se pasa.
@export var triangulos_max_pc: int = 50000
@export var triangulos_max_pico: int = 10000
## Lado (px) del mapa de normales (rugosidad fina del metal) de cada versión.
@export var textura_px_pc: int = 512
@export var textura_px_pico: int = 256


## Carga la ficha por defecto.
static func por_defecto() -> FichaModeloPistola:
	return load(RUTA_POR_DEFECTO) as FichaModeloPistola
