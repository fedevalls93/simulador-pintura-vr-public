extends Node
## SOLO PARA LA ESCENA DE PRUEBA ui/demo/prueba_flujo.tscn.
##
## Mientras no exista evaluation/, contesta a EventBus.sesion_terminada con un
## ResultadoEvaluacion inventado (y un mapa de calor de ejemplo) para poder ver
## la pantalla de resultados y el historial. Los números NO significan nada.
## La escena principal no lo usa.

## Segundos que tarda en "evaluar".
@export var retraso_s: float = 1.2
@export var lado_mapa: int = 256

var _generador := RandomNumberGenerator.new()


func _ready() -> void:
	EventBus.sesion_terminada.connect(_al_terminar)


func _al_terminar(id_sesion: String, motivo: StringName) -> void:
	if motivo != &"completada":
		return
	await get_tree().create_timer(retraso_s).timeout
	EventBus.evaluacion_lista.emit(_inventar_resultado(id_sesion))


func _inventar_resultado(id_sesion: String) -> ResultadoEvaluacion:
	var r := ResultadoEvaluacion.new()
	var pieza := GestorSesion.pieza
	var producto := GestorSesion.producto
	r.id_sesion = id_sesion
	r.fecha_iso = Time.get_datetime_string_from_system()
	r.pieza_id = pieza.id
	r.producto_id = producto.id
	r.duracion_s = GestorSesion.tiempo_pintando_s
	r.nota_maxima = 10.0
	for clave in ["espesor", "uniformidad", "tecnica", "eficiencia", "defectos"]:
		r.puntuaciones_parciales[clave] = _generador.randf_range(0.35, 0.95)
	r.nota = 10.0 * (r.puntuaciones_parciales.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0) / 5.0)
	var objetivo := pieza.objetivo_seco_um(producto)
	r.espesor_medio_um = objetivo * _generador.randf_range(0.7, 1.3)
	r.espesor_desviacion_um = objetivo * _generador.randf_range(0.08, 0.3)
	r.porcentaje_en_tolerancia = _generador.randf_range(40.0, 92.0)
	r.porcentaje_sin_cubrir = _generador.randf_range(0.0, 6.0)
	r.porcentaje_sobrecargado = _generador.randf_range(0.0, 8.0)
	r.distancia_media_m = _generador.randf_range(0.11, 0.24)
	r.distancia_desviacion_m = _generador.randf_range(0.01, 0.05)
	r.velocidad_media_m_s = _generador.randf_range(0.2, 0.7)
	r.angulo_medio_grados = _generador.randf_range(2.0, 16.0)
	r.solape_medio_pct = _generador.randf_range(30.0, 70.0)
	r.arranques_sobre_pieza = _generador.randi_range(0, 3)
	r.paradas_sobre_pieza = _generador.randi_range(0, 3)
	r.pintura_emitida_ml = _generador.randf_range(20.0, 60.0)
	r.eficiencia_transferencia = _generador.randf_range(0.4, 0.7)
	r.pintura_depositada_ml = r.pintura_emitida_ml * r.eficiencia_transferencia
	var zona_remaches := pieza.zonas.filter(func(z: ZonaEvaluacion) -> bool: return z.tipo == "remaches")
	var posicion: Vector2 = (zona_remaches[0] as ZonaEvaluacion).regiones_uv[0].get_center() if not zona_remaches.is_empty() else Vector2(0.5, 0.5)
	r.anadir_defecto("descuelgue", "te paraste 1,5 s a 12 cm (dato de ejemplo)", posicion, 0.7)
	r.mapa_calor = _mapa_de_ejemplo(pieza)
	return r


## Mapa de calor de ejemplo en UV: azul (falta) → verde (bien) → rojo (sobra).
func _mapa_de_ejemplo(pieza: FichaPieza) -> Image:
	var imagen := Image.create(lado_mapa, lado_mapa, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0.25, 0.25, 0.25))
	var zona_general: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)
	for zona in pieza.zonas:
		if zona.tipo == "general" and not zona.regiones_uv.is_empty():
			zona_general = zona.regiones_uv[0]
	var ruido := FastNoiseLite.new()
	ruido.seed = _generador.randi()
	ruido.frequency = 0.02
	for y in lado_mapa:
		for x in lado_mapa:
			var uv := Vector2(x + 0.5, y + 0.5) / lado_mapa
			if not zona_general.has_point(uv):
				continue
			var valor := clampf(0.5 + ruido.get_noise_2d(x, y) * 0.9, 0.0, 1.0)
			var color: Color = Color(0.15, 0.4, 0.95).lerp(Color(0.25, 0.8, 0.3), valor * 2.0) if valor < 0.5 \
				else Color(0.25, 0.8, 0.3).lerp(Color(0.95, 0.25, 0.2), (valor - 0.5) * 2.0)
			imagen.set_pixel(x, y, color)
	return imagen
