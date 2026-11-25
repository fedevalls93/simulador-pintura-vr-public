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

@export_group("Aplicación (hoja técnica)")
## Manos con las que se llega al espesor objetivo (hoja técnica). El espesor de cada mano
## normal es el objetivo entre las manos; el umbral de descuelgue es por mano.
@export var manos_recomendadas: int = 1
## Oreo (s): lo que hay que esperar entre manos para que se evapore el disolvente de la
## anterior (hoja técnica, «flash-off»). La película húmeda pasa a seca (húmedo × sólidos)
## con este tiempo: al acabarlo queda fluida AjustesPintura.fraccion_fluida_tras_espera de
## lo aplicado. Decide el descuelgue (película fluida) y el aspecto húmedo; la nota usa el
## seco final.
@export var tiempo_oreo_s: float = 0.0
## Ventana de repintado (s): cuánto hay que dejar secar antes de pintar encima otra capa
## (otro producto o el mismo en un sistema de pintado). Mínimo: antes, el disolvente queda
## atrapado (levantado); máximo: después, la capa de encima no agarra sin lijar. 0 = la hoja
## técnica no da máximo (solo se mira el mínimo). Mínimo 0 = el oreo entre manos. Entre manos
## del mismo producto la ventana va de tiempo_oreo_s al mismo máximo. Ver VentanaRepintado (core/).
@export var tiempo_repintado_min_s: float = 0.0
@export var tiempo_repintado_max_s: float = 0.0
## Viscosidad de pulverización en copa Ford 4 (s). Menos viscoso = descuelga antes
## (AjustesPintura.viscosidad_referencia_ford4_s y exponente_viscosidad_descuelgue).
@export var viscosidad_ford4_s: float = 0.0

@export_group("Mezcla y viscosidad (rutina de preparación, fase 3d)")
## Relación de mezcla en volumen: base : endurecedor (p. ej. 3 : 1). Sin endurecedor (la base bicapa solo lleva
## diluyente): mezcla_endurecedor = 0.
@export var mezcla_base: float = 0.0
@export var mezcla_endurecedor: float = 0.0
## Diluyente en % sobre base + endurecedor: el recomendado (con él, a 20 °C, sale la viscosidad de la ficha) y el
## rango que da la hoja técnica.
@export var diluyente_recomendado_pct: float = 0.0
@export var diluyente_min_pct: float = 0.0
@export var diluyente_max_pct: float = 0.0
## Cuánto se puede apartar el endurecedor de la relación de la ficha sin que se avise (± %).
@export var tolerancia_endurecedor_pct: float = 0.0
## Vida útil de la mezcla (pot life, s): pasado este tiempo desde que se mezcla, no se puede reutilizar para «Repetir con la misma mezcla» (el
## tiempo sigue contando entre intentos). 0 = la ficha no da el dato: no caduca.
@export var vida_util_mezcla_s: float = 0.0
## Rango de viscosidad de pulverización en copa Ford 4 (s). Con una mezcla fuera de él, descuelga antes (por debajo)
## o sale piel de naranja (por encima). 0 = la ficha no da el rango.
@export var viscosidad_min_ford4_s: float = 0.0
@export var viscosidad_max_ford4_s: float = 0.0

@export_group("Poder cubriente (lo que se ve)")
## Espesor seco (µm) con el que la película tapa del todo el fondo (sustrato o capa
## anterior). Con menos, el color del producto se mezcla con el del fondo según la curva de
## AjustesPintura.forma_curva_cubricion. Es solo aspecto: la nota sale del espesor.
@export var espesor_cubricion_total_um: float = 0.0
## Cuánto tapa el color del producto con la película completa (0–1): 1 = opaco; un barniz
## transparente casi 0 (deja ver la base aunque esté bien aplicado).
@export_range(0.0, 1.0, 0.01) var opacidad_maxima: float = 1.0
## Producto que suele ir debajo en el sistema de pintado (id de data/productos/): es el
## fondo que se ve donde la película no cubre. Vacío = el sustrato (aluminio desnudo).
@export var capa_anterior_id: String = ""
## Aspecto de la película seca: "brillante" o "mate" (los valores de rugosidad y barniz de
## cada aspecto están en data/ajustes_pintura/). Vacío = el del tipo (imprimación mate,
## acabado brillante).
@export var aspecto_seco: String = ""

@export_group("Capa fina (mano de niebla o capa abierta)")
## Espesor seco objetivo y tolerancia (µm) de UNA mano fina, que se elige antes de pintar
## (CriteriosEvaluacion.tipo_mano). Más baja que una mano normal. 0 = el producto no se
## aplica en capa fina.
@export var capa_fina_objetivo_um: float = 0.0
@export var capa_fina_min_um: float = 0.0
@export var capa_fina_max_um: float = 0.0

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


## Metadato de la copia de la ficha con la que se pinta (GestorSesion.producto_de_sesion): la viscosidad de la ficha, porque
## viscosidad_ford4_s pasa a ser la de la mezcla del alumno.
const META_VISCOSIDAD_FICHA := &"viscosidad_ficha_ford4_s"


## Viscosidad de la ficha (s, Ford 4): el centro del rango. En la copia con la que se pinta (donde viscosidad_ford4_s es la
## de la mezcla del alumno), la que tenía la ficha.
func viscosidad_ficha_s() -> float:
	return float(get_meta(META_VISCOSIDAD_FICHA, viscosidad_ford4_s))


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


## Espesor de la película (µm) "segundos" después de aplicar "humedo_um": pasa del húmedo
## al seco (húmedo × sólidos) a medida que se evapora el disolvente. fraccion_tras_oreo:
## lo que queda por evaporar al acabar el oreo (AjustesPintura.fraccion_fluida_tras_espera).
func espesor_tras_um(humedo_um: float, segundos: float, fraccion_tras_oreo: float) -> float:
	var seco := humedo_a_seco_um(humedo_um)
	if tiempo_oreo_s <= 0.0 or fraccion_tras_oreo <= 0.0 or fraccion_tras_oreo >= 1.0:
		return seco
	var tau := tiempo_oreo_s / log(1.0 / fraccion_tras_oreo)
	return seco + (humedo_um - seco) * exp(-maxf(segundos, 0.0) / tau)


## Mínimo de la ventana de repintado (s): el de la ficha o, si es 0, el oreo entre manos.
func repintado_minimo_s() -> float:
	return tiempo_repintado_min_s if tiempo_repintado_min_s > 0.0 else tiempo_oreo_s


## true si el producto se puede aplicar en capa fina (tiene objetivo de capa fina).
func admite_capa_fina() -> bool:
	return capa_fina_objetivo_um > 0.0


## Opacidad (0–1) de la película con "seco_um" µm secas: cuánto tapa el fondo. Curva
## 1 − (1 − e/e_total)^forma hasta el espesor de cubrición total, por la opacidad máxima.
## Es la misma cuenta que el material de la pieza (paint/shaders/acabado_pieza.gdshader).
func opacidad(seco_um: float, forma: float) -> float:
	if espesor_cubricion_total_um <= 0.0:
		return opacidad_maxima
	var x := clampf(seco_um / espesor_cubricion_total_um, 0.0, 1.0)
	return opacidad_maxima * (1.0 - pow(1.0 - x, maxf(forma, 0.01)))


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
	if manos_recomendadas < 1:
		errores.append("Las manos recomendadas deben ser 1 o más.")
	if tiempo_oreo_s <= 0.0:
		errores.append("El tiempo de oreo debe ser mayor que 0.")
	if tiempo_repintado_min_s < 0.0 or tiempo_repintado_max_s < 0.0:
		errores.append("Los tiempos de repintado no pueden ser negativos (mínimo 0 = el oreo; máximo 0 = sin máximo).")
	elif tiempo_repintado_max_s > 0.0 and (tiempo_repintado_max_s < repintado_minimo_s() or tiempo_repintado_max_s < tiempo_oreo_s):
		errores.append("Ventana de repintado: el máximo no puede ser menor que el mínimo ni que el oreo entre manos.")
	if viscosidad_ford4_s <= 0.0:
		errores.append("La viscosidad (copa Ford 4) debe ser mayor que 0.")
	if mezcla_base < 0.0 or mezcla_endurecedor < 0.0 or tolerancia_endurecedor_pct < 0.0:
		errores.append("La relación de mezcla y la tolerancia del endurecedor no pueden ser negativas.")
	if vida_util_mezcla_s < 0.0:
		errores.append("La vida útil de la mezcla no puede ser negativa (0 = sin dato).")
	if mezcla_endurecedor > 0.0 and mezcla_base <= 0.0:
		errores.append("Con endurecedor, la base de la relación de mezcla debe ser mayor que 0.")
	if diluyente_min_pct < 0.0 or diluyente_recomendado_pct < 0.0 or diluyente_max_pct < diluyente_min_pct:
		errores.append("Diluyente: porcentajes no negativos y el máximo no menor que el mínimo.")
	if viscosidad_min_ford4_s < 0.0 or viscosidad_max_ford4_s < viscosidad_min_ford4_s:
		errores.append("Rango de viscosidad: no negativo y el máximo no menor que el mínimo.")
	if espesor_cubricion_total_um <= 0.0:
		errores.append("El espesor de cubrición total debe ser mayor que 0.")
	if not aspecto_seco in ["", "brillante", "mate"]:
		errores.append("El aspecto seco debe ser «brillante», «mate» o vacío.")
	if capa_anterior_id == id and not id.is_empty():
		errores.append("La capa anterior no puede ser el mismo producto.")
	if capa_fina_objetivo_um > 0.0:
		if not (0.0 < capa_fina_min_um and capa_fina_min_um <= capa_fina_objetivo_um
				and capa_fina_objetivo_um <= capa_fina_max_um):
			errores.append("Capa fina: debe cumplirse 0 < mínimo ≤ objetivo ≤ máximo.")
		if capa_fina_objetivo_um >= espesor_seco_objetivo_um / maxf(manos_recomendadas, 1):
			errores.append("La capa fina debe ser más fina que una mano normal.")
	return errores
