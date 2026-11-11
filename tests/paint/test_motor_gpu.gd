extends GutTest
## El motor de GPU da los mismos resultados que el de CPU (la referencia).
##
## En headless (tools/check.sh) no hay GPU y estos tests quedan "pendientes".
## Para ejecutarlos hace falta una GPU con Vulkan (o lavapipe en Linux):
##   tools/bin/godot --path . --xr-mode off -s res://addons/gut/gut_cmdln.gd \
##       -gdir=res://tests/paint -gselect=test_motor_gpu -gexit
## (ver paint/README.md).

const Ayudas := preload("res://tests/paint/ayudas_pintura.gd")
const LADO := 65
const CENTRO := Vector3(0, 0, Ayudas.DISTANCIA_M)


func _hay_gpu() -> bool:
	if MotorPinturaGPU.disponible():
		return true
	pending("Sin GPU (headless): el motor de GPU no se puede probar aquí.")
	return false


func _crear(cpu: bool, inclinacion_grados: float = 0.0) -> SuperficiePintable:
	var malla := MeshInstance3D.new()
	malla.mesh = Ayudas.malla_panel()
	# Panel tumbado hacia atrás (0 = vertical): la pintura descuelga con más película.
	malla.rotation_degrees.x = -inclinacion_grados
	var superficie := SuperficiePintable.new()
	superficie.escuchar_bus = false
	superficie.forzar_cpu = cpu
	superficie.ajustes = Ayudas.ajustes()
	superficie.calidad = Ayudas.calidad()
	malla.add_child(superficie)
	add_child_autofree(malla)
	assert_true(superficie.inicializar(Ayudas.pieza(LADO), Ayudas.producto(), Ayudas.pistola()))
	return superficie


func _esperar_contabilidad(superficie: SuperficiePintable) -> void:
	for i in 30:
		if superficie.contabilidad()["depositos_pendientes"] == 0:
			return
		await wait_process_frames(1)


func _assert_arrays_parecidos(gpu: PackedFloat32Array, cpu: PackedFloat32Array, tolerancia_relativa: float,
		tolerancia_absoluta: float, que: String) -> void:
	assert_eq(gpu.size(), cpu.size(), que + ": tamaño")
	var peor := 0.0
	var peor_i := -1
	for i in mini(gpu.size(), cpu.size()):
		var error := absf(gpu[i] - cpu[i]) - tolerancia_relativa * absf(cpu[i])
		if error > peor:
			peor = error
			peor_i = i
	if peor > tolerancia_absoluta:
		fail_test("%s: texel %d GPU = %f, CPU = %f" % [que, peor_i, gpu[peor_i], cpu[peor_i]])
	else:
		pass_test(que)


func test_deposito_igual_en_gpu_y_cpu() -> void:
	if not _hay_gpu():
		return
	var gpu := _crear(false)
	var cpu := _crear(true)
	assert_true(gpu.usa_gpu())
	for superficie in [gpu, cpu]:
		Ayudas.pulverizar_quieta(superficie, CENTRO, 0.5)
		Ayudas.pasada(superficie, Vector3(-0.45, 0.05, 0.15), Vector3(0.45, -0.05, 0.15), 0.6)
	await _esperar_contabilidad(gpu)
	_assert_arrays_parecidos(gpu.obtener_mapa_espesor().get_data().to_float32_array(),
			cpu.obtener_mapa_espesor().get_data().to_float32_array(), 1e-3, 1e-3, "espesor")
	var c_gpu := gpu.contabilidad()
	var c_cpu := cpu.contabilidad()
	assert_eq(c_gpu["depositos_pendientes"], 0)
	assert_almost_eq(c_gpu["pintura_emitida_ml"], c_cpu["pintura_emitida_ml"], 1e-9)
	assert_almost_eq(c_gpu["pintura_depositada_ml"], c_cpu["pintura_depositada_ml"],
			c_cpu["pintura_depositada_ml"] * 1e-3)


func test_abanico_girado_y_cerrado_igual_en_gpu_y_cpu() -> void:
	# Abanico horizontal y cerrado al 60 % con el regulador: el shader debe leer el
	# eje y el tamaño del abanico de cada subpaso, igual que el motor de CPU.
	if not _hay_gpu():
		return
	var gpu := _crear(false)
	var cpu := _crear(true)
	for superficie: SuperficiePintable in [gpu, cpu]:
		for i in 46:
			var t := Ayudas.telemetria(i / 90.0, CENTRO + Vector3(0.0, -0.2 + i * 0.4 / 45.0, 0.0),
					Vector3.FORWARD, true, 200.0, Vector3.RIGHT)
			t.anchura_abanico_m = 0.22 * 0.6
			t.alto_abanico_m = minf(0.055, t.anchura_abanico_m)
			t.velocidad_m_s = Vector3(0.0, 0.4 * 90.0 / 45.0, 0.0)
			superficie.depositar(t)
	await _esperar_contabilidad(gpu)
	_assert_arrays_parecidos(gpu.obtener_mapa_espesor().get_data().to_float32_array(),
			cpu.obtener_mapa_espesor().get_data().to_float32_array(), 1e-3, 1e-3, "espesor con abanico girado")


func test_acabado_igual_en_gpu_y_cpu() -> void:
	if not _hay_gpu():
		return
	var gpu := _crear(false)
	var cpu := _crear(true)
	for superficie in [gpu, cpu]:
		# 3 s parado: hay descuelgue.
		Ayudas.pulverizar_quieta(superficie, CENTRO, 3.0, 30.0)
		superficie._motor.actualizar_acabado(4.0)
	var visual_gpu: PackedFloat32Array = gpu._motor.espesor_visual()
	var visual_cpu: PackedFloat32Array = (cpu._motor as MotorPinturaCPU).espesor_visual()
	_assert_arrays_parecidos(visual_gpu, visual_cpu, 1e-3, 1e-2, "espesor visual con descuelgues")
	# La textura de acabado es de media precisión (RGBA16F): tolerancia mayor.
	_assert_arrays_parecidos(gpu._motor.datos_acabado(), (cpu._motor as MotorPinturaCPU).datos_acabado(),
			2e-3, 2e-2, "textura de acabado")


func test_descuelgue_en_superficie_inclinada_igual_en_gpu_y_cpu() -> void:
	# Panel tumbado 50°: el umbral de descuelgue sube (÷ pendiente^exponente) en los dos motores igual.
	if not _hay_gpu():
		return
	var gpu := _crear(false, 50.0)
	var cpu := _crear(true, 50.0)
	for superficie in [gpu, cpu]:
		Ayudas.pulverizar_quieta(superficie, CENTRO, 3.0, 30.0)
		superficie._motor.actualizar_acabado(4.0)
	var l_gpu: PackedFloat32Array = gpu._motor.estado_pelicula()["longitud_m"]
	var l_cpu: PackedFloat32Array = (cpu._motor as MotorPinturaCPU).estado_pelicula()["longitud_m"]
	var maximo := 0.0
	for l in l_cpu:
		maximo = maxf(maximo, l)
	assert_gt(maximo, 0.0, "con 3 s parado descuelga también en el panel tumbado")
	_assert_arrays_parecidos(l_gpu, l_cpu, 1e-3, 1e-4, "caída del descuelgue en el panel tumbado")
	_assert_arrays_parecidos(gpu._motor.espesor_visual(), (cpu._motor as MotorPinturaCPU).espesor_visual(), 1e-3, 1e-2,
			"espesor visual en el panel tumbado")


func test_reiniciar_y_cargar_en_gpu() -> void:
	if not _hay_gpu():
		return
	var gpu := _crear(false)
	Ayudas.pulverizar_quieta(gpu, CENTRO, 0.3)
	await _esperar_contabilidad(gpu)
	var antes := gpu.obtener_mapa_espesor().get_data().to_float32_array()
	var ruta := "user://test_estado_pintura_gpu.bin"
	assert_eq(gpu.guardar_estado(ruta), OK)
	gpu.reiniciar()
	var limpio := gpu.obtener_mapa_espesor().get_data().to_float32_array()
	assert_eq(limpio.count(0.0), limpio.size(), "mapa a cero tras reiniciar")
	assert_eq(gpu.cargar_estado(ruta), OK)
	assert_eq(gpu.obtener_mapa_espesor().get_data().to_float32_array(), antes)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


## Al terminar, el mapa se lee con texture_get_data_async y se agrupa en otro hilo:
## tiene que salir exactamente lo mismo que con la lectura síncrona.
func test_mapa_asincrono_igual_que_sincrono_en_gpu() -> void:
	if not _hay_gpu():
		return
	var gpu := _crear(false)
	# 3 s parado y una pasada más tarde: espesor, pulverizado, manos y descuelgue.
	Ayudas.pulverizar_quieta(gpu, CENTRO, 3.0, 30.0)
	Ayudas.pulverizar_quieta(gpu, CENTRO + Vector3(0.15, 0.1, 0.0), 1.0, 30.0, 5.0)
	await _esperar_contabilidad(gpu)
	for lado: int in [0, 16]:
		var sincrono := gpu.obtener_mapa(lado)
		var recibido: Array = []
		gpu.obtener_mapa_async(lado, func(mapa: MapaEspesor) -> void: recibido.append(mapa))
		assert_eq(recibido.size(), 0, "no espera a la tarjeta")
		await wait_until(func() -> bool: return not recibido.is_empty(), 10.0)
		assert_eq(recibido.size(), 1, "llega el mapa (lado %d)" % lado)
		if recibido.is_empty():
			return
		var asincrono: MapaEspesor = recibido[0]
		assert_true(asincrono.humedo_um == sincrono.humedo_um, "mismo espesor (lado %d)" % lado)
		assert_true(asincrono.area_m2 == sincrono.area_m2, "misma área")
		assert_true(asincrono.posicion_m == sincrono.posicion_m, "mismos puntos")
		assert_eq(asincrono.volumen_emitido_ml, sincrono.volumen_emitido_ml)
		var capas_a: Dictionary = asincrono.get_meta(CapasPintura.META)
		var capas_s: Dictionary = sincrono.get_meta(CapasPintura.META)
		assert_eq(capas_a.keys(), capas_s.keys())
		for clave: String in capas_s:
			assert_true(capas_a[clave] == capas_s[clave], "capa '%s' igual (lado %d)" % [clave, lado])
