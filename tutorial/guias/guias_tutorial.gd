class_name GuiasTutorial
extends Node3D
## Las guías visuales en tiempo real, juntas: indicador de distancia en colores
## (GuiaTutorialDistancia), ritmo de pasada (GuiaTutorialRitmo) y línea de la
## siguiente pasada (GuiaTutorialLinea) y, en el paso «Bordes primero», el contorno por
## tramos (GuiaTutorialContorno).
##
## No decide cuándo se ven: lo decide ControladorTutorial (nunca en modo examen).
## Solo dibuja; no toca los nodos de otros módulos (la pieza la recibe para
## saber dónde dibujar la línea).

var distancia: GuiaTutorialDistancia = null
var ritmo: GuiaTutorialRitmo = null
var linea: GuiaTutorialLinea = null
var contorno: GuiaTutorialContorno = null

var _distancia_activa: bool = false
var _ritmo_activo: bool = false


func _ready() -> void:
	distancia = GuiaTutorialDistancia.new()
	distancia.name = "Distancia"
	add_child(distancia)
	linea = GuiaTutorialLinea.new()
	linea.name = "Linea"
	add_child(linea)
	ritmo = GuiaTutorialRitmo.new()
	ritmo.name = "Ritmo"
	ritmo.linea = linea
	add_child(ritmo)
	contorno = GuiaTutorialContorno.new()
	contorno.name = "Contorno"
	add_child(contorno)


## Qué guías se usan. La línea se enseña aparte con mostrar_linea().
func configurar(criterios: CriteriosEvaluacion, con_distancia: bool, con_ritmo: bool, velocidad_ritmo_m_s: float) -> void:
	distancia.criterios = criterios
	ritmo.velocidad_m_s = velocidad_ritmo_m_s
	_distancia_activa = con_distancia
	_ritmo_activo = con_ritmo
	ritmo.reiniciar()
	if not con_distancia:
		distancia.visible = false


## Apaga todas las guías.
func ocultar_todo() -> void:
	_distancia_activa = false
	_ritmo_activo = false
	distancia.visible = false
	ritmo.reiniciar()
	linea.ocultar()
	contorno.ocultar()


func mostrar_linea(pieza: Node3D, ficha: FichaPieza, y_local: float, x_desde: float, x_hasta: float) -> void:
	linea.mostrar(pieza, ficha, y_local, x_desde, x_hasta)


func ocultar_linea() -> void:
	linea.ocultar()
	ritmo.reiniciar()


## true si se está viendo alguna guía.
func alguna_visible() -> bool:
	return distancia.visible or ritmo.visible or linea.visible or contorno.visible


## Con cada muestra de telemetría de la pistola.
func actualizar(muestra: TelemetriaPistola) -> void:
	if _distancia_activa:
		distancia.actualizar(muestra)
	if _ritmo_activo:
		ritmo.actualizar(muestra)
	else:
		ritmo.visible = false
