#[compute]
#version 450

// Factor de bordes y cantos de cada texel (un hilo por texel). Se calcula una vez
// al preparar la pieza. Misma lógica que FactorGeometria (paint/factor_geometria.gd).
//
// fase 0: marca en "mascara" los texels de borde libre (con área y algún vecino
//         fuera del mapa o sin área).
// fase 1: factor = f_curvatura × f_borde (perfil del borde libre promediado sobre
//         el texel), entre FACTOR_MINIMO y FACTOR_MAXIMO.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D geo_posicion;
layout(rgba32f, set = 0, binding = 1) uniform restrict readonly image2D geo_normal;
layout(r32f, set = 0, binding = 2) uniform restrict image2D mascara;
layout(r32f, set = 0, binding = 3) uniform restrict writeonly image2D factor;

layout(push_constant, std430) uniform Parametros {
	vec4 b0; // fase, radio_texels, lado_medio_m, espesor_arista_viva
	vec4 b1; // radio_referencia_arista_m, acumulacion_rincon_maxima, acumulacion_borde_libre, anchura_labio_borde_m
	vec4 b2; // adelgazamiento_canto, anchura_adelgazamiento_canto_m, 1 / radio_minimo_arista_m, —
} pc;

const float FACTOR_MINIMO = 0.05;  // FactorGeometria.FACTOR_MINIMO
const float FACTOR_MAXIMO = 3.0;   // FactorGeometria.FACTOR_MAXIMO
const int PUNTOS_PERFIL = 8;       // FactorGeometria.PUNTOS_PERFIL
const float PI = 3.14159265358979323846;

bool dentro(ivec2 t, ivec2 tam) {
	return t.x >= 0 && t.y >= 0 && t.x < tam.x && t.y < tam.y;
}

bool valido(ivec2 t, ivec2 tam) {
	return dentro(t, tam) && imageLoad(geo_normal, t).w > 0.5;
}

bool sin_area(ivec2 t, ivec2 tam) {
	return !dentro(t, tam) || imageLoad(geo_posicion, t).w <= 0.0;
}

float uno_menos_exp(float x) {
	if (x < 1e-3) {
		return x * (1.0 - x * 0.5 * (1.0 - x / 3.0));
	}
	return 1.0 - exp(-x);
}

// Ver FactorGeometria._curvatura_en.
float curvatura_en(ivec2 t, ivec2 d, ivec2 tam) {
	bool mas = valido(t + d, tam);
	bool menos = valido(t - d, tam);
	if (!mas && !menos) {
		return 0.0;
	}
	ivec2 a = menos ? t - d : t;
	ivec2 b = mas ? t + d : t;
	vec3 dp = imageLoad(geo_posicion, b).xyz - imageLoad(geo_posicion, a).xyz;
	vec3 dn = imageLoad(geo_normal, b).xyz - imageLoad(geo_normal, a).xyz;
	float dd = dot(dp, dp);
	return dd > 1e-20 ? dot(dn, dp) / dd : 0.0;
}

// La curvatura medida se limita a ±1 / radio_minimo_arista_m (FactorGeometria.factor_curvatura).
float factor_curvatura(float kappa_medida) {
	float kappa = clamp(kappa_medida, -pc.b2.z, pc.b2.z);
	if (kappa >= 0.0) {
		return 1.0 - (1.0 - pc.b0.w) * uno_menos_exp(kappa * pc.b1.x);
	}
	return 1.0 + (pc.b1.y - 1.0) * uno_menos_exp(-kappa * pc.b1.x);
}

float perfil_borde(float s) {
	float f = 1.0 - pc.b2.x * (1.0 - smoothstep(0.0, pc.b2.y, s));
	if (s < pc.b1.w) {
		float seno = sin(PI * s / pc.b1.w);
		f += pc.b1.z * seno * seno;
	}
	return f;
}

float perfil_medio(float s_centro, float lado) {
	float suma = 0.0;
	for (int k = 0; k < PUNTOS_PERFIL; k++) {
		suma += perfil_borde(max(s_centro - lado * 0.5 + (float(k) + 0.5) * lado / float(PUNTOS_PERFIL), 0.0));
	}
	return suma / float(PUNTOS_PERFIL);
}

void main() {
	ivec2 texel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 tam = imageSize(factor);
	if (texel.x >= tam.x || texel.y >= tam.y) {
		return;
	}
	if (pc.b0.x < 0.5) {
		bool borde = !sin_area(texel, tam) && (sin_area(texel + ivec2(1, 0), tam) || sin_area(texel - ivec2(1, 0), tam)
				|| sin_area(texel + ivec2(0, 1), tam) || sin_area(texel - ivec2(0, 1), tam));
		imageStore(mascara, texel, vec4(borde ? 1.0 : 0.0, 0.0, 0.0, 0.0));
		return;
	}
	if (!valido(texel, tam)) {
		imageStore(factor, texel, vec4(1.0, 0.0, 0.0, 0.0));
		return;
	}
	float f = factor_curvatura(curvatura_en(texel, ivec2(1, 0), tam) + curvatura_en(texel, ivec2(0, 1), tam));
	int radio = int(pc.b0.y + 0.5);
	vec3 p = imageLoad(geo_posicion, texel).xyz;
	float d2 = -1.0;
	for (int dy = -radio; dy <= radio; dy++) {
		for (int dx = -radio; dx <= radio; dx++) {
			ivec2 j = texel + ivec2(dx, dy);
			if (!dentro(j, tam) || imageLoad(mascara, j).r < 0.5) {
				continue;
			}
			vec3 diferencia = imageLoad(geo_posicion, j).xyz - p;
			float distancia2 = dot(diferencia, diferencia);
			if (d2 < 0.0 || distancia2 < d2) {
				d2 = distancia2;
			}
		}
	}
	if (d2 >= 0.0) {
		f *= perfil_medio(sqrt(d2) + pc.b0.z * 0.5, pc.b0.z);
	}
	imageStore(factor, texel, vec4(clamp(f, FACTOR_MINIMO, FACTOR_MAXIMO), 0.0, 0.0, 0.0));
}
