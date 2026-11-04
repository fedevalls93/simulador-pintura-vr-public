// Capa que se dibuja encima de la cara pintable de una pieza (mapa de calor del
// espesor, zonas críticas en modo aprendizaje). Lee una textura en espacio UV.
// Las superficies no pintables tienen UV negativas y se descartan.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D textura : source_color, filter_linear, repeat_disable;
uniform float opacidad : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	if (UV.x < 0.0 || UV.y < 0.0) {
		discard;
	}
	vec4 color = texture(textura, UV);
	ALBEDO = color.rgb;
	ALPHA = color.a * opacidad;
}
