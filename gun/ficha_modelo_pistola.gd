class_name FichaModeloPistola
extends Resource
## Datos del modelo 3D de la pistola (assets/pistola/): escala, punto de agarre, punta de la
## boquilla y presupuesto de triángulos. Valores en res://data/modelo_pistola/por_defecto.tres.
##
## Los usa tools/blender/convertir_pistola.py (con Blender) para generar los .glb a partir del STL
## de origen, y los tests (tests/test_modelo_pistola.gd) para comprobar que el .glb y la escena
## cuadran con estos valores. En el juego, el modelo ya viene escalado y centrado en el agarre dentro del .glb.
## Cómo cambiarlos: gun/README.md, «Cambiar el modelo de la pistola».

const RUTA_POR_DEFECTO := "res://data/modelo_pistola/por_defecto.tres"

@export_group("Origen")
## STL de origen (sin unidad conocida, por eso hace falta el factor de escala).
@export_file("*.stl") var ruta_stl: String = ""
## Versiones del .glb que genera la herramienta: PC (calidad alta) y Pico (standalone).
## Cuál se usa lo decide el preset de calidad (PresetCalidad.ruta_modelo_pistola).
@export_file("*.glb") var ruta_glb_pc: String = ""
@export_file("*.glb") var ruta_glb_pico: String = ""

@export_group("Escala y agarre")
## Metros por unidad del STL para el cuerpo. Para corregir el tamaño: medir una pistola real y ajustar.
@export var factor_escala_m_por_unidad: float = 0.03
## La taza del modelo es desproporcionada: se escala aparte, respecto al cuerpo (1 = igual).
@export var taza_escala_relativa: float = 1.0
## El racor de aire (Z del STL por debajo de racor_hasta_z_stl) y el mango (hasta
## mango_hasta_z_stl) se acortan en vertical con estos factores (1 = sin cambio).
@export var racor_hasta_z_stl: float = 0.0
@export var compresion_racor: float = 1.0
@export var mango_hasta_z_stl: float = 0.0
@export var compresion_mango: float = 1.0
## Punto del STL (sus unidades y sus ejes: Z arriba, boquilla hacia −Y) donde la mano agarra
## el mango. Pasa a ser el origen del .glb.
@export var agarre_stl: Vector3 = Vector3.ZERO

@export_group("Boquilla")
## Si es false, la herramienta busca la punta de la boquilla en la malla (el punto más
## adelantado) y escribe aquí su posición. Si es true, respeta la que haya escrita.
@export var punta_manual: bool = false
## Punta de la boquilla respecto al agarre, en metros y en los ejes de la pistola
## (−Z delante, +Y arriba). La herramienta la copia al marcador PuntaBoquilla de pistola.tscn.
@export var punta_boquilla_m: Vector3 = Vector3.ZERO

@export_group("Malla")
## Máximo de triángulos de cada versión. La herramienta decima hasta quedar por debajo.
@export var triangulos_max_pc: int = 50000
@export var triangulos_max_pico: int = 10000
## Lado (px) de las texturas horneadas desde el STL completo (mapa de normales y oclusión).
@export var textura_px_pc: int = 2048
@export var textura_px_pico: int = 1024
## Entre caras con menos de este ángulo (grados) las normales se suavizan (sin facetas).
@export var angulo_suavizado_grados: float = 35.0

@export_group("Taza")
## Plano (en el STL) que separa la taza del cuerpo: lo que queda del lado hacia el que
## apunta la normal es la taza y recibe otro material.
@export var taza_plano_punto_stl: Vector3 = Vector3.ZERO
@export var taza_plano_normal_stl: Vector3 = Vector3.UP


## Carga la ficha por defecto.
static func por_defecto() -> FichaModeloPistola:
	return load(RUTA_POR_DEFECTO) as FichaModeloPistola
