class_name PlanificadorPasadasTutorial
extends RefCounted
## Dónde va la línea guía de la siguiente pasada, en coordenadas de la pieza.
##
## Coordenadas de la pieza (convención de pieces/): origen en el centro, X a la
## derecha, Y hacia arriba, la cara pintable mira a +Z. Las pasadas son
## horizontales y se pinta de arriba abajo.
##
## Para que dos pasadas seguidas se solapen un S %, la separación entre sus centros
## debe ser:   paso = anchura de la franja × (1 − S / 100)
## (es la misma fórmula del solape de MetricasTecnica, despejada). La anchura de la
## franja es la que midió la evaluación en la última pasada real; antes de la
## primera, la de la ficha de la pistola a la distancia óptima central.
##
## La línea se adapta a lo que hace el alumno: la siguiente va un "paso" por
## debajo de su última pasada real, no de donde debería haber ido.

## Separación entre centros de pasadas para el solape objetivo (m).
static func paso_entre_pasadas(anchura_franja_m: float, solape_pct: float) -> float:
	return maxf(anchura_franja_m, 0.0) * (1.0 - clampf(solape_pct, 0.0, 100.0) / 100.0)


## Altura de la primera pasada: el centro del abanico a "fraccion" de la anchura
## de la franja por debajo del borde superior (0 = apuntando al borde).
static func primera_altura(alto_pieza_m: float, anchura_franja_m: float, fraccion: float) -> float:
	return alto_pieza_m / 2.0 - fraccion * anchura_franja_m


## Por debajo de esta altura ya no hace falta otra pasada: la anterior llega al
## borde inferior (con medio paso de margen).
static func limite_inferior(alto_pieza_m: float, paso_m: float) -> float:
	return -alto_pieza_m / 2.0 - paso_m / 2.0


## Alturas de todas las pasadas para cubrir la pieza de arriba abajo, si cada una
## cayera justo en su línea.
static func alturas_previstas(alto_pieza_m: float, anchura_franja_m: float, solape_pct: float,
		fraccion_primera: float) -> PackedFloat32Array:
	var alturas := PackedFloat32Array()
	var paso := paso_entre_pasadas(anchura_franja_m, solape_pct)
	if paso <= 0.0:
		return alturas
	var y := primera_altura(alto_pieza_m, anchura_franja_m, fraccion_primera)
	var limite := limite_inferior(alto_pieza_m, paso)
	while y > limite and alturas.size() < 100:
		alturas.append(y)
		y -= paso
	return alturas


## Altura de la siguiente pasada después de una a la altura "y_ultima".
## Devuelve {"hay": bool, "y": float}: "hay" = false si la pieza ya está cubierta
## (con reiniciar = true se vuelve a empezar por arriba).
static func siguiente_altura(alto_pieza_m: float, anchura_franja_m: float, solape_pct: float,
		fraccion_primera: float, y_ultima: float, reiniciar: bool) -> Dictionary:
	var paso := paso_entre_pasadas(anchura_franja_m, solape_pct)
	var y := y_ultima - paso
	if paso > 0.0 and y > limite_inferior(alto_pieza_m, paso):
		return {"hay": true, "y": y}
	if reiniciar:
		return {"hay": true, "y": primera_altura(alto_pieza_m, anchura_franja_m, fraccion_primera)}
	return {"hay": false, "y": y}


## Anchura de la franja antes de la primera pasada: la de la ficha de la pistola a
## la distancia óptima central, con el abanico perpendicular a la pasada (m).
static func anchura_franja_inicial(pistola: FichaPistola, criterios: CriteriosEvaluacion) -> float:
	if pistola == null or criterios == null:
		return 0.0
	var distancia := (criterios.distancia_optima_min_m + criterios.distancia_optima_max_m) / 2.0
	return pistola.anchura_abanico_a(distancia)


## true si una pasada (de AnalizadorPasadasTutorial) sirve para colocar la línea:
## lo bastante horizontal como para que su solape con la siguiente se pueda medir.
static func pasada_sirve(pasada: Dictionary, criterios: CriteriosEvaluacion) -> bool:
	var inclinacion: float = pasada.get("inclinacion_grados", 90.0)
	return inclinacion <= criterios.angulo_maximo_pasadas_paralelas_grados and float(pasada.get("anchura_abanico_m", 0.0)) > 0.0
