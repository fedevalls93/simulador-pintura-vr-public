class_name BarraNivelDeposito
extends MeshInstance3D
## La barra de nivel del depósito de la pistola: pegada a la taza y paralela a su eje, se vacía según se gasta la pintura y es verde,
## amarilla o roja según lo que queda (umbrales y colores de data/ajustes_pistola/). Sustituye al anillo de nivel que la mesa dibujaba en la
## boca de la taza: se lee con la pistola en la mano y también pintando. Solo se ve con el depósito limitado (con la preparación); sin límite
## (feria, tutorial) no hay nada que leer.
##
## Va colgada de la punta de la boquilla (su sistema: x = eje mayor del abanico, y = arriba por el eje de la taza, z = hacia quien la sujeta).
## Coste: UNA malla de dos cajas (el fondo y lo lleno, con color por vértice) y un material sin sombreado; la malla solo se rehace al pasar
## de escalón de nivel (ESCALONES) o de color, nunca en cada fotograma.

## Cuántos escalones tiene el dibujo del nivel.
const ESCALONES := 100

var _ajustes: AjustesPistola = null
var _escalon_dibujado: int = -1
var _color_dibujado := Color(0, 0, 0, 0)


func _init(ajustes: AjustesPistola) -> void:
	_ajustes = ajustes
	name = "BarraNivelDeposito"
	position = ajustes.barra_nivel_centro_m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material_override = material
	visible = false


## El color que toca con esa fracción del depósito (0–1): verde, amarillo o rojo según los umbrales de data/ajustes_pistola/.
static func color_para(fraccion: float, ajustes: AjustesPistola) -> Color:
	if fraccion > ajustes.barra_nivel_umbral_amarillo:
		return ajustes.barra_nivel_color_verde
	if fraccion > ajustes.barra_nivel_umbral_rojo:
		return ajustes.barra_nivel_color_amarillo
	return ajustes.barra_nivel_color_rojo


## Pone el nivel: ml que quedan y lo que cabe. Con ml negativo o sin capacidad (depósito sin límite), la barra no se ve.
func poner(ml: float, capacidad_ml: float) -> void:
	if ml < 0.0 or capacidad_ml <= 0.0:
		visible = false
		_escalon_dibujado = -1
		return
	visible = true
	var fraccion := clampf(ml / capacidad_ml, 0.0, 1.0)
	var escalon := ceili(fraccion * ESCALONES) if fraccion > 0.0 else 0
	var color := color_para(fraccion, _ajustes)
	if escalon == _escalon_dibujado and color == _color_dibujado:
		return
	_escalon_dibujado = escalon
	_color_dibujado = color
	mesh = _malla(float(escalon) / ESCALONES, color)


## Las dos cajas: el fondo a todo lo largo y, delante, lo lleno desde abajo hasta `alto` (0–1).
func _malla(alto: float, color: Color) -> ArrayMesh:
	var a := _ajustes
	var largo := a.barra_nivel_largo_m
	var ancho := a.barra_nivel_ancho_m
	var partes: Array = [MallasSimples.parte(MallasSimples.caja(Vector3(ancho, largo, ancho * 0.5)), Transform3D.IDENTITY, a.barra_nivel_color_fondo)]
	if alto > 0.0:
		partes.append(MallasSimples.parte(MallasSimples.caja(Vector3(ancho * 0.7, largo * alto, ancho * 0.6)),
				Transform3D(Basis.IDENTITY, Vector3(0.0, -largo * 0.5 * (1.0 - alto), ancho * 0.1)), color))
	return MallasSimples.fusionar(partes)


## Fracción (0–1) que se está dibujando (−1 si no se ve) y su color: para los tests.
func fraccion_dibujada() -> float:
	return float(_escalon_dibujado) / ESCALONES if visible else -1.0


func color_dibujado() -> Color:
	return _color_dibujado
