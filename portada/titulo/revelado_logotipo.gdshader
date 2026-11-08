shader_type spatial;
// Logotipo de la portada: aparece con un barrido circular (como una aguja de
// manómetro) con el borde brillante y, ya entero, le pasa un destello cada pocos segundos.

render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled, fog_disabled;

uniform sampler2D logotipo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float progreso : hint_range(0.0, 1.0) = 1.0;
uniform float opacidad : hint_range(0.0, 1.0) = 1.0;
uniform vec4 color_borde : source_color = vec4(1.0, 0.86, 0.35, 1.0);
uniform float periodo_destello_s = 9.0;

void fragment() {
	vec4 c = texture(logotipo, UV);
	vec2 p = UV - 0.5;
	// Ángulo 0 arriba y creciendo en el sentido de las agujas del reloj.
	float angulo = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
	float frente = progreso * 1.1 - 0.05;
	float revelado = smoothstep(frente + 0.015, frente - 0.015, angulo);
	// x * x y no pow(x, 2.0): en GLSL, pow con base negativa no está definido (NaN).
	float d_borde = (angulo - frente) / 0.02;
	float borde = exp(-d_borde * d_borde) * (1.0 - smoothstep(0.85, 1.0, progreso));
	float barrido = fract(TIME / periodo_destello_s) * 3.0 - 1.0;
	float d_destello = (UV.x + UV.y * 0.5 - barrido) / 0.05;
	float destello = exp(-d_destello * d_destello) * step(0.999, progreso);
	ALBEDO = c.rgb + (color_borde.rgb * borde * 0.9 + vec3(destello * 0.45)) * c.a;
	ALPHA = c.a * revelado * opacidad;
}
