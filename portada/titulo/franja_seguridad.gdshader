shader_type spatial;
// Franja de seguridad amarilla y negra (la seña de la interfaz, ui/estilo) bajo el título.
// Aparece de izquierda a derecha detrás de la pasada de aerógrafo.

render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled, fog_disabled;

uniform vec4 color_a : source_color = vec4(0.949, 0.718, 0.02, 1.0);
uniform vec4 color_b : source_color = vec4(0.08, 0.094, 0.102, 1.0);
// Medidas del rectángulo (en las mismas unidades) y ancho de cada banda.
uniform vec2 tamano = vec2(10.0, 0.12);
uniform float banda = 0.12;
uniform float progreso : hint_range(0.0, 1.0) = 1.0;
uniform float opacidad : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * tamano;
	// Bandas diagonales a 45°.
	float diagonal = fract((p.x + (tamano.y - p.y)) / (banda * 2.0));
	float ancho_px = fwidth(diagonal) * 1.5;
	float mezcla = smoothstep(0.5 - ancho_px, 0.5 + ancho_px, diagonal) - smoothstep(1.0 - ancho_px, 1.0, diagonal);
	vec3 color = mix(color_a.rgb, color_b.rgb, clamp(mezcla, 0.0, 1.0));
	float frente = progreso * 1.04;
	float visible = smoothstep(frente, frente - 0.04, UV.x);
	ALBEDO = color;
	ALPHA = visible * opacidad;
}
