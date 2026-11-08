shader_type spatial;
// Nubes de bruma de pulverizado: cuadrados grandes y muy transparentes, de cara a la
// cámara, que dan volumen al aire. Se ven más dentro de los haces de luz.
// Solo en la calidad alta (en las gafas standalone, tantas capas transparentes gastan mucho).

render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 color_bruma : source_color = vec4(0.78, 0.82, 0.9, 1.0);
uniform float intensidad = 0.05;
uniform float luz_ambiente = 0.25;
uniform vec4 haces[8];
uniform int num_haces = 0;
uniform vec2 semiextension_panel = vec2(0.85, 0.2);
uniform float apertura = 0.22;
// Por debajo de esta distancia a la cámara la nube desaparece (no se atraviesa).
uniform float distancia_minima_camara = 0.9;

varying float v_brillo;
varying float v_giro;
varying float v_semilla;

float azar(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float escala = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * escala, INV_VIEW_MATRIX[1] * escala,
		INV_VIEW_MATRIX[2] * escala, vec4(centro, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);

	float luz = luz_ambiente;
	for (int i = 0; i < 8; i++) {
		if (i >= num_haces) {
			break;
		}
		vec3 panel = haces[i].xyz;
		float caida = panel.y - centro.y;
		if (caida > 0.0) {
			vec2 semi = semiextension_panel + vec2(caida * apertura);
			vec2 fuera = abs(centro.xz - panel.xz) - semi;
			luz += smoothstep(0.6, -0.2, max(fuera.x, fuera.y));
		}
	}
	float fase = INSTANCE_CUSTOM.y;
	float vida = smoothstep(0.0, 0.25, fase) * smoothstep(1.0, 0.7, fase);
	float distancia = length((VIEW_MATRIX * vec4(centro, 1.0)).xyz);
	v_brillo = luz * vida * smoothstep(distancia_minima_camara, distancia_minima_camara + 0.8, distancia);
	v_giro = INSTANCE_CUSTOM.x;
	v_semilla = azar(float(INSTANCE_ID)) * 50.0;
}

void fragment() {
	vec2 p = UV - 0.5;
	float c = cos(v_giro);
	float s = sin(v_giro);
	p = mat2(vec2(c, -s), vec2(s, c)) * p;
	float r = length(p) * 2.0;
	float forma = smoothstep(1.0, 0.1, r);
	float nubes = ruido(p * 3.0 + v_semilla + TIME * 0.02) * 0.65 + ruido(p * 7.0 - v_semilla) * 0.35;
	ALBEDO = color_bruma.rgb * intensidad * v_brillo;
	ALPHA = forma * forma * (0.35 + 0.65 * nubes);
}
