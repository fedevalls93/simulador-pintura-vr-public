class_name HorneadoPieza
extends RefCounted
## Horneado de la geometría de una pieza (MapaGeometria) sin parar las gafas, y caché
## para no repetirlo.
##
## Hornear cuesta mucha CPU (medido: ~0,85 s un mapa de 1024 × 1024, ~2,8 s uno de
## 2048; ver docs/rendimiento.md). Hay dos formas de hacerlo:
##   - lanzar(): en segundo plano. En el hilo principal solo se sacan los arrays de la
##     malla (MapaGeometria.extraer_superficies, lo único que toca la malla); el resto
##     va a otro hilo (TareaSegundoPlano). SuperficiePintable lo lanza en cuanto la
##     pieza está montada en su sitio, mucho antes de que el alumno pulse Empezar.
##   - hornear_ya(): en este hilo, bloqueando. Solo si hace falta ya y no está.
## Las dos guardan el resultado en la caché. La clave es el contenido de la malla (no
## el objeto), su posición en la cabina, la resolución, el canal UV y el margen: si
## otro alumno elige después la misma pieza, aunque pieces/ la vuelva a construir, no
## se hornea otra vez. Las geometrías de la caché no se modifican nunca (ver
## MapaGeometria): varias superficies pueden usar la misma.
##
## El resultado es idéntico al de MapaGeometria.hornear(): es la misma función con
## los mismos datos.

## Se emite en el hilo principal al acabar. geometria = null si la malla no tiene
## nada que pintar (quien la necesite vuelve a probar con hornear_ya, que avisa).
signal terminado(geometria: MapaGeometria)

## Geometrías que se guardan (las más recientes): la pieza actual y la anterior.
## Cada una ocupa 32 bytes por texel: 32 MB con un mapa de 1024, 128 MB con uno de 2048.
const MAXIMO_EN_CACHE := 2

## La geometría horneada (null hasta que acaba, o si no había nada que pintar).
var geometria: MapaGeometria = null

var _tarea: TareaSegundoPlano = null
var _terminado := false

## {"clave": String, "geometria": MapaGeometria}; la última, la más reciente.
## La usan también los hilos de los horneados: siempre con el cerrojo.
static var _cache: Array[Dictionary] = []
static var _cerrojo := Mutex.new()


## Empieza a hornear en otro hilo. Conectarse a `terminado` o llamar a esperar().
static func lanzar(malla: Mesh, transformacion: Transform3D, ancho: int, alto: int,
		canal_uv: int, margen: int) -> HorneadoPieza:
	var horneado := HorneadoPieza.new()
	var superficies := MapaGeometria.extraer_superficies(malla)
	horneado._tarea = TareaSegundoPlano.lanzar(
			_trabajo(superficies, transformacion, ancho, alto, canal_uv, margen), "horneado de la pieza")
	horneado._tarea.terminada.connect(horneado._al_terminar)
	return horneado


## Hornea en este hilo (bloquea) si no está en la caché. null si la malla no tiene
## nada que pintar (con su push_error, como MapaGeometria.hornear).
static func hornear_ya(malla: Mesh, transformacion: Transform3D, ancho: int, alto: int,
		canal_uv: int, margen: int) -> MapaGeometria:
	var superficies := MapaGeometria.extraer_superficies(malla)
	var clave := _clave(superficies, transformacion, ancho, alto, canal_uv, margen)
	var guardada := _buscar(clave)
	if guardada != null:
		return guardada
	var nueva := MapaGeometria.new()
	if not nueva.hornear_superficies(superficies, transformacion, ancho, alto, canal_uv, margen):
		return null
	_guardar(clave, nueva)
	return nueva


## Vacía la caché (para liberar memoria o en los tests).
static func vaciar_cache() -> void:
	_cerrojo.lock()
	_cache.clear()
	_cerrojo.unlock()


## Geometrías en la caché.
static func en_cache() -> int:
	_cerrojo.lock()
	var n := _cache.size()
	_cerrojo.unlock()
	return n


func esta_terminado() -> bool:
	return _terminado


## Espera (bloqueando) a que acabe y devuelve la geometría. Solo cuando hace falta
## ya (p. ej. si la práctica empieza sin cuenta atrás); normalmente, `terminado`.
func esperar() -> MapaGeometria:
	if not _terminado:
		_tarea.esperar()
	return geometria


func _al_terminar(resultado: Variant) -> void:
	_terminado = true
	geometria = resultado as MapaGeometria
	var arbol := Engine.get_main_loop() as SceneTree
	var rendimiento: Node = arbol.root.get_node_or_null(^"Rendimiento") if arbol != null else null
	if rendimiento != null:
		rendimiento.anotar_ms("pintura: horneado (hilo)", _tarea.duracion_ms, false)
	terminado.emit(geometria)


## Trabajo del otro hilo: solo datos (los arrays ya extraídos) y la caché con su cerrojo.
static func _trabajo(superficies: Array, transformacion: Transform3D, ancho: int, alto: int,
		canal_uv: int, margen: int) -> Callable:
	return func() -> MapaGeometria:
		var clave := _clave(superficies, transformacion, ancho, alto, canal_uv, margen)
		var guardada := _buscar(clave)
		if guardada != null:
			return guardada
		var nueva := MapaGeometria.new()
		if not nueva.hornear_superficies(superficies, transformacion, ancho, alto, canal_uv, margen, false):
			return null
		nueva.precalcular_resumenes()
		_guardar(clave, nueva)
		return nueva


## SHA-256 de los arrays de la malla y de los datos del horneado.
static func _clave(superficies: Array, transformacion: Transform3D, ancho: int, alto: int,
		canal_uv: int, margen: int) -> String:
	var resumen := HashingContext.new()
	resumen.start(HashingContext.HASH_SHA256)
	resumen.update(var_to_bytes([transformacion, ancho, alto, canal_uv, margen, superficies.size()]))
	for arrays: Variant in superficies:
		resumen.update(var_to_bytes(arrays))
	return resumen.finish().hex_encode()


static func _buscar(clave: String) -> MapaGeometria:
	_cerrojo.lock()
	var encontrada: MapaGeometria = null
	for k in _cache.size():
		if _cache[k]["clave"] == clave:
			var entrada: Dictionary = _cache.pop_at(k)
			_cache.append(entrada)
			encontrada = entrada["geometria"]
			break
	_cerrojo.unlock()
	return encontrada


static func _guardar(clave: String, nueva: MapaGeometria) -> void:
	_cerrojo.lock()
	for k in _cache.size():
		if _cache[k]["clave"] == clave:
			_cache.remove_at(k)
			break
	_cache.append({"clave": clave, "geometria": nueva})
	while _cache.size() > MAXIMO_EN_CACHE:
		_cache.pop_front()
	_cerrojo.unlock()
