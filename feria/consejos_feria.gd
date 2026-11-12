class_name ConsejosFeria
extends RefCounted
## Los 2-3 consejos cortos del modo feria. Salen de la evaluación que ya existe
## (Recomendaciones: qué fue lo que más falló, ordenado por importancia) y se dicen con los
## textos de data/feria/ (por clave: «distancia_cerca» → «Te acercaste demasiado…»).
## No decide nada técnico: solo elige el texto de cada fallo. Sin nodos; se prueba en headless
## (tests/feria/test_consejos_feria.gd).


## Nota de 0 a 100 de una evaluación (0 si no hay).
static func nota_100(resultado: ResultadoEvaluacion) -> int:
	if resultado == null or resultado.nota_maxima <= 0.0:
		return 0
	return clampi(roundi(resultado.nota / resultado.nota_maxima * 100.0), 0, 100)


## Hasta config.consejos_max consejos, el más importante primero. Si casi no ha pintado, uno solo
## (pintar); si no hay nada que corregir, uno de ánimo.
static func para(resultado: ResultadoEvaluacion, config: ConfiguracionFeria, criterios: CriteriosEvaluacion,
		pieza: FichaPieza, producto: FichaProducto) -> PackedStringArray:
	var salida := PackedStringArray()
	if resultado == null or nota_100(resultado) <= config.nota_sin_pintar:
		salida.append(config.consejo_sin_pintar)
		return salida
	for recomendacion in Recomendaciones.generar(resultado, criterios, pieza, producto):
		if salida.size() >= config.consejos_max:
			break
		var texto := texto_de(str(recomendacion.get("clave", "")), config)
		if not texto.is_empty() and not salida.has(texto):
			salida.append(texto)
	if salida.is_empty():
		salida.append(config.consejo_todo_bien)
	return salida


## Texto de feria de una clave de Recomendaciones ("" si esa clave no se enseña: ánimo, zonas).
static func texto_de(clave: String, config: ConfiguracionFeria) -> String:
	if clave.is_empty() or clave == "bien" or clave == "zona":
		return ""
	if config.consejos.has(clave):
		return str(config.consejos[clave])
	if clave.begins_with("defecto"):
		return str(config.consejos.get("defecto", ""))
	return ""
