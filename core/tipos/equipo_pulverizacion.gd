class_name EquipoPulverizacion
extends RefCounted
## Lo que el alumno regula en la pistola y decide cuánta pintura sale y cómo se
## reparte: boquilla, pomo de caudal, pomo de abanico y presión de aire.
##
## Es solo un puñado de datos. Lo rellena quien conozca el equipo (GestorSesion, con las
## señales de gun/; evaluation/, con la telemetría de la práctica) y lo lee
## VelocidadCorrecta para calcular la velocidad de pasada correcta con ese equipo.

## Boquilla montada (mm). 0 = la de serie de la ficha de la pistola.
var boquilla_mm: float = 0.0
## Pomo de caudal: fracción del caudal máximo de la ficha (0–1).
var regulacion_caudal: float = 1.0
## Pomo de abanico: fracción de la anchura de abanico de la ficha (0–1).
var regulacion_abanico: float = 1.0
## Presión de aire (bar). 0 = la de data/ajustes_pintura/ (con la que empieza la práctica).
var presion_bar: float = 0.0


func copiar() -> EquipoPulverizacion:
	var c := EquipoPulverizacion.new()
	c.boquilla_mm = boquilla_mm
	c.regulacion_caudal = regulacion_caudal
	c.regulacion_abanico = regulacion_abanico
	c.presion_bar = presion_bar
	return c


## Texto corto con los cuatro valores (sirve para saber si el equipo ha cambiado).
func clave() -> String:
	return "%.2f|%.3f|%.3f|%.2f" % [boquilla_mm, regulacion_caudal, regulacion_abanico, presion_bar]


## El equipo con el que se pintó, a partir de la telemetría: la media de los pomos mientras
## salía pintura. La boquilla y la presión no viajan en la telemetría: se dan aparte
## (0 = las de siempre). Una muestra sin pomos (datos fabricados) cuenta como pomo a fondo.
static func de_telemetria(muestras: Array[TelemetriaPistola], pistola: FichaPistola,
		boquilla_mm_: float = 0.0, presion_bar_: float = 0.0) -> EquipoPulverizacion:
	var equipo := EquipoPulverizacion.new()
	equipo.boquilla_mm = boquilla_mm_
	equipo.presion_bar = presion_bar_
	var suma_caudal := 0.0
	var suma_abanico := 0.0
	var n := 0
	for m in muestras:
		if not m.gatillo_pulsado:
			continue
		var caudal := m.regulacion_caudal
		var abanico := m.regulacion_abanico
		if abanico <= 0.0 and pistola != null and pistola.anchura_abanico_m > 0.0 and m.anchura_abanico_m > 0.0:
			abanico = m.anchura_abanico_m / pistola.anchura_abanico_m
		suma_caudal += clampf(caudal, 0.0, 1.0) if caudal > 0.0 else 1.0
		suma_abanico += clampf(abanico, 0.0, 1.0) if abanico > 0.0 else 1.0
		n += 1
	if n > 0:
		equipo.regulacion_caudal = suma_caudal / n
		equipo.regulacion_abanico = suma_abanico / n
	return equipo
