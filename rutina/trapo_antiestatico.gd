class_name TrapoAntiestatico
extends RefCounted
## Pasar el trapo antiestático por la pieza (último paso de la preparación, justo antes de pintar). Es la misma mecánica de limpieza por
## contacto que el trapo con disolvente de la pistola (LimpiezaPistola: el trapo limpia lo que está a menos de un radio de su punto de
## agarre) y el mismo sistema de agarre (AgarreObjetos), pero sobre la PIEZA: la cara que se va a pintar se representa con unos puntos
## repartidos por ella (puntos_de_malla) y el trapo los va «limpiando» al pasar. Se da por hecho al cubrir la fracción de data/rutina/
## (cobertura_antiestatico). Es lógica pura (sin nodos): con los mandos y con el ratón llega lo mismo (la pose del trapo).

var puntos := PackedVector3Array()
## 1 si el punto ya se ha limpiado.
var limpiados := PackedByteArray()
var numero_limpiados: int = 0

var _cfg: ConfiguracionRutina = null


func _init(cfg: ConfiguracionRutina) -> void:
	_cfg = cfg


## Los puntos (globales) de la cara de la pieza que se va a pintar (puntos_de_malla). Empieza sin limpiar nada.
func establecer_puntos(puntos_: PackedVector3Array) -> void:
	puntos = puntos_
	reiniciar()


## Sin limpiar nada (otra pieza u otro intento) o, con cobertura_previa (0–1), con esa fracción ya limpiada (se vuelve a «Antes de pintar» en
## el mismo intento: lo que ya se hizo no se pierde).
func reiniciar(cobertura_previa: float = 0.0) -> void:
	limpiados = PackedByteArray()
	limpiados.resize(puntos.size())
	limpiados.fill(0)
	numero_limpiados = 0
	var ya := clampi(roundi(clampf(cobertura_previa, 0.0, 1.0) * puntos.size()), 0, puntos.size())
	for i in ya:
		limpiados[i] = 1
	numero_limpiados = ya


## Fracción (0–1) de la pieza limpiada.
func cobertura() -> float:
	return float(numero_limpiados) / puntos.size() if puntos.size() > 0 else 0.0


## true si ya se ha cubierto lo que pide data/rutina/.
func hecho() -> bool:
	return puntos.size() > 0 and cobertura() >= _cfg.cobertura_antiestatico - 1.0e-6


## Un fotograma del trapo: su punto de contacto (global). Limpia los puntos a menos de radio_trapo_antiestatico_m. Devuelve cuántos ha
## limpiado en este fotograma.
func pasar(punto_trapo: Vector3) -> int:
	var radio2 := _cfg.radio_trapo_antiestatico_m * _cfg.radio_trapo_antiestatico_m
	var nuevos := 0
	for i in puntos.size():
		if limpiados[i] == 0 and puntos[i].distance_squared_to(punto_trapo) <= radio2:
			limpiados[i] = 1
			nuevos += 1
	numero_limpiados += nuevos
	return nuevos


## Como mucho `maximo` puntos (globales) de la cara de la malla que mira hacia +Z de la pieza (la que se pinta: las piezas de pieces/ miran
## al alumno por +Z), repartidos por igual entre sus vértices. `transformada`: la de la malla en el mundo.
static func puntos_de_malla(malla: Mesh, transformada: Transform3D, maximo: int) -> PackedVector3Array:
	var cara := PackedVector3Array()
	if malla == null or maximo <= 0:
		return cara
	for superficie in malla.get_surface_count():
		var datos := malla.surface_get_arrays(superficie)
		var posiciones: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = datos[Mesh.ARRAY_NORMAL] if datos[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		for i in posiciones.size():
			if normales.size() == posiciones.size() and normales[i].dot(Vector3.BACK) < 0.5:
				continue
			cara.append(posiciones[i])
	var resultado := PackedVector3Array()
	var paso := maxf(float(cara.size()) / maximo, 1.0)
	var k := 0.0
	while int(k) < cara.size() and resultado.size() < maximo:
		resultado.append(transformada * cara[int(k)])
		k += paso
	return resultado
