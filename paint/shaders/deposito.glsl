#[compute]
#version 450

// Depósito de pintura en el mapa de espesor (un hilo por texel).
//
// Implementa EXACTAMENTE el modelo de paint/modelo_pulverizacion.gd
// (ModeloPulverizacion.tasa_um_s). Si se cambia uno, hay que cambiar el otro;
// tests/paint/test_motor_gpu.gd compara ambos.
//
// Cada texel lee su punto y normal de la pieza (mapa de geometría horneado),
// suma la contribución de todos los subpasos del frame y acumula el espesor
// húmedo (µm). Además suma, por grupo de trabajo, el volumen depositado (ml)
// en un contador de 64 bits (dos uint) para la contabilidad de overspray.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

// xyz = posición global (m), w = área del texel (m²; 0 = relleno).
layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D geo_posicion;
// xyz = normal global, w = 1 si el texel tiene geometría.
layout(rgba32f, set = 0, binding = 1) uniform restrict readonly image2D geo_normal;
// Espesor húmedo acumulado (µm): la fuente de verdad.
layout(r32f, set = 0, binding = 2) uniform restrict image2D espesor;
// Instante (s) del último depósito apreciable, para el aspecto húmedo.
layout(r32f, set = 0, binding = 3) uniform restrict writeonly image2D ultimo_deposito;

// Subpasos: 3 vec4 cada uno (ver ModeloPulverizacion.FLOATS_POR_SUBPASO):
//   (boquilla.xyz, dt_s), (eje.xyz, caudal_ml_min), (eje_mayor.xyz × semieje_ref_m, aspecto)
// El abanico de cada subpaso (orientación y regulador) viene de la telemetría.
layout(std430, set = 0, binding = 4) restrict readonly buffer Subpasos {
	vec4 datos[];
} subpasos;

// Volumen depositado en unidades de 1e-10 ml: bajo + alto · 2³².
layout(std430, set = 1, binding = 0) restrict buffer Contador {
	uint bajo;
	uint alto;
} contador;

layout(push_constant, std430) uniform Parametros {
	vec4 p0; // 0, distancia_ref_m, radio_boquilla_m, 0 (el abanico va en cada subpaso)
	vec4 p1; // sigma_relativa, corte_mahalanobis2, normalizacion_recorte, eficiencia_base
	vec4 p2; // perdida_eficiencia_por_m, distancia_maxima_m, numero_subpasos, tiempo_s
	vec4 p3; // incremento_minimo_humedo_um, unidades_por_ml, inicio_borde, fin_borde
} pc;

shared float suma_grupo[64];

const float TAU = 6.28318530717958647692;

// Caída suave a cero en el borde del abanico. Ver ModeloPulverizacion.ventana_borde.
float ventana_borde(float rho) {
	if (pc.p3.w <= pc.p3.z) {
		return rho <= pc.p3.w ? 1.0 : 0.0;
	}
	return 1.0 - smoothstep(pc.p3.z, pc.p3.w, rho);
}

// Tasa de crecimiento del espesor húmedo (µm/s). Ver ModeloPulverizacion.tasa_um_s.
float tasa_um_s(vec3 punto, vec3 normal, vec3 boquilla, vec3 eje, vec3 eje_mayor, float caudal_ml_min,
		float semieje_ref, float aspecto) {
	vec3 r = punto - boquilla;
	float z = dot(r, eje);
	if (z <= 1e-4 || z > pc.p2.y) {
		return 0.0;
	}
	float coseno = -dot(normal, eje);
	if (coseno <= 0.0) {
		return 0.0;
	}
	float x = dot(r, eje_mayor);
	float y = dot(r, cross(eje, eje_mayor));
	float cono = semieje_ref * z / pc.p0.y;
	float semieje = sqrt(cono * cono + pc.p0.z * pc.p0.z);
	float sigma_mayor = pc.p1.x * semieje;
	float sigma_menor = sigma_mayor * aspecto;
	float m2 = (x * x) / (sigma_mayor * sigma_mayor) + (y * y) / (sigma_menor * sigma_menor);
	if (m2 > pc.p1.y) {
		return 0.0;
	}
	float g = exp(-0.5 * m2) * ventana_borde(sqrt(m2)) * pc.p1.z / (TAU * sigma_mayor * sigma_menor);
	float eficiencia = clamp(pc.p1.w * exp(-pc.p2.x * (z - pc.p0.y)), 0.0, 1.0);
	return caudal_ml_min / 60.0 * eficiencia * g * coseno;
}

void main() {
	ivec2 texel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 tam = imageSize(espesor);
	uint local = gl_LocalInvocationIndex;
	float volumen_ml = 0.0;

	// Sin "return" anticipado: todos los hilos deben llegar a las barreras.
	if (texel.x < tam.x && texel.y < tam.y) {
		vec4 n4 = imageLoad(geo_normal, texel);
		if (n4.w > 0.5) {
			vec4 p4 = imageLoad(geo_posicion, texel);
			int n = int(pc.p2.z + 0.5);
			float incremento = 0.0;
			for (int i = 0; i < n; i++) {
				vec4 a = subpasos.datos[3 * i];
				vec4 b = subpasos.datos[3 * i + 1];
				vec4 c = subpasos.datos[3 * i + 2];
				float semieje_ref = length(c.xyz);
				vec3 eje_mayor = c.xyz / max(semieje_ref, 1e-9);
				incremento += tasa_um_s(p4.xyz, n4.xyz, a.xyz, b.xyz, eje_mayor, b.w, semieje_ref, c.w) * a.w;
			}
			if (incremento > 0.0) {
				float h = imageLoad(espesor, texel).r + incremento;
				imageStore(espesor, texel, vec4(h, 0.0, 0.0, 0.0));
				if (incremento > pc.p3.x) {
					imageStore(ultimo_deposito, texel, vec4(pc.p2.w, 0.0, 0.0, 0.0));
				}
				// µm × m² = ml
				volumen_ml = incremento * p4.w;
			}
		}
	}

	// Suma del grupo de trabajo en memoria compartida.
	suma_grupo[local] = volumen_ml;
	barrier();
	for (uint paso = 32u; paso > 0u; paso >>= 1u) {
		if (local < paso) {
			suma_grupo[local] += suma_grupo[local + paso];
		}
		barrier();
	}
	if (local == 0u) {
		uint valor = uint(min(suma_grupo[0] * pc.p3.y + 0.5, 4294967040.0));
		if (valor > 0u) {
			uint antes = atomicAdd(contador.bajo, valor);
			// Acarreo a la palabra alta si la baja se ha desbordado.
			if (antes > 0xFFFFFFFFu - valor) {
				atomicAdd(contador.alto, 1u);
			}
		}
	}
}
