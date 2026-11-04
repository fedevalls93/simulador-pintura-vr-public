// Suelo de rejilla metálica (tramex) de la cabina provisional.
// El dibujo se calcula aquí (sin texturas): pletinas portantes en un sentido y
// travesaños en el otro, con los huecos oscuros del foso de extracción debajo.
// Metal mate (galvanizado con restos de overspray): refleja poco y "brilla" menos.
// Para que no "baile" (moiré) en las gafas, cuando las celdas son más pequeñas
// que un píxel se funde al color medio de la rejilla.
shader_type spatial;

uniform vec4 color_metal : source_color = vec4(0.46, 0.47, 0.48, 1.0);
uniform vec4 color_hueco : source_color = vec4(0.025, 0.025, 0.03, 1.0);
// Medidas reales del plano del suelo (m): convierten la UV (0–1) en metros.
uniform vec2 tamano_m = vec2(7.0, 4.0);
// Separación entre pletinas (x) y entre travesaños (y), en metros.
uniform vec2 paso_m = vec2(0.034, 0.1);
// Grosor visto desde arriba de pletinas (x) y travesaños (y), en metros.
uniform vec2 grosor_m = vec2(0.004, 0.006);
uniform float rugosidad : hint_range(0.0, 1.0) = 0.75;
uniform float metalico : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	// Posición en "celdas" de rejilla.
	vec2 celdas = UV * tamano_m / paso_m;
	// Cuántas celdas ocupa un píxel (con un mínimo para el horneado en espacio UV).
	vec2 por_pixel = max(fwidth(celdas), vec2(1e-4));
	vec2 medio_grosor = 0.5 * grosor_m / paso_m;
	// Distancia (en celdas) a la barra más cercana en cada sentido.
	vec2 distancia = abs(fract(celdas + 0.5) - 0.5);
	vec2 barra = 1.0 - smoothstep(medio_grosor - 0.5 * por_pixel, medio_grosor + 0.5 * por_pixel, distancia);
	float metal = max(barra.x, barra.y);

	// Lejos, fracción media de metal (lo que se vería promediando muchas celdas).
	vec2 fraccion = clamp(2.0 * medio_grosor, 0.0, 1.0);
	float metal_medio = 1.0 - (1.0 - fraccion.x) * (1.0 - fraccion.y);
	metal = mix(metal, metal_medio, smoothstep(0.1, 0.35, max(por_pixel.x, por_pixel.y)));

	// Mirando de lado se ven los cantos de las pletinas: más metal y menos hueco.
	float rasante = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	metal = max(metal, 0.85 * rasante * rasante);

	ALBEDO = mix(color_hueco.rgb, color_metal.rgb, metal);
	METALLIC = metalico * metal;
	ROUGHNESS = rugosidad;
}
