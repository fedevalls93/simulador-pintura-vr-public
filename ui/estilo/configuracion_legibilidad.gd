class_name ConfiguracionLegibilidad
extends Resource
## Mínimos de legibilidad de los menús en VR: cuánto tiene que medir, visto desde donde
## está el alumno, el texto, los títulos y los botones, y cuánto aire tiene que haber
## entre el texto y el borde de su cuadro. Valores en res://data/legibilidad/por_defecto.tres.
## Los comprueban tools/comprobar_menus.sh y tests/ui/test_legibilidad_menus.gd con la
## distancia real de cada panel a los ojos. No son valores de pintura.

const RUTA_POR_DEFECTO := "res://data/legibilidad/por_defecto.tres"

@export var id: String = ""
## Ángulo visual mínimo de la altura de letra (el tamaño de la fuente) del texto normal (°).
@export var texto_min_grados: float = 0.0
## Ídem para los títulos (°).
@export var titulo_min_grados: float = 0.0
## Ángulo visual mínimo del alto de un botón (°): para apuntar con el rayo sin esfuerzo.
@export var boton_alto_min_grados: float = 0.0
## Aire mínimo entre el texto y el borde de su cuadro, como fracción del lado menor del
## cuadro (0,05 = 5 %). El cuadro es el botón, el campo, la tarjeta o el panel entero.
@export_range(0.0, 0.5) var margen_texto_min_fraccion: float = 0.0
## Menú de mano con gafas: distancia de los ojos al panel (m) con el brazo algo flexionado.
## PENDIENTE VALIDAR (gafas): comodidad real.
@export var distancia_menu_mano_vr_m: float = 0.0

@export_group("Marcas de los vasos medidores (mesa de preparación)")
## Distancia de los ojos al vaso medidor en su sitio de la mesa, de pie donde se trabaja (m): a ella se miden sus números. Tiene que ser al
## menos la real del puesto (la comprueba tests/rutina/test_vasos_medidores.gd). PENDIENTE VALIDAR (gafas).
@export var distancia_vaso_m: float = 0.0
## Ángulo visual mínimo de la altura (mayúscula) de los números y nombres impresos en el vaso (°) y del grosor de su trazo (°).
@export var vaso_texto_min_grados: float = 0.0
@export var vaso_trazo_min_grados: float = 0.0
## Contraste mínimo (relación de luminancias WCAG) de los números con su placa, y de las líneas (su núcleo claro o su borde oscuro, el que más
## contraste dé) con lo que haya detrás (cualquier color de pintura de data/colores/, el líquido de la mesa, blanco y negro).
@export var vaso_contraste_texto_min: float = 0.0
@export var vaso_contraste_linea_min: float = 0.0


static func por_defecto() -> ConfiguracionLegibilidad:
	if not ResourceLoader.exists(RUTA_POR_DEFECTO):
		push_error("ConfiguracionLegibilidad: falta '%s'." % RUTA_POR_DEFECTO)
		return ConfiguracionLegibilidad.new()
	return load(RUTA_POR_DEFECTO) as ConfiguracionLegibilidad


func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if texto_min_grados <= 0.0 or titulo_min_grados < texto_min_grados or boton_alto_min_grados <= 0.0:
		errores.append("Ángulos: deben cumplirse 0 < texto ≤ título y botón > 0.")
	if margen_texto_min_fraccion <= 0.0 or margen_texto_min_fraccion >= 0.5:
		errores.append("El margen mínimo debe estar entre 0 y 0,5 (fracción del lado menor del cuadro).")
	if distancia_menu_mano_vr_m <= 0.0:
		errores.append("Falta la distancia del menú de mano a los ojos.")
	if distancia_vaso_m <= 0.0 or vaso_texto_min_grados <= 0.0 or vaso_trazo_min_grados <= 0.0 or vaso_contraste_texto_min < 1.0 \
			or vaso_contraste_linea_min < 1.0:
		errores.append("Vasos medidores: distancia y ángulos mayores que 0 y contrastes de al menos 1.")
	return errores


## Ángulo visual (°) de un objeto de `tamano_m` metros visto a `distancia_m`.
static func angulo_grados(tamano_m: float, distancia_m: float) -> float:
	return rad_to_deg(2.0 * atan(tamano_m / (2.0 * maxf(distancia_m, 0.001))))
