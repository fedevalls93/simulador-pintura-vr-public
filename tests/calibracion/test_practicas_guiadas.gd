extends GutTest
## Prácticas simuladas con el motor de pintura real y las fichas reales de data/: ¿qué nota saca un
## alumno que sigue la bola guía y la línea del tutorial, y uno que no la sigue? Lo normal es que:
##   - quien sigue la guía (a la velocidad correcta con su equipo, colocando las pasadas donde dice la
##     línea) saque 7 o más en Fácil y en Medio;
##   - un principiante decente, que no la sigue (ritmo irregular, distancia y altura a ojo), saque en
##     Fácil un 5–6 de media;
##   - y los niveles estén ordenados: la misma práctica saca más nota en Fácil que en Medio y en Difícil.
## Si Fede cambia las tolerancias de data/dificultad/ y uno falla, no es un fallo del código: es la señal
## de que el nivel ya no cuadra con lo que se pretende (el mensaje dice la nota que ha salido).
## Las imperfecciones son aleatorias pero reproducibles (semilla fija): ver Banco.perturbaciones_*().
## Cada práctica se pinta con el motor de CPU (lento: de 6 a 15 s) y se evalúa en los tres niveles.

const Banco := preload("res://tests/calibracion/banco_calibracion.gd")

const PISTOLA := "hvlp_gravedad_1_3"
## Qué se pinta y con cuántas semillas (un producto de una mano y uno de dos: el esmalte).
const GUIA := {"imprimacion_epoxi": [1, 2, 3], "acabado_poliuretano": [1, 2]}
const PRINCIPIANTE := {"imprimacion_epoxi": [1, 2, 3, 4, 5, 6], "acabado_poliuretano": [1, 2, 3]}
const NIVELES := ["facil", "medio", "dificil"]

var _cache := {}


## Pinta una práctica completa y la evalúa en los tres niveles: {"facil": nota, "medio": nota, …}.
func _practica(id_producto: String, quien: String, semilla: int) -> Dictionary:
	var clave := "%s/%s/%d" % [id_producto, quien, semilla]
	if _cache.has(clave):
		return _cache[clave]
	var producto := Fichas.producto(id_producto)
	var pistola := Fichas.pistola(PISTOLA)
	var ajustes := AjustesPintura.por_defecto()
	var opciones := {
		"velocidad_m_s": Banco.velocidad_correcta(producto, pistola, {"separacion_segun_evaluacion": true}),
		"completa": true, "lineas_guia": true, "separacion_segun_evaluacion": true,
		"manos": ajustes.manos_recomendadas(producto),
		"pausa_entre_manos_s": ajustes.espera_entre_manos_s(producto) + 30.0,
		"ruido": Banco.perturbaciones_siguiendo_la_guia(semilla) if quien == "guia" else Banco.perturbaciones_principiante(semilla),
	}
	var r := Banco.pintar(self, producto, pistola, opciones)
	var datos := {"velocidad_correcta": float(opciones["velocidad_m_s"])}
	for nivel: String in NIVELES:
		var evaluacion := Banco.evaluar(r, producto, pistola, nivel)
		datos[nivel] = evaluacion.nota
		datos[nivel + "_parciales"] = evaluacion.puntuaciones_parciales
		datos[nivel + "_sin_cubrir"] = evaluacion.porcentaje_sin_cubrir
	_cache[clave] = datos
	gut.p("%s, %s, semilla %d (v correcta %.2f m/s): fácil %.1f, medio %.1f, difícil %.1f" % [
		id_producto, quien, semilla, datos["velocidad_correcta"], datos["facil"], datos["medio"], datos["dificil"]])
	return datos


func _media(id_producto: String, quien: String, semillas: Array, nivel: String) -> float:
	var suma := 0.0
	for semilla: int in semillas:
		suma += float(_practica(id_producto, quien, semilla)[nivel])
	return suma / semillas.size()


func test_quien_sigue_la_guia_saca_7_o_mas_en_facil_y_en_medio() -> void:
	for id: String in GUIA:
		for semilla: int in GUIA[id]:
			var d := _practica(id, "guia", semilla)
			assert_gte(float(d["facil"]), 7.0, "%s, semilla %d: siguiendo la guía, Fácil da %.2f (parciales %s)" % [id, semilla, d["facil"], d["facil_parciales"]])
			assert_gte(float(d["medio"]), 7.0, "%s, semilla %d: siguiendo la guía, Medio da %.2f (parciales %s)" % [id, semilla, d["medio"], d["medio_parciales"]])


func test_un_principiante_decente_saca_un_5_o_un_6_de_media_en_facil() -> void:
	for id: String in PRINCIPIANTE:
		var media := _media(id, "principiante", PRINCIPIANTE[id], "facil")
		assert_between(media, 5.0, 6.99, "%s: la nota media de un principiante decente en Fácil es %.2f" % [id, media])
		for semilla: int in PRINCIPIANTE[id]:
			# El paso 4 del tutorial pide nota 5 y como mucho un 10 % sin cubrir: quien llega al 5 no debe
			# quedarse fuera por lo segundo (la nota ya cuenta la cobertura).
			var d := _practica(id, "principiante", semilla)
			if float(d["facil"]) >= 5.0:
				assert_lte(float(d["facil_sin_cubrir"]), 10.0, "%s, semilla %d: saca %.1f en Fácil pero deja un %.1f %% sin cubrir" % [id, semilla, d["facil"], d["facil_sin_cubrir"]])


func test_los_niveles_estan_ordenados_y_seguir_la_guia_vale_mas_que_ir_a_ojo() -> void:
	for id: String in GUIA:
		for quien in ["guia", "principiante"]:
			var semillas: Array = GUIA[id] if quien == "guia" else PRINCIPIANTE[id]
			var facil := _media(id, quien, semillas, "facil")
			var medio := _media(id, quien, semillas, "medio")
			var dificil := _media(id, quien, semillas, "dificil")
			assert_gt(facil, medio, "%s, %s: Fácil (%.2f) debe dar más nota que Medio (%.2f)" % [id, quien, facil, medio])
			assert_gt(medio, dificil, "%s, %s: Medio (%.2f) debe dar más nota que Difícil (%.2f)" % [id, quien, medio, dificil])
		var con_guia := _media(id, "guia", GUIA[id], "medio")
		var a_ojo := _media(id, "principiante", PRINCIPIANTE[id], "medio")
		assert_gt(con_guia, a_ojo + 1.0, "%s: seguir la guía debe valer bastante más que ir a ojo (Medio: %.2f frente a %.2f)" % [id, con_guia, a_ojo])
