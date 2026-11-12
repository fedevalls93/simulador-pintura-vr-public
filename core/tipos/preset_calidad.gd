class_name PresetCalidad
extends Resource
## Preset de calidad gráfica de una plataforma ("PC alta", "Pico standalone").
##
## Valores reales en res://data/calidad/<id>.tres. Lo aplica el autoload
## Calidad (res://core/calidad/calidad.gd) al arrancar.

## Identificador único; debe coincidir con el nombre del fichero .tres.
@export var id: String = ""
## Nombre legible (monitor de rendimiento, informes).
@export var nombre: String = ""

@export_group("Pistola")
## Modelo 3D de la pistola que se usa con este preset (.glb de assets/pistola/, generado con
## tools/blender/convertir_pistola.py): PC con muchos triángulos, Pico con pocos. Vacío = el de PC.
@export_file("*.glb") var ruta_modelo_pistola: String = ""

@export_group("Cabina")
## Modelo 3D de la cabina que se usa con este preset (.glb de assets/cabina/, generado con
## tools/blender/crear_cabina.py): PC con el atlas de luz de 4096 px, Pico con el de 2048 y menos
## triángulos. Vacío = el de PC.
@export_file("*.glb") var ruta_modelo_cabina: String = ""

@export_group("Mapa de pintura")
## Lado máximo (texels) del mapa de espesor. Cada pieza pide su resolución en su
## ficha (resolucion_mapa_espesor); se usa la menor de las dos.
@export var resolucion_mapa_pintura_max: int = 0

@export_group("Sombras")
## Si las luces de la cabina proyectan sombras en tiempo real sobre la pieza y la pistola.
@export var sombras_activadas: bool = false
## Lado (px) del atlas de sombras de luces focales y omnidireccionales.
@export var tamano_atlas_sombras: int = 0
## Suavizado del borde de las sombras: 0 = duro … 5 = ultra (RenderingServer.ShadowQuality).
@export_range(0, 5) var calidad_filtro_sombras: int = 0

@export_group("Iluminación de la pieza y reflejos")
## true: los focos del techo de la cabina no iluminan en tiempo real y en su lugar
## hay una sola luz direccional sin sombras (Cabina, nodo LuzSimple). La cabina lleva la luz
## horneada y no la tocan; los focos solo iluminan la pieza y la pistola, pero cada foco se
## calcula en cada píxel de la pieza: con 6, las Pico no llegaban.
@export var iluminacion_simple: bool = false
## Reflejos de la cabina en el barniz: la panorámica 360° renderizada con Cycles desde la pieza
## (ReflejosCabina). Se calcula una vez; leerla cuesta en cada píxel de la pieza.
@export var reflejos_panoramica: bool = true

@export_group("Antialiasing y detalle")
## MSAA 3D: 0 = sin MSAA, 1 = 2×, 2 = 4×, 3 = 8× (Viewport.MSAA).
@export_range(0, 3) var msaa_3d: int = 0
## Nivel de detalle: tamaño en píxeles por debajo del cual se simplifica una malla
## (Viewport.mesh_lod_threshold). Más alto = más simplificación y más rendimiento.
@export var umbral_detalle_px: float = 1.0
## Brillo suave alrededor de los paneles de luz (post-procesado "glow").
## Apagado en Android: allí no se usa post-procesado pesado.
@export var glow_activado: bool = false

@export_group("Gafas (OpenXR)")
## Escala de la resolución de render respecto a la que recomiendan las gafas
## (1,0 = la recomendada; 0,8 = 80 % de lado, unos 2/3 de los píxeles). Con gafas
## es OpenXRInterface.render_target_size_multiplier; sin gafas, la escala 3D de la
## ventana (para ver en el Mac cómo queda el preset de las Pico).
@export_range(0.5, 1.5, 0.05) var escala_resolucion: float = 1.0
## Frecuencia de refresco que se pide a las gafas (Hz). 0 = no tocar la de la gafa.
@export var frecuencia_objetivo_hz: float = 0.0
## Frecuencia de la física (Hz): la pistola manda telemetría en cada paso de física.
@export var frecuencia_fisica_hz: int = 60
## Renderizado foveado: 0 = apagado, 1 = bajo, 2 = medio, 3 = alto.
## Solo tiene efecto en Android (renderer Mobile) con gafas que lo soporten.
@export_range(0, 3) var foveacion_nivel: int = 0
## Si la gafa sube o baja el foveado según la carga de la GPU.
@export var foveacion_dinamica: bool = false

@export_group("Monitor de rendimiento")
## Si el monitor (FPS y tiempo de frame) sale en pantalla al arrancar. Se alterna con F3.
@export var monitor_visible: bool = false
## Cada cuántos segundos se escriben FPS y tiempos en la consola (0 = nunca).
## En las Pico se leen con "adb logcat".
@export var monitor_intervalo_consola_s: float = 0.0

@export_group("Registro de errores")
## Si un error que se repite en cada frame deja de escribirse en la consola después
## de avisarlo una vez (core/rendimiento/registro_errores.gd). En las Pico, para que
## un error repetido no llene "adb logcat" y no se pierdan las líneas [rendimiento].
@export var silenciar_errores_repetidos: bool = false
## Mientras hay silencio, cada cuántos segundos se escucha un frame para ver si
## sigue el mismo error o ha salido otro.
@export var intervalo_muestreo_errores_s: float = 30.0

@export_group("Presupuesto de rendimiento")
## Un frame que dura más de factor_tiron × (1000 / frecuencia objetivo) ms cuenta
## como tirón (autoload Rendimiento; ver docs/rendimiento.md).
@export var factor_tiron: float = 1.5
## Milisegundos por frame que puede gastar en el hilo principal un trabajo
## repartido entre frames (p. ej. recuperar un intento).
@export var presupuesto_tarea_ms: float = 2.0
## Veces por segundo que se redibuja el panel de menú 3D. 0 = en cada frame.
## Redibujarlo menos ahorra GPU en las Pico; el puntero y los botones siguen
## respondiendo igual.
@export var frecuencia_panel_menu_hz: float = 0.0
## Lado (texels) del mapa de calor en directo del panel de la práctica (aprendizaje). Cada
## lectura cuesta lado² en un hilo aparte (tiempos medidos: docs/rendimiento.md): más lado = mapa
## más fino. 0 = el de data/sesion/ (lado_mapa_panel_cobertura).
@export var lado_mapa_panel_cobertura: int = 0
## Veces por segundo que se redibuja la vista en directo de la ventana del
## profesor (solo PC). 0 = en cada frame. Es una tercera cámara además de los
## dos ojos de las gafas.
@export var frecuencia_vista_profesor_hz: float = 0.0
## Vista de espectador para proyectar en clase (ventana aparte del PC): veces por
## segundo que se redibuja (0 = no hay vista de espectador, p. ej. en las Pico) y su
## resolución. Solo gasta mientras la ventana está abierta.
@export var frecuencia_vista_espectador_hz: float = 0.0
@export var resolucion_vista_espectador: Vector2i = Vector2i(1280, 720)
## Suavizado del movimiento de la cámara del alumno en la vista de espectador (s):
## la cabeza tiembla y en un proyector marea. 0 = sin suavizar.
@export var suavizado_vista_espectador_s: float = 0.15
## Fracción de la resolución de maqueta con que se dibujan los paneles del menú de
## pausa y del menú de mano (1 = la de maqueta). En las Pico, la menor que se sigue
## leyendo bien: ahorra GPU sin mover nada de sitio (PanelMenu3D.resolucion_logica_px).
@export_range(0.4, 1.0, 0.05) var escala_paneles_flotantes: float = 1.0


## Lista de problemas de coherencia (vacía si el preset es correcto).
func validar() -> PackedStringArray:
	var errores := PackedStringArray()
	if id.is_empty():
		errores.append("Falta el id.")
	if nombre.is_empty():
		errores.append("Falta el nombre.")
	if resolucion_mapa_pintura_max <= 0:
		errores.append("La resolución máxima del mapa de pintura debe ser mayor que 0.")
	elif resolucion_mapa_pintura_max & (resolucion_mapa_pintura_max - 1) != 0:
		errores.append("La resolución máxima del mapa de pintura debe ser potencia de 2.")
	if sombras_activadas and tamano_atlas_sombras <= 0:
		errores.append("Con sombras activadas, el atlas de sombras debe ser mayor que 0.")
	if tamano_atlas_sombras < 0:
		errores.append("El atlas de sombras no puede ser negativo.")
	if msaa_3d < 0 or msaa_3d > 3:
		errores.append("msaa_3d debe estar entre 0 y 3.")
	if escala_resolucion < 0.5 or escala_resolucion > 1.5:
		errores.append("escala_resolucion debe estar entre 0,5 y 1,5.")
	if umbral_detalle_px < 0.0:
		errores.append("El umbral de detalle no puede ser negativo.")
	if frecuencia_objetivo_hz < 0.0:
		errores.append("La frecuencia objetivo no puede ser negativa.")
	if frecuencia_fisica_hz <= 0:
		errores.append("La frecuencia de la física debe ser mayor que 0.")
	if foveacion_nivel < 0 or foveacion_nivel > 3:
		errores.append("foveacion_nivel debe estar entre 0 y 3.")
	if monitor_intervalo_consola_s < 0.0:
		errores.append("El intervalo de consola del monitor no puede ser negativo.")
	if intervalo_muestreo_errores_s < 1.0:
		errores.append("intervalo_muestreo_errores_s debe ser de 1 s o más.")
	if factor_tiron <= 1.0:
		errores.append("factor_tiron debe ser mayor que 1.")
	if presupuesto_tarea_ms <= 0.0:
		errores.append("presupuesto_tarea_ms debe ser mayor que 0.")
	if escala_paneles_flotantes < 0.4 or escala_paneles_flotantes > 1.0:
		errores.append("escala_paneles_flotantes debe estar entre 0,4 y 1.")
	if frecuencia_vista_espectador_hz < 0.0 or suavizado_vista_espectador_s < 0.0 \
			or (frecuencia_vista_espectador_hz > 0.0 and (resolucion_vista_espectador.x < 64 or resolucion_vista_espectador.y < 64)):
		errores.append("Vista de espectador: frecuencia y suavizado ≥ 0 y resolución de al menos 64 px.")
	if lado_mapa_panel_cobertura != 0 and (lado_mapa_panel_cobertura < 8 or lado_mapa_panel_cobertura > 512):
		errores.append("lado_mapa_panel_cobertura debe ser 0 (el de data/sesion/) o estar entre 8 y 512.")
	if frecuencia_panel_menu_hz < 0.0 or frecuencia_vista_profesor_hz < 0.0:
		errores.append("Las frecuencias de redibujado no pueden ser negativas.")
	return errores


## Resolución del mapa de espesor para una pieza: la que pide su ficha, sin pasar
## del máximo de este preset.
func resolucion_mapa_para(ficha_pieza: FichaPieza) -> int:
	if ficha_pieza == null or ficha_pieza.resolucion_mapa_espesor <= 0:
		return resolucion_mapa_pintura_max
	return mini(ficha_pieza.resolucion_mapa_espesor, resolucion_mapa_pintura_max)
