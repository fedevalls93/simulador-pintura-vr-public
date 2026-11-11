#[compute]
#version 450

// Película húmeda de cada texel (un hilo por texel). Misma lógica que
// MotorPinturaCPU._avanzar() y PeliculaHumeda (paint/pelicula_humeda.gd).
//
// modo 0: lleva la película al instante t: orea (la película fluida baja) y el
//         descuelgue cae lo que toque entre su último instante y t.
// modo 1: no cambia nada; escribe en "proyeccion" lo que habrá caído cada
//         descuelgue cuando la película oree del todo (para la evaluación).

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D geo_normal;
// (F en µm, instante tF en s)
layout(rg32f, set = 0, binding = 1) uniform restrict image2D fluido;
// (L en m, Emax en µm)
layout(rg32f, set = 0, binding = 2) uniform restrict image2D descuelgue;
layout(r32f, set = 0, binding = 3) uniform restrict writeonly image2D proyeccion;

layout(push_constant, std430) uniform Parametros {
	vec4 p0; // umbral_descuelgue U, constante_fluidez τ, coeficiente_descuelgue k, metros_por_micra_exceso
	vec4 p1; // longitud_maxima_descuelgue, pendiente_minima, tiempo_s, modo
	vec4 p2; // gravedad.xyz, exponente_pendiente_descuelgue
} pc;

// Instante "nunca" de MotorPintura.NUNCA_S, cambiado de signo: tiempo infinito.
const float SIEMPRE_S = 1e30;

float uno_menos_exp(float x) {
	if (x < 1e-3) {
		return x * (1.0 - x * 0.5 * (1.0 - x / 3.0));
	}
	return 1.0 - exp(-x);
}

float integral_exceso2(float f, float u, float tau, float dt) {
	if (u <= 0.0 || f <= u || dt <= 0.0) {
		return 0.0;
	}
	float b = min(dt, tau * log(f / u));
	float integral = f * f * tau * 0.5 * uno_menos_exp(2.0 * b / tau)
			- 2.0 * u * f * tau * uno_menos_exp(b / tau) + u * u * b;
	return max(integral, 0.0);
}

float longitud_tras(float f, float l, float emax, float dt, float p) {
	if (pc.p0.x <= 0.0 || p <= 0.0) {
		return l;
	}
	float tope = min(pc.p1.x, emax * pc.p0.w);
	// Umbral de la vertical ÷ pendiente^exponente: tumbada hace falta más película (PeliculaHumeda).
	float caido = pc.p0.z * p * integral_exceso2(f, pc.p0.x / pow(p, pc.p2.w), pc.p0.y, dt);
	return max(l, min(l + caido, tope));
}

void main() {
	ivec2 texel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 tam = imageSize(fluido);
	if (texel.x >= tam.x || texel.y >= tam.y) {
		return;
	}
	bool proyectar = pc.p1.w > 0.5;
	vec4 n4 = imageLoad(geo_normal, texel);
	if (n4.w < 0.5) {
		if (proyectar) {
			imageStore(proyeccion, texel, vec4(0.0));
		}
		return;
	}
	vec2 fl = imageLoad(fluido, texel).rg;
	vec2 de = imageLoad(descuelgue, texel).rg;
	vec3 g = pc.p2.xyz;
	float p = length(g - n4.xyz * dot(n4.xyz, g));
	p = p > pc.p1.y ? p : 0.0;
	if (proyectar) {
		imageStore(proyeccion, texel, vec4(longitud_tras(fl.x, de.x, de.y, SIEMPRE_S, p), 0.0, 0.0, 0.0));
		return;
	}
	float dt = pc.p1.z - fl.y;
	if (dt <= 0.0) {
		return;
	}
	de.x = longitud_tras(fl.x, de.x, de.y, dt, p);
	fl.x = fl.x * exp(-dt / pc.p0.y);
	fl.y = pc.p1.z;
	imageStore(fluido, texel, vec4(fl, 0.0, 0.0));
	imageStore(descuelgue, texel, vec4(de, 0.0, 0.0));
}
