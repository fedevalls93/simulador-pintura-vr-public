extends GutTest
## Horneado de la pieza fuera del hilo principal (HorneadoPieza) y lo que lo usa en
## SuperficiePintable: horneado por adelantado al montar la pieza, reutilización si
## se repite, aviso a GestorSesion (EventBus.preparacion_pintura) y lectura del mapa
## al terminar sin parar la imagen (obtener_mapa_async).
## Lo importante: el resultado es exactamente el mismo que el de antes (síncrono).

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const LADO := 65
const CENTRO := Vector3(0, 0, Ayudas.DISTANCIA_M)

var _avisos: Array = []


func before_each() -> void:
	HorneadoPieza.vaciar_cache()
	_avisos.clear()


func after_each() -> void:
	TareaSegundoPlano.esperar_todas()
	HorneadoPieza.vaciar_cache()


func _al_avisar(id: int, preparando: bool) -> void:
	_avisos.append([id, preparando])


func _iguales(a: MapaGeometria, b: MapaGeometria) -> void:
	assert_eq(a.ancho, b.ancho)
	assert_eq(a.alto, b.alto)
	assert_true(a.posicion_area == b.posicion_area, "mismas posiciones y áreas, texel a texel")
	assert_true(a.normal_valido == b.normal_valido, "mismas normales, texel a texel")
	assert_eq(a.superficies_pintables, b.superficies_pintables)
	assert_eq(a.lado_medio_m(), b.lado_medio_m())
	assert_eq(a.centro_m(), b.centro_m())
	assert_eq(a.normal_media(), b.normal_media())
	assert_eq(a.caja_m(), b.caja_m())


func test_en_segundo_plano_da_lo_mismo_que_en_el_hilo_principal() -> void:
	var transformacion := Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.2, 1.1, -0.4))
	var malla := Ayudas.malla_panel_con_aleta()
	var directa := MapaGeometria.new()
	assert_true(directa.hornear(malla, transformacion, 96, 80, 0, 2))
	var horneado := HorneadoPieza.lanzar(malla, transformacion, 96, 80, 0, 2)
	assert_false(horneado.esta_terminado(), "no se hornea en el hilo principal")
	var en_hilo := horneado.esperar()
	assert_true(horneado.esta_terminado())
	assert_not_null(en_hilo)
	if en_hilo != null:
		_iguales(en_hilo, directa)


func test_la_misma_pieza_se_reutiliza_aunque_se_vuelva_a_construir() -> void:
	var primera := HorneadoPieza.hornear_ya(Ayudas.malla_panel(), Transform3D.IDENTITY, 32, 32, 0, 2)
	assert_not_null(primera)
	# Otra malla con el mismo contenido (pieces/ la vuelve a generar al montarla otra vez).
	var otra_vez := HorneadoPieza.lanzar(Ayudas.malla_panel(), Transform3D.IDENTITY, 32, 32, 0, 2)
	assert_same(otra_vez.esperar(), primera, "no se vuelve a hornear")
	assert_same(HorneadoPieza.hornear_ya(Ayudas.malla_panel(), Transform3D.IDENTITY, 32, 32, 0, 2), primera)
	assert_eq(HorneadoPieza.en_cache(), 1)


func test_si_cambia_algo_se_hornea_otra_vez() -> void:
	var base := HorneadoPieza.hornear_ya(Ayudas.malla_panel(), Transform3D.IDENTITY, 32, 32, 0, 2)
	var mas_alta := HorneadoPieza.hornear_ya(Ayudas.malla_panel(), Transform3D(Basis(), Vector3(0, 0.05, 0)), 32, 32, 0, 2)
	assert_not_same(mas_alta, base, "otra altura del caballete")
	assert_almost_eq(mas_alta.centro_m().y, base.centro_m().y + 0.05, 1e-5)
	var otra_malla := HorneadoPieza.hornear_ya(Ayudas.malla_panel(0.8), Transform3D.IDENTITY, 32, 32, 0, 2)
	assert_not_same(otra_malla, base, "otra malla")
	assert_eq(HorneadoPieza.en_cache(), HorneadoPieza.MAXIMO_EN_CACHE, "solo se guardan las últimas")
	var otra_resolucion := HorneadoPieza.hornear_ya(Ayudas.malla_panel(), Transform3D.IDENTITY, 33, 33, 0, 2)
	assert_eq(otra_resolucion.ancho, 33)


func test_malla_sin_uv_en_segundo_plano() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	assert_null(HorneadoPieza.lanzar(malla, Transform3D.IDENTITY, 16, 16, 0, 1).esperar(),
			"sin nada que pintar (el aviso lo da quien vuelva a probar en el hilo principal)")
	assert_null(HorneadoPieza.hornear_ya(malla, Transform3D.IDENTITY, 16, 16, 0, 1))
	assert_push_error("no tiene triángulos con coordenadas UV")
	assert_eq(HorneadoPieza.en_cache(), 0)


## Pieza como la monta pieces/: la superficie escucha el bus y sabe qué pieza es.
func _pieza_montada(lado: int = LADO) -> SuperficiePintable:
	var instancia := MeshInstance3D.new()
	instancia.mesh = Ayudas.malla_panel()
	var superficie := SuperficiePintable.new()
	superficie.forzar_cpu = true
	superficie.ajustes = Ayudas.ajustes()
	superficie.calidad = Ayudas.calidad()
	superficie.ficha_prevista = Ayudas.pieza(lado)
	instancia.add_child(superficie)
	add_child_autofree(instancia)
	return superficie


func test_se_hornea_al_montar_la_pieza_y_avisa() -> void:
	EventBus.preparacion_pintura.connect(_al_avisar)
	var superficie := _pieza_montada()
	assert_eq(_avisos, [[superficie.get_instance_id(), true]], "avisa en cuanto entra en escena")
	assert_false(superficie.esta_lista())
	await wait_until(func() -> bool: return _avisos.size() >= 2, 10.0)
	EventBus.preparacion_pintura.disconnect(_al_avisar)
	assert_eq(_avisos, [[superficie.get_instance_id(), true], [superficie.get_instance_id(), false]],
			"y avisa cuando acaba")
	assert_true(superficie.geometria_preparada(), "la geometría ya está horneada")
	assert_eq(HorneadoPieza.en_cache(), 1)
	# Al empezar no se hornea nada: se usa la de la caché.
	watch_signals(EventBus)
	EventBus.sesion_iniciada.emit("prueba", Ayudas.pieza(LADO), Ayudas.producto(), Ayudas.pistola())
	assert_true(superficie.esta_lista())
	assert_eq(superficie.resolucion(), Vector2i(LADO, LADO))
	assert_eq(HorneadoPieza.en_cache(), 1, "no se ha horneado otra")
	assert_signal_not_emitted(EventBus, "preparacion_pintura")
	EventBus.sesion_terminada.emit("prueba", &"cancelada")


func test_al_mover_la_pieza_se_vuelve_a_hornear() -> void:
	var superficie := _pieza_montada()
	await wait_until(superficie.geometria_preparada, 10.0)
	EventBus.preparacion_pintura.connect(_al_avisar)
	(superficie.get_parent() as Node3D).position.y += 0.05  # el alumno sube el caballete
	await wait_process_frames(1)
	assert_false(superficie.geometria_preparada())
	await wait_until(superficie.geometria_preparada, 10.0)
	EventBus.preparacion_pintura.disconnect(_al_avisar)
	assert_eq(_avisos, [[superficie.get_instance_id(), true], [superficie.get_instance_id(), false]])
	assert_eq(HorneadoPieza.en_cache(), 2)


func test_si_se_empieza_antes_de_acabar_se_espera_y_da_lo_mismo() -> void:
	var superficie := _pieza_montada()
	await wait_process_frames(1)  # el horneado está en marcha
	EventBus.sesion_iniciada.emit("prueba", Ayudas.pieza(LADO), Ayudas.producto(), Ayudas.pistola())
	assert_true(superficie.esta_lista())
	Ayudas.pulverizar_quieta(superficie, CENTRO, 0.5)
	var referencia := MapaGeometria.new()
	assert_true(referencia.hornear(Ayudas.malla_panel(), Transform3D.IDENTITY, LADO, LADO, 0,
			Ayudas.ajustes().margen_texels))
	# El área de la pieza que ve evaluation/ sale de la geometría: igual que la de antes.
	assert_true(superficie.obtener_mapa_area().get_data() == Image.create_from_data(LADO, LADO, false,
			Image.FORMAT_RF, referencia.areas().to_byte_array()).get_data())
	EventBus.sesion_terminada.emit("prueba", &"cancelada")


func test_al_salir_de_escena_deja_de_avisar() -> void:
	EventBus.preparacion_pintura.connect(_al_avisar)
	var superficie := _pieza_montada()
	var id := superficie.get_instance_id()
	superficie.get_parent().remove_child(superficie)
	superficie.free()
	EventBus.preparacion_pintura.disconnect(_al_avisar)
	assert_eq(_avisos, [[id, true], [id, false]], "GestorSesion no se queda esperando a una pieza que ya no está")


## Superficie con pintura (motor de CPU, sin bus).
func _superficie_pintada() -> SuperficiePintable:
	var instancia := MeshInstance3D.new()
	instancia.mesh = Ayudas.malla_panel()
	add_child_autofree(instancia)
	var superficie := Ayudas.superficie_en(instancia, LADO, Ayudas.calidad())
	Ayudas.pulverizar_quieta(superficie, CENTRO, 1.0)
	# Otra mancha más tarde y más arriba (otra mano, película fluida, descuelgue).
	Ayudas.pulverizar_quieta(superficie, CENTRO + Vector3(0.15, 0.1, 0.0), 1.5, Ayudas.FRECUENCIA_HZ, 2.0)
	return superficie


func _mapas_iguales(a: MapaEspesor, b: MapaEspesor) -> void:
	assert_eq(a.ancho, b.ancho)
	assert_eq(a.alto, b.alto)
	assert_true(a.humedo_um == b.humedo_um, "mismo espesor")
	assert_true(a.area_m2 == b.area_m2, "misma área")
	assert_true(a.posicion_m == b.posicion_m, "mismos puntos")
	assert_eq(a.tamano_m, b.tamano_m)
	assert_eq(a.volumen_emitido_ml, b.volumen_emitido_ml)
	assert_eq(a.fraccion_solidos, b.fraccion_solidos)
	var capas_a: Dictionary = a.get_meta(CapasPintura.META)
	var capas_b: Dictionary = b.get_meta(CapasPintura.META)
	assert_eq(capas_a.keys(), capas_b.keys(), "las mismas capas y datos, en el mismo orden")
	for clave: String in capas_a:
		assert_true(capas_a[clave] == capas_b[clave], "capa '%s' igual" % clave)


func test_el_mapa_asincrono_es_igual_que_el_sincrono() -> void:
	var superficie := _superficie_pintada()
	for lado: int in [0, 16]:
		var sincrono := superficie.obtener_mapa(lado)
		var recibido: Array = []
		superficie.obtener_mapa_async(lado, func(mapa: MapaEspesor) -> void: recibido.append(mapa))
		assert_eq(recibido.size(), 0, "llega después, de otro hilo")
		await wait_until(func() -> bool: return not recibido.is_empty(), 10.0)
		assert_eq(recibido.size(), 1)
		if recibido.is_empty():
			return
		_mapas_iguales(recibido[0], sincrono)


func test_lo_pintado_despues_de_pedir_el_mapa_no_sale() -> void:
	var superficie := _superficie_pintada()
	var antes := superficie.obtener_mapa(16)
	var recibido: Array = []
	superficie.obtener_mapa_async(16, func(mapa: MapaEspesor) -> void: recibido.append(mapa))
	Ayudas.pulverizar_quieta(superficie, CENTRO + Vector3(0.2, 0, 0), 0.5, Ayudas.FRECUENCIA_HZ, 5.0)
	await wait_until(func() -> bool: return not recibido.is_empty(), 10.0)
	if not recibido.is_empty():
		_mapas_iguales(recibido[0], antes)
