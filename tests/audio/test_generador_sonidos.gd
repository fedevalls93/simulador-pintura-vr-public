extends GutTest
## Los sonidos generados por código (audio/generador_sonidos.gd): formato, bucles
## sin costura, nivel sin saturar y el carácter de cada uno medido con números
## (agudo / grave, periodicidad), para que un cambio en una receta no los estropee
## sin que nadie lo note.


func _muestras(wav: AudioStreamWAV) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	var n := wav.data.size() >> 1
	x.resize(n)
	for i in n:
		x[i] = wav.data.decode_s16(i * 2) / 32767.0
	return x


func _rms(x: PackedFloat32Array) -> float:
	var suma := 0.0
	for v in x:
		suma += v * v
	return sqrt(suma / x.size())


## Fracción de muestras consecutivas que cambian de signo: sube con los agudos.
func _cruces_por_cero(x: PackedFloat32Array) -> float:
	var cruces := 0
	for i in range(1, x.size()):
		if (x[i] >= 0.0) != (x[i - 1] >= 0.0):
			cruces += 1
	return float(cruces) / (x.size() - 1)


## Correlación de la señal consigo misma desplazada `retardo` muestras (−1…1).
func _autocorrelacion(x: PackedFloat32Array, retardo: int) -> float:
	var n := x.size() - retardo
	var media_a := 0.0
	var media_b := 0.0
	for i in n:
		media_a += x[i]
		media_b += x[i + retardo]
	media_a /= n
	media_b /= n
	var cov := 0.0
	var var_a := 0.0
	var var_b := 0.0
	for i in n:
		var a := x[i] - media_a
		var b := x[i + retardo] - media_b
		cov += a * b
		var_a += a * a
		var_b += b * b
	return cov / sqrt(var_a * var_b)


func test_formato_de_cada_sonido() -> void:
	for nombre: StringName in GeneradorSonidos.NOMBRES:
		var wav := GeneradorSonidos.obtener(nombre)
		assert_not_null(wav, "%s se genera" % nombre)
		if wav == null:
			continue
		assert_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS, "%s: 16 bits" % nombre)
		assert_false(wav.stereo, "%s: mono (el sonido 3D lo necesita)" % nombre)
		var esperado := GeneradorSonidos.FRECUENCIA_FONDO if nombre in [GeneradorSonidos.COMPRESOR, GeneradorSonidos.EXTRACCION] \
				else GeneradorSonidos.FRECUENCIA_PISTOLA
		assert_eq(wav.mix_rate, esperado, "%s: frecuencia de muestreo" % nombre)


func test_bucles_y_duraciones() -> void:
	var duraciones := {
		GeneradorSonidos.AIRE: GeneradorSonidos.DURACION_AIRE_S,
		GeneradorSonidos.PINTURA: GeneradorSonidos.DURACION_PINTURA_S,
		GeneradorSonidos.COMPRESOR: GeneradorSonidos.DURACION_COMPRESOR_S,
		GeneradorSonidos.EXTRACCION: GeneradorSonidos.DURACION_EXTRACCION_S,
	}
	for nombre: StringName in duraciones:
		var wav := GeneradorSonidos.obtener(nombre)
		var n := wav.data.size() >> 1
		assert_eq(wav.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s es un bucle" % nombre)
		assert_eq(wav.loop_begin, 0)
		assert_eq(wav.loop_end, n, "%s: el bucle es el sonido entero" % nombre)
		assert_almost_eq(wav.get_length(), float(duraciones[nombre]), 0.001)
	var clic := GeneradorSonidos.obtener(GeneradorSonidos.CLIC)
	assert_eq(clic.loop_mode, AudioStreamWAV.LOOP_DISABLED, "el clic no se repite")
	assert_lt(clic.get_length(), 0.1, "el clic es corto")


func test_nivel_igualado_y_sin_saturar() -> void:
	for nombre: StringName in GeneradorSonidos.NOMBRES:
		var x := _muestras(GeneradorSonidos.obtener(nombre))
		var pico := 0.0
		for v in x:
			pico = maxf(pico, absf(v))
		assert_lte(pico, GeneradorSonidos.PICO_MAXIMO + 0.001, "%s no satura" % nombre)
		if nombre != GeneradorSonidos.CLIC:
			assert_almost_eq(_rms(x), GeneradorSonidos.RMS_OBJETIVO, 0.01,
					"%s: todos los bucles salen igual de fuertes (el volumen se decide en data/)" % nombre)


func test_los_bucles_empalman_sin_chasquido() -> void:
	# El salto del final al principio no debe ser mayor que los saltos normales
	# entre muestras seguidas del propio sonido (si no, se oiría un "clic" en cada vuelta).
	for nombre: StringName in [GeneradorSonidos.AIRE, GeneradorSonidos.PINTURA,
			GeneradorSonidos.COMPRESOR, GeneradorSonidos.EXTRACCION]:
		var x := _muestras(GeneradorSonidos.obtener(nombre))
		var saltos := PackedFloat32Array()
		for i in range(1, x.size()):
			saltos.append(absf(x[i] - x[i - 1]))
		saltos.sort()
		var percentil_99 := saltos[int(saltos.size() * 0.99)]
		var costura := absf(x[0] - x[x.size() - 1])
		assert_lte(costura, percentil_99, "%s: costura %.4f, saltos normales hasta %.4f" % [nombre, costura, percentil_99])


func test_siempre_suenan_igual() -> void:
	var a := GeneradorSonidos.generar(GeneradorSonidos.CLIC)
	var b := GeneradorSonidos.generar(GeneradorSonidos.CLIC)
	assert_eq(a.data, b.data, "misma semilla, mismo sonido")
	var c := GeneradorSonidos.generar(GeneradorSonidos.CLIC, 77)
	assert_ne(a.data, c.data, "otra semilla, otro sonido")


func test_caracter_de_cada_sonido() -> void:
	var aire := _cruces_por_cero(_muestras(GeneradorSonidos.obtener(GeneradorSonidos.AIRE)))
	var pintura := _cruces_por_cero(_muestras(GeneradorSonidos.obtener(GeneradorSonidos.PINTURA)))
	var compresor := _cruces_por_cero(_muestras(GeneradorSonidos.obtener(GeneradorSonidos.COMPRESOR)))
	var extraccion := _cruces_por_cero(_muestras(GeneradorSonidos.obtener(GeneradorSonidos.EXTRACCION)))
	gut.p("Cruces por cero: aire %.3f, pintura %.3f, compresor %.3f, extracción %.3f" % [aire, pintura, compresor, extraccion])
	assert_gt(aire, 0.2, "el aire es un siseo agudo")
	assert_lt(pintura, aire, "la pintura suena más grave y apagada que el aire solo")
	assert_gt(pintura, 0.1, "pero sigue siendo un siseo")
	assert_lt(compresor, 0.05, "el compresor es grave (llega a través de la pared)")
	assert_lt(extraccion, 0.1, "la extracción es un retumbo grave")


func test_el_compresor_golpea_a_ritmo_de_piston() -> void:
	# 1500 rpm = 25 vueltas por segundo: el sonido se parece mucho a sí mismo una
	# vuelta después (882 muestras a 22 050 Hz) y poco a destiempo (0,68 de vuelta, donde
	# no coinciden ni los golpes ni el zumbido de 50, 100 y 200 Hz).
	var x := _muestras(GeneradorSonidos.obtener(GeneradorSonidos.COMPRESOR))
	var vuelta := roundi(GeneradorSonidos.FRECUENCIA_FONDO / 25.0)
	var en_vuelta := _autocorrelacion(x, vuelta)
	var fuera := _autocorrelacion(x, roundi(vuelta * 0.68))
	gut.p("Autocorrelación del compresor: una vuelta %.2f, a destiempo %.2f" % [en_vuelta, fuera])
	assert_gt(en_vuelta, 0.4)
	assert_gt(en_vuelta, fuera + 0.3)


func test_guardar_en_memoria_no_cambia_los_existentes() -> void:
	var antes := GeneradorSonidos.obtener(GeneradorSonidos.CLIC)
	GeneradorSonidos.guardar_en_memoria({GeneradorSonidos.CLIC: GeneradorSonidos.generar(GeneradorSonidos.CLIC, 9)})
	assert_same(GeneradorSonidos.obtener(GeneradorSonidos.CLIC), antes)


func test_generar_todos_en_otro_hilo() -> void:
	var destino := {}
	var tarea := WorkerThreadPool.add_task(Callable(GeneradorSonidos, &"generar_todos_en").bind(destino))
	WorkerThreadPool.wait_for_task_completion(tarea)
	for nombre: StringName in GeneradorSonidos.NOMBRES:
		assert_true(destino.get(nombre) is AudioStreamWAV, "%s generado en el hilo" % nombre)
	assert_eq((destino[GeneradorSonidos.AIRE] as AudioStreamWAV).data,
			GeneradorSonidos.obtener(GeneradorSonidos.AIRE).data, "igual que en el hilo principal")


func test_nombre_desconocido() -> void:
	assert_null(GeneradorSonidos.generar(&"trompeta"))
	assert_push_error("sonido desconocido")
