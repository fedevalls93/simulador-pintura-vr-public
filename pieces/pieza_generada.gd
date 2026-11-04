class_name PiezaGenerada
extends RefCounted
## Resultado de un generador de pieces/: la malla y los datos que la acompañan.
##
## Convenciones de todas las piezas (también las que vienen de un .glb):
##   - Origen en el centro de la pieza; la cara que se pinta mira hacia +Z
##     (hacia el alumno); X a la derecha, Y hacia arriba. Metros.
##   - Superficie 0 de la malla = cara pintable, con UV únicas (sin solapes) en
##     [0, 1] y densidad de texel uniforme: 1 unidad UV = `metros_por_unidad_uv` m
##     en las dos direcciones. El mapa de espesor de paint/ vive en esas UV.
##   - Superficie 1 = trasera y cantos (no se pinta; UV = (-1, -1)).

## Malla con la superficie 0 (pintable) y la 1 (resto).
var malla: ArrayMesh = null
## Metros de superficie que corresponden a 1 unidad UV (igual en U y en V).
var metros_por_unidad_uv: float = 0.0
## Área real de la cara pintable (m²).
var area_pintable_m2: float = 0.0
## Punto (coordenadas locales) por donde el caballete sujeta la pieza (cara trasera).
var anclaje_m: Vector3 = Vector3.ZERO
## Centro de cada remache en UV (vacío si la pieza no tiene remaches).
var remaches_uv: PackedVector2Array = PackedVector2Array()
## Centro de cada remache en coordenadas locales (m).
var remaches_m: PackedVector3Array = PackedVector3Array()
## Número de índices de la superficie 0 que pertenecen a la rejilla principal
## (el resto son remaches). Sirve a los tests de densidad de texel.
var indices_rejilla: int = 0
