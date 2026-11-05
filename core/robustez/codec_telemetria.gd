class_name CodecTelemetria
extends RefCounted
## Telemetría de la pistola en un array de números (29 por muestra), para
## guardarla en disco deprisa y en poco espacio (guardado automático del intento:
## ~10 KB por segundo a 90 muestras/s) y para volver a reproducirla.
##
## Orden de los 29 números de cada muestra: tiempo_s, posición (3), dirección (3),
## velocidad (3), apertura del gatillo, gatillo pulsado (0/1), caudal, apunta a la
## pieza (0/1), distancia, ángulo, punto de impacto (3), normal (3), eje del
## abanico (3), anchura y alto del abanico, regulación de caudal y de abanico.
## Si TelemetriaPistola gana campos, se añaden al final y se sube VERSION.

const VERSION := 1
const FLOATS_POR_MUESTRA := 29


## Añade una muestra al final de "destino".
static func anadir(destino: PackedFloat32Array, m: TelemetriaPistola) -> void:
	destino.append(m.tiempo_s)
	_vector(destino, m.posicion_boquilla_m)
	_vector(destino, m.direccion)
	_vector(destino, m.velocidad_m_s)
	destino.append(m.apertura_gatillo)
	destino.append(1.0 if m.gatillo_pulsado else 0.0)
	destino.append(m.caudal_ml_min)
	destino.append(1.0 if m.apunta_a_pieza else 0.0)
	destino.append(m.distancia_superficie_m)
	destino.append(m.angulo_normal_grados)
	_vector(destino, m.punto_impacto_m)
	_vector(destino, m.normal_superficie)
	_vector(destino, m.eje_abanico)
	destino.append(m.anchura_abanico_m)
	destino.append(m.alto_abanico_m)
	destino.append(m.regulacion_caudal)
	destino.append(m.regulacion_abanico)


## Número de muestras completas que hay en "datos".
static func cuantas(datos: PackedFloat32Array) -> int:
	@warning_ignore("integer_division")
	return datos.size() / FLOATS_POR_MUESTRA


## Muestra número i (0 = la primera). null si no existe.
static func muestra(datos: PackedFloat32Array, i: int) -> TelemetriaPistola:
	if i < 0 or i >= cuantas(datos):
		return null
	var b := i * FLOATS_POR_MUESTRA
	var m := TelemetriaPistola.new()
	m.tiempo_s = datos[b]
	m.posicion_boquilla_m = Vector3(datos[b + 1], datos[b + 2], datos[b + 3])
	m.direccion = Vector3(datos[b + 4], datos[b + 5], datos[b + 6])
	m.velocidad_m_s = Vector3(datos[b + 7], datos[b + 8], datos[b + 9])
	m.apertura_gatillo = datos[b + 10]
	m.gatillo_pulsado = datos[b + 11] > 0.5
	m.caudal_ml_min = datos[b + 12]
	m.apunta_a_pieza = datos[b + 13] > 0.5
	m.distancia_superficie_m = datos[b + 14]
	m.angulo_normal_grados = datos[b + 15]
	m.punto_impacto_m = Vector3(datos[b + 16], datos[b + 17], datos[b + 18])
	m.normal_superficie = Vector3(datos[b + 19], datos[b + 20], datos[b + 21])
	m.eje_abanico = Vector3(datos[b + 22], datos[b + 23], datos[b + 24])
	m.anchura_abanico_m = datos[b + 25]
	m.alto_abanico_m = datos[b + 26]
	m.regulacion_caudal = datos[b + 27]
	m.regulacion_abanico = datos[b + 28]
	return m


static func _vector(destino: PackedFloat32Array, v: Vector3) -> void:
	destino.append(v.x)
	destino.append(v.y)
	destino.append(v.z)
