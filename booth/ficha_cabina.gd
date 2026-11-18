class_name FichaCabina
extends Resource
## Datos de la cabina modelada en Blender (assets/cabina/): medidas, distribución, luz y
## presupuesto. Valores en res://data/cabina/por_defecto.tres.
##
## Los usa tools/blender/crear_cabina.py (con Blender) para modelar la cabina, hornear su luz y
## exportar los .glb, y en el juego CabinaModelada (booth/cabina_modelada.gd) para la caja interior
## y el brillo de las luminarias. Los tests (tests/test_cabina.gd) comprueban que los .glb cumplen.
## Cómo cambiarlos y volver a generar: booth/README.md, «Cambiar la cabina».
##
## Ejes de Godot: X = largo (la puerta doble en x negativa), Y = alto, Z = ancho. Suelo en y = 0 y
## centro de la planta en el origen. Unidades: metros.

const RUTA_POR_DEFECTO := "res://data/cabina/por_defecto.tres"

@export_group("Modelos")
## Versiones del .glb que genera la herramienta: PC y Pico. Cuál se usa lo decide el preset de
## calidad (PresetCalidad.ruta_modelo_cabina).
@export_file("*.glb") var ruta_glb_pc: String = ""
@export_file("*.glb") var ruta_glb_pico: String = ""
## Panorámica 360° de la cabina vista desde la pieza (render de Cycles, equirectangular). Es lo
## que refleja el barniz cuando el preset lo pide (PresetCalidad.reflejos_panoramica).
@export_file("*.exr", "*.hdr", "*.png") var ruta_panoramica: String = ""

@export_group("Medidas")
## Medidas interiores: largo (x), alto (y), ancho (z).
@export var dimensiones_m := Vector3(7.0, 2.8, 4.0)
## Altura a la que las paredes laterales se doblan hacia dentro (chaflán del techo) y cuánto entra
## el chaflán en horizontal desde cada pared lateral.
@export var altura_chaflan_m: float = 2.2
@export var entrada_chaflan_m: float = 0.6

@export_group("Puertas")
## Puerta doble de la pared delantera (x negativa), centrada: ancho total y alto del hueco.
@export var puerta_doble_m := Vector2(2.8, 2.4)
## Puerta de personal en la pared lateral z negativa: ancho, alto y x de su centro.
@export var puerta_personal_m := Vector2(0.9, 2.05)
@export var puerta_personal_x_m: float = -2.6

@export_group("Foso")
## Foso con rejilla en el suelo, bajo la zona de la pieza: centro (x, z) y tamaño (x, z).
@export var foso_centro_m := Vector2(0.6, 0.0)
@export var foso_tamano_m := Vector2(4.8, 1.6)
## Paso de la rejilla (lado de cada hueco, m).
@export var paso_rejilla_m: float = 0.034

@export_group("Luz")
## Luminarias de cada chaflán del techo (una fila por lado), su largo y su ancho de difusor.
@export var luminarias_por_fila: int = 3
@export var largo_luminaria_m: float = 1.9
@export var ancho_luminaria_m: float = 0.34
## Potencia de la luz de cada luminaria al hornear con Cycles (W). Solo cambia el reparto: el
## brillo final del atlas se ajusta con exposicion_media_atlas.
@export var potencia_luminaria_w: float = 400.0
## Brillo medio (lineal, 0–1) al que se lleva la luz horneada. PENDIENTE VALIDAR (gafas): si la
## cabina se ve oscura o quemada, cambiar aquí y volver a generar.
@export var exposicion_media_atlas: float = 0.25
## Brillo de la superficie de las luminarias en el juego (veces el blanco). Alto a propósito: un
## barniz refleja ~4 % de lo que tiene delante. PENDIENTE VALIDAR (gafas): si deslumbran.
@export var energia_luminarias: float = 12.0

@export_group("Presupuesto")
## Máximo de triángulos y lado del atlas de luz horneada de cada versión, y máximo de materiales de
## la versión Pico (cada material es una llamada de dibujo más).
@export var triangulos_max_pc: int = 100000
@export var triangulos_max_pico: int = 25000
@export var atlas_px_pc: int = 4096
@export var atlas_px_pico: int = 2048
@export var materiales_max_pico: int = 4
## Muestras por texel al hornear con Cycles (más = menos grano, más tiempo).
@export var muestras_horneado: int = 512


## Lo que ocupa la pared lateral z negativa (la de la puerta de personal), como rectángulos (x = a lo largo de la cabina, y = altura)
## en las coordenadas de la cabina. Son las medidas de tools/blender/crear_cabina.py (ANCHO_MARCO_M, el hueco de la puerta y
## panel_mandos(): armario de 0,42 m de ancho junto a la puerta, manómetro encima y los tubos que suben hasta el chaflán). Si se cambia
## aquello, cambiar esto: el cartel y el puesto de preparación se colocan en el tramo libre que dejan.
const MARCO_PUERTA_M := 0.09
const SEPARACION_PANEL_MANDOS_M := 0.45
const ANCHO_PANEL_MANDOS_M := 0.42
const ALTO_PANEL_MANDOS_DESDE_M := 1.0


## La puerta de personal con su marco (de x a x, del suelo al dintel).
func huella_puerta_personal() -> Rect2:
	var mitad := puerta_personal_m.x * 0.5 + MARCO_PUERTA_M
	return Rect2(Vector2(puerta_personal_x_m - mitad, 0.0), Vector2(mitad * 2.0, puerta_personal_m.y + MARCO_PUERTA_M))


## El panel de mandos con su manómetro y los tubos que suben hasta el techo (hasta donde acaba la pared recta).
func huella_panel_mandos() -> Rect2:
	var centro := puerta_personal_x_m + puerta_personal_m.x * 0.5 + MARCO_PUERTA_M + SEPARACION_PANEL_MANDOS_M
	return Rect2(Vector2(centro - ANCHO_PANEL_MANDOS_M * 0.5, ALTO_PANEL_MANDOS_DESDE_M),
			Vector2(ANCHO_PANEL_MANDOS_M, altura_chaflan_m - ALTO_PANEL_MANDOS_DESDE_M))


## Caja interior (suelo a techo) en las coordenadas de la cabina.
func aabb_interior() -> AABB:
	return AABB(Vector3(-dimensiones_m.x / 2.0, 0.0, -dimensiones_m.z / 2.0), dimensiones_m)


## Centro de cada luminaria de los chaflanes (en la superficie del chaflán), en las coordenadas de
## la cabina: primero la fila de z negativa y luego la de z positiva, de x negativa a positiva.
func centros_luminarias() -> PackedVector3Array:
	var centros := PackedVector3Array()
	var y := altura_chaflan_m + (dimensiones_m.y - altura_chaflan_m) / 2.0
	var z := dimensiones_m.z / 2.0 - entrada_chaflan_m / 2.0
	var paso := dimensiones_m.x / luminarias_por_fila
	for signo: float in [-1.0, 1.0]:
		for k in luminarias_por_fila:
			centros.append(Vector3(-dimensiones_m.x / 2.0 + paso * (k + 0.5), y, signo * z))
	return centros


## Carga la ficha por defecto.
static func por_defecto() -> FichaCabina:
	return load(RUTA_POR_DEFECTO) as FichaCabina
