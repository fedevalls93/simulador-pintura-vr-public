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
##     Los cantos de la chapa pintable también están en la superficie 0: sus UV
##     son una franja estrecha pegada al contorno de la cara (ver ConstructorLamina).
##   - Superficie 1 = trasera, cantos de las partes no pintables y lo que no se
##     pinta en esta práctica (UV = (-1, -1)).

## Cómo se sujeta la pieza en el puesto (ver pieces/README.md, "Soportes").
## Caballete: brazo que la sujeta por detrás, en `anclaje_m` (cara trasera).
const SOPORTE_CABALLETE := &"caballete"
## Soporte giratorio: dos torres con un eje que entra por los extremos de la pieza
## (secciones de fuselaje). `puntos_sujecion` = los dos extremos del eje.
const SOPORTE_GIRATORIO := &"giratorio"
## Colgador: barra alta de la que cuelga la pieza (superficies de mando).
## `puntos_sujecion` = puntos de los que cuelga (herrajes de bisagra).
const SOPORTE_COLGADOR := &"colgador"

## Malla con la superficie 0 (pintable) y la 1 (resto).
var malla: ArrayMesh = null
## Metros de superficie que corresponden a 1 unidad UV (igual en U y en V).
var metros_por_unidad_uv: float = 0.0
## Área real de la cara pintable (m²).
var area_pintable_m2: float = 0.0
## Punto (coordenadas locales) que el puesto coloca a la altura de trabajo, en el
## plano z = 0 del puesto. En las chapas que el caballete sujeta por detrás es el
## punto de la cara trasera por donde las sujeta; en las demás, el punto más
## adelantado del centro de la pieza (su frente queda en el plano del puesto).
var anclaje_m: Vector3 = Vector3.ZERO
## Punto (local) donde el caballete sujeta la pieza: la cara trasera de una chapa
## plana o el canto trasero del útil de montaje de una pieza curva. Coincide con
## anclaje_m en las piezas que se sujetan por su cara trasera.
var sujecion_m: Vector3 = Vector3.ZERO
## Soporte en el que se monta (SOPORTE_*).
var soporte: StringName = SOPORTE_CABALLETE
## Puntos de sujeción para los soportes giratorio y colgador (coordenadas locales).
var puntos_sujecion: PackedVector3Array = PackedVector3Array()
## Radio (m) con el que el soporte giratorio sujeta la pieza por dentro (0 si no aplica).
var radio_sujecion_m: float = 0.0
## Centro de cada remache en UV (solo los de la cara pintable).
var remaches_uv: PackedVector2Array = PackedVector2Array()
## Centro de cada remache en coordenadas locales (m), en el mismo orden.
var remaches_m: PackedVector3Array = PackedVector3Array()
## Número de índices de la superficie 0 que pertenecen a la chapa (el resto son
## remaches y otras piezas pequeñas con UV proyectadas). Sirve a los tests de
## densidad de texel.
var indices_rejilla: int = 0
## Número de vértices de la superficie 0 que no son de los cantos: los cantos de la
## chapa (ver ConstructorLamina) van al final, después de la chapa y las cabezas.
## Sirve a los tests de UV de la chapa y de las cabezas.
var vertices_sin_cantos: int = 0
## Triángulos para la forma de colisión (3 vértices por triángulo, mismo sentido
## que la malla). Vacío = usar la malla entera. Sin cabezas de remache: el rayo
## de medida de gun/ ve la chapa lisa.
var caras_colision: PackedVector3Array = PackedVector3Array()
## Mallas que no se pintan y se dibujan con su propio material (p. ej. el papel
## de enmascarar de una ventanilla o los herrajes de acero). Cada elemento:
## {"nombre": String, "malla": Mesh, "material": Material, "colision": bool}.
var mallas_auxiliares: Array[Dictionary] = []
