class_name ConstructorRejilla
extends RefCounted
## Construye la malla de una pieza de chapa a partir de una rejilla de puntos.
##
## Los generadores solo calculan la cara pintable como una rejilla de
## columnas (i, dirección U, de izquierda a derecha) × filas (j, dirección V,
## de arriba abajo), con posición, normal y UV en cada punto. El grosor de la
## chapa (cara trasera y cantos), los remaches y la orientación de los triángulos
## los pone ConstructorLamina, que admite además huecos, láminas cerradas y zonas
## que no se pintan (ver generadores de piezas aeronáuticas).
##
## Aquí están también las funciones que comparten todos los generadores:
## parametro(), lado_uv(), uv_desarrollo() y repartir().

## Separación entre la base de un remache y la chapa para evitar parpadeos (m).
const HOLGURA_REMACHE_M := ConstructorLamina.HOLGURA_REMACHE_M
## UV de las superficies que no se pintan (fuera del cuadrado [0, 1]).
const UV_NO_PINTABLE := ConstructorLamina.UV_NO_PINTABLE

var _lamina: ConstructorLamina = null
var _columnas: int = 0
var _filas: int = 0


## Lee un parámetro del generador desde la ficha. Si falta y no hay valor por
## defecto, avisa por consola y devuelve 0.
static func parametro(ficha: FichaPieza, clave: String, defecto: Variant = null) -> Variant:
	if ficha.parametros_generador.has(clave):
		return ficha.parametros_generador[clave]
	if defecto == null:
		push_error("Pieza '%s': falta el parámetro de generador '%s'." % [ficha.id, clave])
		return 0.0
	return defecto


## Lado del cuadrado UV en metros. Si la ficha no lo fija ("lado_uv_m"), se usa
## la dimensión mayor de la superficie desarrollada más un 5 % de margen.
static func lado_uv(ficha: FichaPieza, desarrollo_m: Vector2) -> float:
	var minimo := maxf(desarrollo_m.x, desarrollo_m.y)
	var lado := float(parametro(ficha, "lado_uv_m", minimo * 1.05))
	if lado < minimo:
		push_error("Pieza '%s': lado_uv_m (%.3f) es menor que la pieza desarrollada (%.3f)." % [ficha.id, lado, minimo])
		lado = minimo * 1.05
	return lado


## UV de un punto de la superficie desarrollada (s desde el borde izquierdo,
## t desde el borde superior, en metros). La pieza queda centrada en el cuadrado UV.
static func uv_desarrollo(s_m: float, t_m: float, desarrollo_m: Vector2, lado_m: float) -> Vector2:
	return Vector2((lado_m - desarrollo_m.x) * 0.5 + s_m, (lado_m - desarrollo_m.y) * 0.5 + t_m) / lado_m


## Valores repartidos uniformemente entre desde y hasta (en cualquier sentido)
## con un paso máximo.
static func repartir(desde: float, hasta: float, paso_maximo: float) -> PackedFloat64Array:
	var tramos := maxi(1, ceili(absf(hasta - desde) / paso_maximo - 0.0001))
	var valores := PackedFloat64Array()
	for k in tramos + 1:
		valores.append(lerpf(desde, hasta, float(k) / tramos))
	return valores


## Prepara la rejilla. Las tres listas tienen columnas × filas elementos,
## en orden índice = fila * columnas + columna.
func _init(posiciones: PackedVector3Array, normales: PackedVector3Array, uvs: PackedVector2Array,
		columnas: int, filas: int, espesor_m: float, radio_canto_m: float) -> void:
	assert(posiciones.size() == columnas * filas and normales.size() == posiciones.size() and uvs.size() == posiciones.size())
	_columnas = columnas
	_filas = filas
	_lamina = ConstructorLamina.new(espesor_m, radio_canto_m)
	for k in posiciones.size():
		_lamina.anadir_vertice(posiciones[k], normales[k], uvs[k])


## Añade un remache de cabeza abombada sobre la cara pintable.
## eje_u / eje_v: direcciones (unitarias) en las que crecen U y V en ese punto.
func anadir_remache(centro: Vector3, normal: Vector3, eje_u: Vector3, eje_v: Vector3,
		uv_centro: Vector2, metros_por_uv: float, diametro_m: float, altura_m: float) -> void:
	_lamina.anadir_remache(centro, normal, eje_u, eje_v, uv_centro, metros_por_uv, diametro_m, altura_m)


## Genera la malla y rellena los datos comunes de PiezaGenerada.
func construir(metros_por_uv: float) -> PiezaGenerada:
	_lamina.anadir_rejilla(0, _columnas, _filas)
	return _lamina.construir(metros_por_uv)
