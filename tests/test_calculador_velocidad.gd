extends GutTest
## Cálculo de la velocidad de la boquilla (gun/calculador_velocidad.gd).

const DT := 1.0 / 90.0


func test_una_sola_muestra_da_velocidad_cero() -> void:
	var calculador := CalculadorVelocidad.new(0.05)
	assert_eq(calculador.anadir(0.0, Vector3(1, 2, 3)), Vector3.ZERO)


func test_diferencia_finita_sin_ventana() -> void:
	var calculador := CalculadorVelocidad.new(0.0)
	calculador.anadir(0.0, Vector3.ZERO)
	var v := calculador.anadir(0.1, Vector3(0.05, 0.0, -0.02))
	assert_almost_eq(v.x, 0.5, 0.0001)
	assert_almost_eq(v.z, -0.2, 0.0001)
	# Con ventana 0 solo cuentan las dos últimas muestras.
	v = calculador.anadir(0.2, Vector3(0.05, 0.0, -0.02))
	assert_almost_eq(v.length(), 0.0, 0.0001)


func test_movimiento_uniforme_da_velocidad_exacta() -> void:
	var calculador := CalculadorVelocidad.new(0.05)
	var velocidad_real := Vector3(0.4, -0.1, 0.0)
	var v := Vector3.ZERO
	for i in 30:
		v = calculador.anadir(i * DT, velocidad_real * (i * DT))
	assert_almost_eq(v.x, 0.4, 0.0001)
	assert_almost_eq(v.y, -0.1, 0.0001)


func test_la_ventana_suaviza_el_temblor() -> void:
	# Pasada a 0,5 m/s con un temblor de ±1 mm alterno en cada frame.
	var con_ventana := CalculadorVelocidad.new(0.05)
	var sin_ventana := CalculadorVelocidad.new(0.0)
	var error_con := 0.0
	var error_sin := 0.0
	for i in 60:
		var t := i * DT
		var temblor := 0.001 if i % 2 == 0 else -0.001
		var p := Vector3(0.5 * t + temblor, 0.0, 0.0)
		var v_con := con_ventana.anadir(t, p)
		var v_sin := sin_ventana.anadir(t, p)
		if i >= 10:
			error_con = maxf(error_con, absf(v_con.x - 0.5))
			error_sin = maxf(error_sin, absf(v_sin.x - 0.5))
	assert_lt(error_con, error_sin, "la ventana debe reducir el error")
	assert_lt(error_con, 0.05, "con ventana el error debe ser pequeño (< 0,05 m/s)")


func test_la_ventana_olvida_lo_antiguo() -> void:
	# Quieto y luego a 0,3 m/s: pasada la ventana, la velocidad es la nueva.
	var calculador := CalculadorVelocidad.new(0.05)
	var t := 0.0
	for i in 20:
		calculador.anadir(t, Vector3.ZERO)
		t += DT
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	for i in 20:
		p += Vector3(0.3 * DT, 0.0, 0.0)
		v = calculador.anadir(t, p)
		t += DT
	assert_almost_eq(v.x, 0.3, 0.0001)


func test_tiempo_repetido_conserva_la_velocidad() -> void:
	var calculador := CalculadorVelocidad.new(0.0)
	calculador.anadir(0.0, Vector3.ZERO)
	calculador.anadir(0.1, Vector3(0.1, 0, 0))
	var v := calculador.anadir(0.1, Vector3(5, 0, 0))
	assert_almost_eq(v.x, 1.0, 0.0001, "sin avance de tiempo no se divide por cero")
	assert_almost_eq(calculador.velocidad().x, 1.0, 0.0001)


func test_un_hueco_largo_reinicia() -> void:
	var calculador := CalculadorVelocidad.new(0.05, 0.25)
	calculador.anadir(0.0, Vector3.ZERO)
	calculador.anadir(0.01, Vector3(0.01, 0, 0))
	# Pausa de 1 s y la pistola aparece en otro sitio: no es una velocidad real.
	var v := calculador.anadir(1.01, Vector3(3, 0, 0))
	assert_eq(v, Vector3.ZERO)


func test_reiniciar() -> void:
	var calculador := CalculadorVelocidad.new(0.0)
	calculador.anadir(0.0, Vector3.ZERO)
	calculador.anadir(0.1, Vector3(0.1, 0, 0))
	calculador.reiniciar()
	assert_eq(calculador.velocidad(), Vector3.ZERO)
	assert_eq(calculador.anadir(0.2, Vector3(9, 9, 9)), Vector3.ZERO, "tras reiniciar, la primera muestra no da velocidad")
