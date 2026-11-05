extends GutTest
## Rampa del gatillo del modo escritorio (xr/rampa_gatillo.gd).


func test_empieza_suelto() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	assert_eq(rampa.valor(), 0.0)
	assert_eq(rampa.actualizar(0.05), 0.0, "sin pulsar no debe moverse")


func test_sube_proporcional_al_tiempo() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	rampa.objetivo = 1.0
	assert_almost_eq(rampa.actualizar(0.05), 0.25, 0.0001)
	assert_almost_eq(rampa.actualizar(0.05), 0.5, 0.0001)


func test_no_pasa_del_objetivo() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	rampa.objetivo = 1.0
	rampa.actualizar(0.5)
	assert_eq(rampa.valor(), 1.0)
	rampa.objetivo = 0.5
	rampa.actualizar(1.0)
	assert_eq(rampa.valor(), 0.5, "al bajar se para en el objetivo")


func test_baja_con_su_propio_tiempo() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	rampa.objetivo = 1.0
	rampa.actualizar(1.0)
	rampa.objetivo = 0.0
	assert_almost_eq(rampa.actualizar(0.05), 0.5, 0.0001)
	assert_almost_eq(rampa.actualizar(0.05), 0.0, 0.0001)


func test_medio_gatillo() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	rampa.objetivo = 0.5
	rampa.actualizar(0.05)
	assert_almost_eq(rampa.valor(), 0.25, 0.0001)
	rampa.actualizar(1.0)
	assert_almost_eq(rampa.valor(), 0.5, 0.0001)


func test_tiempo_cero_es_instantaneo() -> void:
	var rampa := RampaGatillo.new(0.0, 0.0)
	rampa.objetivo = 1.0
	assert_eq(rampa.actualizar(0.001), 1.0)
	rampa.objetivo = 0.0
	assert_eq(rampa.actualizar(0.001), 0.0)


func test_objetivo_limitado_a_0_1() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	rampa.objetivo = 3.0
	assert_eq(rampa.objetivo, 1.0)
	rampa.objetivo = -1.0
	assert_eq(rampa.objetivo, 0.0)


func test_delta_cero_o_negativo_no_cambia_nada() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	rampa.objetivo = 1.0
	rampa.actualizar(0.05)
	assert_almost_eq(rampa.actualizar(0.0), 0.25, 0.0001)
	assert_almost_eq(rampa.actualizar(-1.0), 0.25, 0.0001)


func test_reiniciar() -> void:
	var rampa := RampaGatillo.new(0.2, 0.1)
	rampa.objetivo = 1.0
	rampa.actualizar(1.0)
	rampa.reiniciar()
	assert_eq(rampa.valor(), 0.0)
	assert_eq(rampa.actualizar(1.0), 0.0, "tras reiniciar el objetivo es 0")
