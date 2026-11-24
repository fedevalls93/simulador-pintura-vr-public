class_name FichaVasoMedidor
extends Resource
## Un vaso medidor de la mesa de preparación (rutina/): uno por proporción pintura : endurecedor de las fichas de producto (2 : 1, 3 : 1,
## 4 : 1, 5 : 1) y uno graduado en ml para los productos sin endurecedor. Valores en res://data/rutina/vasos/ (uno por vaso, todos
## «PENDIENTE VALIDAR (Fede)»). Solo datos y cuentas sobre ellos (sin nodos): se prueban en headless.
##
## Cómo se usa un vaso de proporción (el dibujo de Fede, docs/docente/rutina-preparacion.md):
##   - cada escalón es una TANDA de tamaño creciente (1, 2, 3…): la tanda n lleva n × ml_por_tanda de pintura;
##   - columna IZQUIERDA: hasta su línea se echa la PINTURA de la tanda;
##   - columna DERECHA (el escalón desplazado): hasta su línea sube el nivel al añadir el ENDURECEDOR (pintura ÷ relacion_pintura ×
##     relacion_endurecedor);
##   - la regla de DILUYENTE de esa tanda (una por tanda) empieza en su línea de endurecedor y sube: la marca del p % está a
##     (pintura + endurecedor) × (1 + p ÷ 100). El diluyente se echa al final.
## Las alturas de las líneas NO están aquí: salen de la forma del vaso (VasoMezcla.altura_de_ml), así que cada línea está donde cae de verdad
## su volumen.

const CARPETA := "rutina/vasos"

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Proporción pintura : endurecedor del vaso (2 y 1 en el 2 : 1). Con relacion_endurecedor = 0 es el vaso GRADUADO en ml (los productos sin
## endurecedor): sin tandas ni reglas, solo la escala de ml.
@export var relacion_pintura: float = 0.0
@export var relacion_endurecedor: float = 0.0
## ml de pintura de una unidad de tanda (la tanda n lleva n veces esto).
@export var ml_por_tanda: float = 0.0
## La regla de diluyente de cada tanda, de la 1 a la última: los % de sus marcas, de abajo arriba. Una lista por tanda (el número de listas es el
## número de tandas del vaso).
@export var reglas_diluyente_pct: Array = []

@export_group("Vaso graduado (sin endurecedor)")
## Una marca cada marca_ml, con número cada numero_cada_ml, hasta escala_max_ml.
@export var marca_ml: float = 0.0
@export var numero_cada_ml: float = 0.0
@export var escala_max_ml: float = 0.0

@export_group("Forma (m) y capacidad (ml)")
## Tronco de cono: radio interior del fondo y de la boca y alto. Lo que pasa de la capacidad se derrama.
@export var radio_fondo_m: float = 0.0
@export var radio_boca_m: float = 0.0
@export var alto_m: float = 0.0
@export var capacidad_ml: float = 0.0

@export_group("Lectura del nivel")
## Cuánto puede apartarse el nivel de la línea que toca para darlo por bueno: un % del volumen de la línea, y nunca menos de unos ml (las líneas
## de las tandas pequeñas están muy juntas).
@export var tolerancia_pct: float = 0.0
@export var tolerancia_minima_ml: float = 0.0

@export_group("Rótulos impresos")
## La proporción («2:1») o «ml» en el graduado, y el nombre de cada columna.
@export var rotulo_relacion: String = ""
@export var rotulo_pintura: String = ""
@export var rotulo_endurecedor: String = ""
@export var rotulo_diluyente: String = ""


## Carga todos los vasos de data/rutina/vasos/.
static func todos() -> Array[FichaVasoMedidor]:
	var lista: Array[FichaVasoMedidor] = []
	for id_ in Fichas.listar(CARPETA):
		var vaso := Fichas.ficha(CARPETA, id_) as FichaVasoMedidor
		if vaso != null:
			lista.append(vaso)
	return lista


## El vaso que pide la ficha del producto: el de su proporción mezcla_base : mezcla_endurecedor, o el graduado si no lleva endurecedor.
## {"vaso": FichaVasoMedidor o null, "error": texto}. Sin proporción en la ficha, o sin vaso para ella, falla con un error claro (nunca un vaso por
## defecto).
static func para_producto(producto: FichaProducto, vasos: Array[FichaVasoMedidor] = []) -> Dictionary:
	if producto == null:
		return {"vaso": null, "error": "No hay producto: no se puede elegir el vaso medidor."}
	if producto.mezcla_base <= 0.0:
		return {"vaso": null, "error": "La ficha del producto «%s» no tiene proporción de mezcla (mezcla_base = 0): no se sabe qué vaso medidor usar." % producto.id}
	var lista := vasos if not vasos.is_empty() else todos()
	for vaso in lista:
		if vaso.sirve_para(producto):
			return {"vaso": vaso, "error": ""}
	if producto.mezcla_endurecedor <= 0.0:
		return {"vaso": null, "error": "No hay vaso graduado en data/rutina/vasos/ para el producto «%s» (sin endurecedor)." % producto.id}
	return {"vaso": null, "error": "No hay vaso medidor %s : %s en data/rutina/vasos/ para el producto «%s»." % [
			_num(producto.mezcla_base), _num(producto.mezcla_endurecedor), producto.id]}


## true si este vaso mide la proporción de ese producto (el graduado, los que no llevan endurecedor).
func sirve_para(producto: FichaProducto) -> bool:
	if producto == null or producto.mezcla_base <= 0.0:
		return false
	if producto.mezcla_endurecedor <= 0.0 or graduado():
		return producto.mezcla_endurecedor <= 0.0 and graduado()
	return absf(producto.mezcla_base / producto.mezcla_endurecedor - relacion_pintura / relacion_endurecedor) < 0.01


## true si es el vaso graduado en ml (sin endurecedor).
func graduado() -> bool:
	return relacion_endurecedor <= 0.0


## Cuántas tandas tiene (0 en el graduado).
func tandas() -> int:
	return 0 if graduado() else reglas_diluyente_pct.size()


## ml de pintura de la tanda t (1, 2…): hasta su línea de la columna izquierda.
func pintura_ml(t: int) -> float:
	return t * ml_por_tanda


## ml de endurecedor de la tanda t: la pintura ÷ relacion_pintura × relacion_endurecedor.
func endurecedor_ml(t: int) -> float:
	return pintura_ml(t) / relacion_pintura * relacion_endurecedor if relacion_pintura > 0.0 else 0.0


## Volumen (ml) de la línea de la columna derecha de la tanda t: pintura + endurecedor.
func linea_endurecedor_ml(t: int) -> float:
	return pintura_ml(t) + endurecedor_ml(t)


## Los % de la regla de diluyente de la tanda t, de abajo arriba.
func porcentajes(t: int) -> PackedFloat32Array:
	if t < 1 or t > reglas_diluyente_pct.size():
		return PackedFloat32Array()
	return PackedFloat32Array(reglas_diluyente_pct[t - 1])


## ml de diluyente del p % en la tanda t (sobre pintura + endurecedor).
func diluyente_ml(t: int, pct: float) -> float:
	return linea_endurecedor_ml(t) * pct / 100.0


## Volumen (ml) de la marca del p % de la regla de la tanda t: hasta ahí sube el nivel con el diluyente.
func marca_diluyente_ml(t: int, pct: float) -> float:
	return linea_endurecedor_ml(t) + diluyente_ml(t, pct)


## Volumen (ml) de la marca más alta que tiene el vaso impresa.
func marca_mas_alta_ml() -> float:
	if graduado():
		return escala_max_ml
	var mayor := 0.0
	for t in range(1, tandas() + 1):
		var p := porcentajes(t)
		mayor = maxf(mayor, marca_diluyente_ml(t, p[p.size() - 1]) if not p.is_empty() else linea_endurecedor_ml(t))
	return mayor


## Las marcas de ml del vaso graduado, de abajo arriba: [{"ml", "numero": bool}].
func marcas_ml() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if marca_ml <= 0.0:
		return lista
	var ml := marca_ml
	while ml <= escala_max_ml + 0.001:
		lista.append({"ml": ml, "numero": numero_cada_ml > 0.0 and absf(fposmod(ml + 0.001, numero_cada_ml)) < 0.01})
		ml += marca_ml
	return lista


## Lo que puede apartarse el nivel (ml) de una línea de `volumen_ml` para darlo por bueno.
func tolerancia_ml(volumen_ml: float) -> float:
	return maxf(volumen_ml * tolerancia_pct / 100.0, tolerancia_minima_ml)


## La forma del vaso para VasoMezcla: puntos (altura m, radio m) de abajo arriba.
func perfil() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, radio_fondo_m), Vector2(alto_m, radio_boca_m)])


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Vaso medidor sin id.")
	if radio_fondo_m <= 0.0 or radio_boca_m < radio_fondo_m or alto_m <= 0.0:
		errores.append("Vaso «%s»: radio del fondo mayor que 0, boca no menor que el fondo y alto mayor que 0." % id)
	elif capacidad_ml <= 0.0 or capacidad_ml > ConfiguracionRutina.volumen_tronco_cono_ml(radio_fondo_m, radio_boca_m, alto_m) + 1.0:
		errores.append("Vaso «%s»: la capacidad debe ser mayor que 0 y caber en su forma." % id)
	if tolerancia_pct < 0.0 or tolerancia_minima_ml < 0.0:
		errores.append("Vaso «%s»: las tolerancias de lectura no pueden ser negativas." % id)
	if rotulo_relacion.strip_edges().is_empty() or rotulo_pintura.strip_edges().is_empty():
		errores.append("Vaso «%s»: faltan los rótulos de la proporción y de la pintura." % id)
	if graduado():
		if marca_ml <= 0.0 or numero_cada_ml < marca_ml or escala_max_ml <= marca_ml:
			errores.append("Vaso graduado «%s»: marcas mayores que 0, número cada tantas marcas y escala por encima de la primera marca." % id)
		if not reglas_diluyente_pct.is_empty():
			errores.append("Vaso graduado «%s»: no lleva tandas ni reglas de diluyente." % id)
	else:
		if relacion_pintura <= 0.0 or ml_por_tanda <= 0.0:
			errores.append("Vaso «%s»: proporción y ml por tanda mayores que 0." % id)
		if reglas_diluyente_pct.is_empty():
			errores.append("Vaso «%s»: necesita al menos una tanda (una regla de diluyente por tanda)." % id)
		if rotulo_endurecedor.strip_edges().is_empty() or rotulo_diluyente.strip_edges().is_empty():
			errores.append("Vaso «%s»: faltan los rótulos del endurecedor y del diluyente." % id)
		for k in reglas_diluyente_pct.size():
			var regla: Variant = reglas_diluyente_pct[k]
			if not (regla is PackedFloat32Array) or (regla as PackedFloat32Array).is_empty():
				errores.append("Vaso «%s»: la regla de la tanda %d debe ser una lista de %% (PackedFloat32Array) no vacía." % [id, k + 1])
				continue
			var anterior := 0.0
			for p in (regla as PackedFloat32Array):
				if p <= anterior or p > 100.0:
					errores.append("Vaso «%s»: los %% de la regla de la tanda %d deben ir de menor a mayor, entre 0 y 100." % [id, k + 1])
					break
				anterior = p
	if errores.is_empty() and marca_mas_alta_ml() > capacidad_ml:
		errores.append("Vaso «%s»: la marca más alta (%s ml) no cabe en el vaso (%s ml)." % [id, _num(marca_mas_alta_ml()), _num(capacidad_ml)])
	return errores


static func _num(valor: float) -> String:
	return String.num(valor, 1).trim_suffix(".0").replace(".", ",")
