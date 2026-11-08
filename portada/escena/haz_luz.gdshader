shader_type spatial;
// Haz de luz bajo un panel del techo, hecho con un solo rectángulo que gira sobre el eje
// vertical para mirar siempre a la cámara y cuya anchura es la que tendría el haz visto
// desde allí. Mucho más barato que la niebla volumétrica. Solo en la calidad alta.
//
// La malla es un QuadMesh de 1 × 1: el vértice de arriba (y = +0,5) queda en el panel
// y el de abajo baja "alto" metros. El nodo está en el centro del panel.

render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 color_luz : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float intensidad = 0.06;
uniform vec2 semiextension_panel = vec2(0.85, 0.2);
uniform float apertura = 0.22;
uniform float alto = 2.7;

varying float v_bajada;
varying float v_lado;
varying float v_cerca;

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
	float bajada = 0.5 - VERTEX.y;
	vec3 camara = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec2 hacia = camara.xz;
	float horizontal = length(hacia);
	hacia = horizontal > 0.001 ? hacia / horizontal : vec2(0.0, 1.0);
	vec2 derecha = vec2(hacia.y, -hacia.x);
	vec2 semi = semiextension_panel + vec2(bajada * alto * apertura);
	float ancho = abs(derecha.x) * semi.x + abs(derecha.y) * semi.y;
	v_lado = VERTEX.x * 2.0;
	VERTEX = vec3(derecha.x * v_lado * ancho, -bajada * alto, derecha.y * v_lado * ancho);
	v_bajada = bajada;
	// Desde dentro del haz (o mirando desde muy cerca) no se dibuja.
	float semi_arriba = max(semiextension_panel.x, semiextension_panel.y);
	v_cerca = smoothstep(semi_arriba * 0.6, semi_arriba * 1.4, horizontal);
}

void fragment() {
	float lado = 1.0 - abs(v_lado);
	float suave = smoothstep(0.0, 0.7, lado);
	// max(…, 0): al interpolar, v_bajada puede pasar un poco de 1 y la potencia de un
	// número negativo da NaN (salían franjas negras con halo en el suelo).
	float vertical = pow(max(1.0 - v_bajada, 0.0), 1.6) * smoothstep(0.0, 0.05, v_bajada);
	float polvo = 0.75 + 0.25 * ruido(vec2(v_lado * 5.0, v_bajada * 9.0 - TIME * 0.12));
	ALBEDO = color_luz.rgb * intensidad * suave * vertical * polvo * v_cerca;
	ALPHA = 1.0;
}
