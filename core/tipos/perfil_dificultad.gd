class_name PerfilDificultad
extends Resource
## Nivel de dificultad de una práctica (fácil, medio, difícil): las tolerancias con
## las que se evalúa la técnica y el resultado. Se elige en el menú antes de empezar
## y sale en el informe.
##
## Valores en res://data/dificultad/<id>.tres (marcados PENDIENTE VALIDAR (Fede)).
## aplicar() devuelve una copia de los criterios de evaluación de la pieza
## (data/evaluacion/) con estas tolerancias puestas: la nota, el informe, el panel de
## cobertura y las ayudas en directo usan esa copia. La física de la pintura (cuándo
## descuelga, cuánto se deposita) no cambia con la dificultad: solo cómo se juzga.

## Identificador; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre para el menú y el informe ("Fácil", "Medio", "Difícil").
@export var nombre: String = ""
## Frase corta para el menú.
@export var descripcion: String = ""
## Orden en el menú (de menos a más exigente).
@export var orden: int = 0

@export_group("Distancia boquilla–pieza (m)")
@export var distancia_optima_min_m: float = 0.0
@export var distancia_optima_max_m: float = 0.0
@export var distancia_aceptable_min_m: float = 0.0
@export var distancia_aceptable_max_m: float = 0.0

@export_group("Velocidad de pasada")
## Anchura de la ventana de velocidad óptima: ± este % de la velocidad correcta con el
## equipo de la práctica (VelocidadCorrecta). Va en proporción, no en m/s fijos.
@export var velocidad_tolerancia_pct: float = 0.0

@export_group("Ángulo (grados respecto a la perpendicular)")
@export var angulo_maximo_grados: float = 0.0

@export_group("Solape (%)")
## Cuánto puede quedarse por debajo del objetivo sin perder nota (pasadas separadas).
@export var solape_tolerancia_inferior_pct: float = 0.0
## Cuánto puede pasarse por encima del objetivo sin perder nota (pasadas muy juntas).
@export var solape_tolerancia_superior_pct: float = 0.0

@export_group("Espesor")
## Multiplica la anchura de la tolerancia de espesor de la ficha (objetivo − mínimo y
## máximo − objetivo). 1 = la de la ficha; 1,5 = un 50 % más ancha; 0,7 = más estrecha.
@export var factor_tolerancia_espesor: float = 1.0

@export_group("Uniformidad")
## Multiplica lo que resta la falta de uniformidad en la nota (1 = lo de data/evaluacion/;
## 0,5 = resta la mitad).
@export var factor_penalizacion_uniformidad: float = 1.0

@export_group("Defectos")
## Multiplica lo que restan los defectos (también las chorreras). 1 = lo de data/evaluacion/.
@export var factor_penalizacion_defectos: float = 1.0
## Área mínima de una mancha para contarla como defecto (cm²).
@export var area_minima_defecto_cm2: float = 0.0
## Una chorrera más corta que esto no se cuenta (m).
@export var longitud_minima_chorrera_m: float = 0.0

@export_group("Sistemas de pintado: orden y secado")
## Multiplica lo que restan los errores de orden de capas y de secado (fuera de la ventana de repintado)
## (data/evaluacion_sistemas/). 0 = solo se avisa (salen en el informe pero no restan);
## 1 = restan lo de data/evaluacion_sistemas/.
@export var factor_penalizacion_orden_tiempos: float = 1.0


## Copia de "base" con las tolerancias de este perfil. "base" no se toca.
func aplicar(base: CriteriosEvaluacion) -> CriteriosEvaluacion:
	if base == null:
		return null
	var c := base.duplicate(true) as CriteriosEvaluacion
	c.distancia_optima_min_m = distancia_optima_min_m
	c.distancia_optima_max_m = distancia_optima_max_m
	c.distancia_aceptable_min_m = distancia_aceptable_min_m
	c.distancia_aceptable_max_m = distancia_aceptable_max_m
	c.velocidad_tolerancia_pct = velocidad_tolerancia_pct
	c.angulo_maximo_grados = angulo_maximo_grados
	c.solape_tolerancia_pct = solape_tolerancia_inferior_pct
	c.solape_tolerancia_superior_pct = solape_tolerancia_superior_pct
	c.factor_tolerancia_espesor = factor_tolerancia_espesor
	c.factor_penalizacion_defectos = factor_penalizacion_defectos
	c.factor_penalizacion_uniformidad = factor_penalizacion_uniformidad
	c.area_minima_defecto_cm2 = area_minima_defecto_cm2
	c.longitud_minima_chorrera_m = longitud_minima_chorrera_m
	c.dificultad_id = id
	c.dificultad_nombre = nombre
	return c


## Lista de problemas de coherencia (vacía si el perfil es correcto).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if not (0.0 < distancia_aceptable_min_m and distancia_aceptable_min_m <= distancia_optima_min_m
			and distancia_optima_min_m <= distancia_optima_max_m and distancia_optima_max_m <= distancia_aceptable_max_m):
		errores.append("Distancias: debe cumplirse 0 < aceptable_min ≤ óptima_min ≤ óptima_max ≤ aceptable_max.")
	if velocidad_tolerancia_pct <= 0.0 or velocidad_tolerancia_pct >= 100.0:
		errores.append("La tolerancia de velocidad debe estar entre 0 y 100 %.")
	if angulo_maximo_grados <= 0.0 or angulo_maximo_grados >= 90.0:
		errores.append("El ángulo máximo debe estar entre 0 y 90 grados.")
	if solape_tolerancia_inferior_pct < 0.0 or solape_tolerancia_superior_pct < 0.0:
		errores.append("Las tolerancias de solape no pueden ser negativas.")
	if factor_tolerancia_espesor <= 0.0:
		errores.append("El factor de tolerancia de espesor debe ser mayor que 0.")
	if factor_penalizacion_defectos < 0.0 or factor_penalizacion_uniformidad < 0.0:
		errores.append("Los factores de penalización no pueden ser negativos.")
	if area_minima_defecto_cm2 <= 0.0:
		errores.append("El área mínima de defecto debe ser mayor que 0.")
	if longitud_minima_chorrera_m < 0.0:
		errores.append("La longitud mínima de chorrera no puede ser negativa.")
	if factor_penalizacion_orden_tiempos < 0.0:
		errores.append("El factor de los errores de orden y de secado no puede ser negativo.")
	return errores
