extends GutTest
## La escena de demostración de audio (audio/demo/demo_audio.tscn) arranca y el
## deslizador del gatillo hace sonar el aire solo y luego aire y pintura.

const ESCENA := preload("res://audio/demo/demo_audio.tscn")


func test_la_demo_suena_con_el_gatillo() -> void:
	var demo: Node3D = ESCENA.instantiate()
	add_child_autofree(demo)
	var audio := demo.get_node("AudioCabina") as AudioCabina
	await wait_until(audio.sonidos_listos, 10.0)
	var gatillo := demo.get("_gatillo") as HSlider
	gatillo.value = 0.05
	await wait_physics_frames(20)
	assert_true(audio.sonando(GeneradorSonidos.AIRE), "primer tramo: aire")
	assert_false(audio.sonando(GeneradorSonidos.PINTURA), "sin pintura")
	gatillo.value = 1.0
	await wait_physics_frames(20)
	assert_true(audio.sonando(GeneradorSonidos.PINTURA), "a fondo: pintura")
	assert_eq(audio.obtener_modelo_pistola().caudal_maximo_ml_min(), Fichas.pistola("hvlp_gravedad_1_3").caudal_maximo_ml_min,
			"la demo inicia una práctica con la ficha de la pistola")
	gatillo.value = 0.0
	await wait_physics_frames(10)
