class_name FormatoEs
extends RefCounted
## Números en formato español para los textos del alumno y el CSV: coma decimal.


## 0.153 con 2 decimales -> "0,15".
static func num(valor: float, decimales: int = 1) -> String:
	var texto: String = ("%." + str(maxi(decimales, 0)) + "f") % valor
	if texto.begins_with("-") and texto.trim_prefix("-").replace("0", "").replace(".", "").is_empty():
		texto = texto.trim_prefix("-")
	return texto.replace(".", ",")


## Metros a centímetros sin decimales si es entero: 0.11 -> "11 cm".
static func cm(metros: float) -> String:
	return "%s cm" % num(metros * 100.0, 0)


static func m_s(valor: float) -> String:
	return "%s m/s" % num(valor, 2)


static func um(valor: float) -> String:
	return "%s µm" % num(valor, 0)


static func pct(valor: float) -> String:
	return "%s %%" % num(valor, 0)


static func grados(valor: float) -> String:
	return "%s°" % num(valor, 0)


static func segundos(valor: float) -> String:
	return "%s s" % num(valor, 1)
