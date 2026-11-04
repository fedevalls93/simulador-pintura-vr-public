#[compute]
#version 450

// Espesor "visual" con descuelgues (solo para el aspecto, no para la evaluación).
//
// Misma lógica que MotorPinturaCPU._calcular_descuelgues(): si un texel tiene
// más espesor húmedo que el umbral, la pintura sobrante cuelga hacia abajo
// (gravedad en coordenadas globales, proyectada sobre la superficie) una
// longitud proporcional al exceso. Cada texel mira "hacia arriba" por la
// superficie y toma el mayor de su espesor y el de los descuelgues que le llegan.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D geo_posicion;
layout(rgba32f, set = 0, binding = 1) uniform restrict readonly image2D geo_normal;
layout(r32f, set = 0, binding = 2) uniform restrict readonly image2D espesor;
layout(r32f, set = 0, binding = 3) uniform restrict writeonly image2D espesor_visual;

layout(push_constant, std430) uniform Parametros {
	vec4 q0; // umbral_um, metros_por_micra_exceso, longitud_maxima_m, muestras
	vec4 q1; // gravedad.xyz, pendiente_minima
	vec4 q2; // abultamiento_labio, -, -, -
} pc;

bool valido(ivec2 t, ivec2 tam) {
	return t.x >= 0 && t.y >= 0 && t.x < tam.x && t.y < tam.y && imageLoad(geo_normal, t).w > 0.5;
}

// Vector de posición entre texels vecinos (m por texel). Ver MapaGeometria.derivada().
vec3 derivada(ivec2 t, ivec2 d, ivec2 tam) {
	bool mas = valido(t + d, tam);
	bool menos = valido(t - d, tam);
	if (mas && menos) {
		return (imageLoad(geo_posicion, t + d).xyz - imageLoad(geo_posicion, t - d).xyz) * 0.5;
	}
	if (mas) {
		return imageLoad(geo_posicion, t + d).xyz - imageLoad(geo_posicion, t).xyz;
	}
	if (menos) {
		return imageLoad(geo_posicion, t).xyz - imageLoad(geo_posicion, t - d).xyz;
	}
	return vec3(0.0);
}

void main() {
	ivec2 texel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 tam = imageSize(espesor);
	if (texel.x >= tam.x || texel.y >= tam.y) {
		return;
	}
	vec4 n4 = imageLoad(geo_normal, texel);
	if (n4.w < 0.5) {
		imageStore(espesor_visual, texel, vec4(0.0));
		return;
	}
	float h = imageLoad(espesor, texel).r;
	float visual = h;
	float umbral = pc.q0.x;
	if (umbral > 0.0) {
		vec3 n = n4.xyz;
		vec3 g = pc.q1.xyz;
		vec3 tangente = g - n * dot(n, g);
		float pendiente = length(tangente);
		if (pendiente > pc.q1.w) {
			tangente /= pendiente;
			vec3 pu = derivada(texel, ivec2(1, 0), tam);
			vec3 pv = derivada(texel, ivec2(0, 1), tam);
			float e = dot(pu, pu);
			float f = dot(pu, pv);
			float gg = dot(pv, pv);
			float det = e * gg - f * f;
			if (det > 1e-20) {
				float ru = dot(pu, tangente);
				float rv = dot(pv, tangente);
				// Texels por metro al bajar por la superficie.
				vec2 abajo = vec2(gg * ru - f * rv, e * rv - f * ru) / det;
				int muestras = max(int(pc.q0.w + 0.5), 1);
				for (int k = 1; k <= muestras; k++) {
					float s = pc.q0.z * float(k) / float(muestras);
					vec2 origen = vec2(texel) + vec2(0.5) - abajo * s;
					ivec2 ts = ivec2(floor(origen));
					if (!valido(ts, tam)) {
						continue;
					}
					float h_origen = imageLoad(espesor, ts).r;
					float exceso = h_origen - umbral;
					if (exceso <= 0.0) {
						continue;
					}
					float longitud = min(exceso * pc.q0.y, pc.q0.z);
					if (s >= longitud) {
						continue;
					}
					float r = s / longitud;
					visual = max(visual, h_origen * (1.0 + pc.q2.x * r * r) * (1.0 - pow(r, 8.0)));
				}
			}
		}
	}
	imageStore(espesor_visual, texel, vec4(visual, 0.0, 0.0, 0.0));
}
