class_name FichaProducto
extends Resource
## Ficha técnica de un producto de pintura (imprimación, acabado…).
##
## Aquí solo se define la forma de los datos. Los valores reales viven en
## res://data/productos/<id>.tres y se cargan con Fichas.producto(id).

## Identificador único; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre legible para menús e informes.
@export var nombre: String = ""
## Tipo de capa.
@export_enum("imprimacion", "acabado") var tipo: String = "imprimacion"
## Color de la película (para el render).
@export var color: Color = Color.WHITE
## Sólidos en volumen (%): parte de la película húmeda que queda al secar.
@export_range(0.0, 100.0, 0.1, "suffix:%") var solidos_volumen_pct: float = 0.0
## Espesor de película seca objetivo (µm).
@export var espesor_seco_objetivo_um: float = 0.0
## Tolerancia: espesor seco mínimo aceptable (µm).
@export var espesor_seco_min_um: float = 0.0
## Tolerancia: espesor seco máximo aceptable (µm).
@export var espesor_seco_max_um: float = 0.0

@export_group("Equipo (lo que pide la hoja técnica del producto)")
## Boquillas adecuadas para este producto (mm). Con otra, el producto descuelga antes
## (paint/: AjustesPintura.factor_descuelgue_boquilla_inadecuada). Vacío = cualquiera.
@export var boquillas_adecuadas_mm: PackedFloat32Array = PackedFloat32Array()
## Presión de aire en la entrada de la pistola (bar): rango de la hoja técnica y la
## recomendada. Por debajo, mala atomización (piel de naranja, más húmedo); por encima,
## pulverizado seco y más rebote. 0 = la de data/ajustes_pintura/.
@export var presion_minima_bar: float = 0.0
@export var presion_maxima_bar: float = 0.0
@export var presion_recomendada_bar: float = 0.0

@export_group("Coste y medio ambiente (resumen de ahorro)")
## Precio de la mezcla lista para aplicar (€/l).
@export var precio_eur_litro: float = 0.0
## Compuestos orgánicos volátiles de la mezcla lista para aplicar (g/l).
@export var cov_g_l: float = 0.0


## true si la boquilla (mm) es una de las de la hoja técnica (o si no pide ninguna).
func boquilla_adecuada(diametro_mm: float) -> bool:
	if boquillas_adecuadas_mm.is_empty():
		return true
	for d in boquillas_adecuadas_mm:
		if absf(d - diametro_mm) < 0.05:
			return true
	return false


## "1,3–1,5 mm" (o "1,3 mm"); vacío si no pide ninguna.
func texto_boquillas() -> String:
	if boquillas_adecuadas_mm.is_empty():
		return ""
	var minimo := boquillas_adecuadas_mm[0]
	var maximo := boquillas_adecuadas_mm[0]
	for d in boquillas_adecuadas_mm:
		minimo = minf(minimo, d)
		maximo = maxf(maximo, d)
	if is_equal_approx(minimo, maximo):
		return "%s mm" % String.num(minimo, 1).replace(".", ",")
	return "%s–%s mm" % [String.num(minimo, 1).replace(".", ","), String.num(maximo, 1).replace(".", ",")]


## true si la presión (bar) está dentro del rango del producto (o si no tiene rango).
func presion_en_rango(presion_bar: float) -> bool:
	if presion_minima_bar <= 0.0 or presion_maxima_bar <= 0.0:
		return true
	return presion_bar >= presion_minima_bar - 0.001 and presion_bar <= presion_maxima_bar + 0.001


## Convierte espesor seco a húmedo (µm) según los sólidos en volumen.
func seco_a_humedo_um(seco_um: float) -> float:
	if solidos_volumen_pct <= 0.0:
		return 0.0
	return seco_um * 100.0 / solidos_volumen_pct


## Convierte espesor húmedo a seco (µm) según los sólidos en volumen.
func humedo_a_seco_um(humedo_um: float) -> float:
	return humedo_um * solidos_volumen_pct / 100.0


## Espesor húmedo objetivo (µm).
func espesor_humedo_objetivo_um() -> float:
	return seco_a_humedo_um(espesor_seco_objetivo_um)


## Lista de problemas de coherencia (vacía si la ficha es correcta).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if solidos_volumen_pct <= 0.0 or solidos_volumen_pct > 100.0:
		errores.append("Los sólidos en volumen deben estar entre 0 y 100 %.")
	if espesor_seco_min_um <= 0.0:
		errores.append("El espesor seco mínimo debe ser mayor que 0.")
	if not (espesor_seco_min_um <= espesor_seco_objetivo_um and espesor_seco_objetivo_um <= espesor_seco_max_um):
		errores.append("Debe cumplirse mínimo ≤ objetivo ≤ máximo de espesor seco.")
	for d in boquillas_adecuadas_mm:
		if d <= 0.0:
			errores.append("Las boquillas adecuadas deben ser mayores que 0 mm.")
			break
	if presion_recomendada_bar > 0.0 and not (0.0 < presion_minima_bar and presion_minima_bar <= presion_recomendada_bar
			and presion_recomendada_bar <= presion_maxima_bar):
		errores.append("Presión: debe cumplirse 0 < mínima ≤ recomendada ≤ máxima.")
	if precio_eur_litro < 0.0 or cov_g_l < 0.0:
		errores.append("El precio y los COV no pueden ser negativos.")
	return errores
