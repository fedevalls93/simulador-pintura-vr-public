shader_type spatial;
// Gotitas de pulverizado (overspray) flotando en el aire de la cabina.
//
// Cada partícula es un cuadradito siempre de cara a la cámara con un punto difuso.
// Brillan cuando pasan por debajo de un panel de luz del techo (como el polvo en un rayo
// de sol): en vez de iluminarlas con luces de verdad (caro), se mira si la partícula está
// dentro del haz de cada panel. Así se ven "iluminadas por los paneles" casi gratis.
// Sirve también para las gotas que pintan el título (luz_ambiente = 1).

render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 color_luz : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float intensidad = 1.5;
// Brillo que tienen aunque no estén en ningún haz.
uniform float luz_ambiente = 0.08;
// Centro de cada panel de luz (coordenadas globales) y cuántos hay.
uniform vec4 haces[8];
uniform int num_haces = 0;
// Medio largo y medio ancho de los paneles (a lo largo de X y de Z globales).
uniform vec2 semiextension_panel = vec2(0.85, 0.2);
// Cuánto se abre el haz por cada metro que baja.
uniform float apertura = 0.22;
// Las partículas muy cerca de la cámara se apagan (no tapan la vista en las gafas).
uniform float distancia_minima_camara = 0.35;
// 1 = puntos redondos difusos; valores mayores, más concentrados.
uniform float dureza = 4.0;

varying float v_brillo;

float azar(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 escala = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * escala.x, INV_VIEW_MATRIX[1] * escala.y,
		INV_VIEW_MATRIX[2] * escala.z, vec4(centro, 1.0));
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
			float dentro = smoothstep(0.25, -0.1, max(fuera.x, fuera.y));
			luz += dentro * (1.0 - 0.55 * clamp(caida / 3.0, 0.0, 1.0));
		}
	}
	float id = float(INSTANCE_ID);
	float fase = INSTANCE_CUSTOM.y;
	float vida = smoothstep(0.0, 0.1, fase) * smoothstep(1.0, 0.85, fase);
	float centelleo = 0.6 + 0.4 * sin(TIME * (1.5 + 3.5 * azar(id)) + 6.2831 * azar(id + 7.3));
	float distancia = length((VIEW_MATRIX * vec4(centro, 1.0)).xyz);
	float cerca = smoothstep(distancia_minima_camara, distancia_minima_camara + 0.3, distancia);
	v_brillo = luz * vida * centelleo * cerca;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float punto = exp(-r * r * dureza) * (1.0 - smoothstep(0.8, 1.0, r));
	ALBEDO = color_luz.rgb * intensidad * v_brillo;
	ALPHA = punto;
}
