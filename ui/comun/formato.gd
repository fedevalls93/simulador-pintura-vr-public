class_name FormatoUI
extends RefCounted
## Números y unidades como se escriben en España (coma decimal) para menús e informes.


## Número con coma decimal: decimal(7.456, 1) -> "7,5".
static func decimal(valor: float, decimales: int = 1) -> String:
	var texto := String.num(valor, decimales)
	if decimales > 0 and not "." in texto:
		texto += "." + "0".repeat(decimales)
	elif decimales > 0:
		var partes := texto.split(".")
		texto = partes[0] + "." + partes[1].rpad(decimales, "0")
	return texto.replace(".", ",")


static func micras(valor_um: float) -> String:
	return "%s µm" % decimal(valor_um, 0)


## Metros mostrados en centímetros: 0.153 -> "15,3 cm".
static func centimetros(valor_m: float, decimales: int = 1) -> String:
	return "%s cm" % decimal(valor_m * 100.0, decimales)


static func velocidad(valor_m_s: float) -> String:
	return "%s m/s" % decimal(valor_m_s, 2)


## Ventana de velocidad óptima con dos decimales: "0,24–0,40 m/s". Las velocidades buenas
## salen del equipo (VelocidadCorrecta) y un decimal las confunde (0,3 y 0,4 son el 33 % de diferencia).
static func rango_velocidad(minimo_m_s: float, maximo_m_s: float) -> String:
	return rango(minimo_m_s, maximo_m_s, 2, "m/s")


## "Velocidad buena con este equipo: 0,32 m/s" (vacío si aún no se ha calculado).
static func velocidad_buena(criterios: CriteriosEvaluacion) -> String:
	if criterios == null or criterios.velocidad_correcta_m_s <= 0.0:
		return ""
	return "Velocidad buena con este equipo: %s" % velocidad(criterios.velocidad_correcta_m_s)


static func grados(valor: float) -> String:
	return "%s°" % decimal(valor, 0)


static func porcentaje(valor_pct: float, decimales: int = 0) -> String:
	return "%s %%" % decimal(valor_pct, decimales)


static func mililitros(valor_ml: float) -> String:
	return "%s ml" % decimal(valor_ml, 1)


## Segundos como mm:ss.
static func reloj(segundos: float) -> String:
	var total := maxi(0, floori(segundos))
	return "%02d:%02d" % [floori(total / 60.0), total % 60]


## Rango "a–b unidad" con coma decimal.
static func rango(minimo: float, maximo: float, decimales: int, unidad: String) -> String:
	return "%s–%s %s" % [decimal(minimo, decimales), decimal(maximo, decimales), unidad]


## Fecha ISO (2026-11-04T10:15:30) como "04/11 10:15".
static func fecha_corta(fecha_iso: String) -> String:
	if fecha_iso.length() < 16:
		return fecha_iso
	return "%s/%s %s" % [fecha_iso.substr(8, 2), fecha_iso.substr(5, 2), fecha_iso.substr(11, 5)]
